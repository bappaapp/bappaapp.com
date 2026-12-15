package appconfig

import (
	"encoding/json"
	"testing"
	"time"
)

func ptr[T any](v T) *T { return &v }

func TestScopeMatches(t *testing.T) {
	now := time.Date(2027, 9, 5, 10, 0, 0, 0, time.UTC)
	rc := RequestContext{Lang: "mr", Region: "MH", AppVersion: "1.2.0", Now: now}
	cases := []struct {
		name  string
		scope Scope
		want  bool
	}{
		{"empty scope matches all", Scope{}, true},
		{"lang match", Scope{Langs: []string{"hi", "mr"}}, true},
		{"lang miss", Scope{Langs: []string{"hi"}}, false},
		{"region is case-insensitive", Scope{Regions: []string{"mh"}}, true},
		{"region miss", Scope{Regions: []string{"KA"}}, false},
		{"app version ok", Scope{MinAppVersion: "1.2"}, true},
		{"app version too old", Scope{MinAppVersion: "1.10.0"}, false},
		{"inside window", Scope{StartsAt: ptr(now.Add(-time.Hour)), EndsAt: ptr(now.Add(time.Hour))}, true},
		{"before window", Scope{StartsAt: ptr(now.Add(time.Hour))}, false},
		{"end is exclusive", Scope{EndsAt: ptr(now)}, false},
	}
	for _, c := range cases {
		if got := c.scope.Matches(rc); got != c.want {
			t.Errorf("%s: got %v, want %v", c.name, got, c.want)
		}
	}
}

func TestResolvePrefersPriorityThenSpecificity(t *testing.T) {
	rc := RequestContext{Lang: "mr", Region: "MH", Now: time.Now()}
	docs := []Document{
		{Variant: "default", Scope: Scope{}},
		{Variant: "marathi", Scope: Scope{Langs: []string{"mr"}}},
		{Variant: "karnataka", Scope: Scope{Regions: []string{"KA"}, Priority: 100}},
	}
	if d, _ := Resolve(docs, rc); d.Variant != "marathi" {
		t.Fatalf("got %s, want marathi (more specific)", d.Variant)
	}
	docs = append(docs, Document{Variant: "ganeshotsav", Scope: Scope{Priority: 10}})
	if d, _ := Resolve(docs, rc); d.Variant != "ganeshotsav" {
		t.Fatalf("got %s, want ganeshotsav (higher priority)", d.Variant)
	}
	if _, ok := Resolve(docs[2:3], rc); ok {
		t.Fatal("karnataka-only doc should not match MH")
	}
}

func TestCompareVersions(t *testing.T) {
	cases := []struct {
		a, b string
		want int
	}{
		{"1.2.3", "1.2.3", 0},
		{"1.2", "1.2.0", 0},
		{"1.10.0", "1.9.9", 1},
		{"1.0.0+45", "1.0.0", 0},
		{"", "0.0.1", -1},
	}
	for _, c := range cases {
		if got := CompareVersions(c.a, c.b); got != c.want {
			t.Errorf("CompareVersions(%q, %q) = %d, want %d", c.a, c.b, got, c.want)
		}
	}
}

func TestFlagRollout(t *testing.T) {
	fs := FlagSet{Flags: map[string]FlagRule{
		"off":     {Enabled: false},
		"on":      {Enabled: true},
		"zero":    {Enabled: true, RolloutPercent: ptr(0)},
		"all":     {Enabled: true, RolloutPercent: ptr(100)},
		"hi_only": {Enabled: true, Scope: Scope{Langs: []string{"hi"}}},
		"half":    {Enabled: true, RolloutPercent: ptr(50)},
	}}
	got := fs.Evaluate(RequestContext{Lang: "mr", DeviceID: "device-1"})
	want := map[string]bool{"off": false, "on": true, "zero": false, "all": true, "hi_only": false}
	for k, v := range want {
		if got[k] != v {
			t.Errorf("%s = %v, want %v", k, got[k], v)
		}
	}
	// The same device always lands in the same bucket.
	again := fs.Evaluate(RequestContext{Lang: "mr", DeviceID: "device-1"})
	if got["half"] != again["half"] {
		t.Error("rollout is not stable for a device")
	}
	// Roughly half of many devices get a 50% flag.
	on := 0
	for i := range 1000 {
		if fs.Evaluate(RequestContext{DeviceID: "d" + itoa(i)})["half"] {
			on++
		}
	}
	if on < 400 || on > 600 {
		t.Errorf("50%% rollout enabled %d of 1000 devices", on)
	}
}

func TestValidateDocument(t *testing.T) {
	bad := map[string]string{
		"feature_flags":  `{"flags": {"x": {"enabled": true, "rollout_percent": 150}}}`,
		"home_layout":    `{"sections": [{"id": "a", "type": "banner"}, {"id": "a", "type": "banner"}]}`,
		"form.biodata":   `{"fields": [{"id": "x", "type": "select", "label_key": "k"}]}`,
		"master.biodata": `{"field_sets": [{"key": "a", "name_key": "n"}], "templates": [], "headers": []}`,
		"master.x":       `[1, 2]`,
	}
	for key, body := range bad {
		if err := ValidateDocument(key, json.RawMessage(body)); err == nil {
			t.Errorf("%s: expected error for %s", key, body)
		}
	}
	good := map[string]string{
		"feature_flags": `{"flags": {"x": {"enabled": true, "rollout_percent": 20, "regions": ["MH"]}}}`,
		"home_layout":   `{"sections": [{"id": "a", "type": "banner", "props": {"title_key": "t"}}]}`,
		"form.biodata":  `{"fields": [{"id": "x", "type": "text", "label_key": "k", "required": true}]}`,
		"master.x":      `{"items": []}`,
	}
	for key, body := range good {
		if err := ValidateDocument(key, json.RawMessage(body)); err != nil {
			t.Errorf("%s: unexpected error %v", key, err)
		}
	}
}
