// Package appconfig serves versioned, scoped configuration documents: the
// home layout, feature flags, form schemas and master data (CFG-7 to CFG-12).
package appconfig

import (
	"encoding/json"
	"hash/fnv"
	"slices"
	"strconv"
	"strings"
	"time"
)

// Scope limits where a document variant applies. Empty fields match everything.
type Scope struct {
	Langs         []string   `json:"langs,omitempty"`
	Regions       []string   `json:"regions,omitempty"`
	MinAppVersion string     `json:"min_app_version,omitempty"`
	StartsAt      *time.Time `json:"starts_at,omitempty"`
	EndsAt        *time.Time `json:"ends_at,omitempty"`
	Priority      int        `json:"priority,omitempty"`
}

// RequestContext describes the client asking for config.
type RequestContext struct {
	Lang       string
	Region     string
	AppVersion string
	DeviceID   string
	Now        time.Time
}

func (s Scope) Matches(rc RequestContext) bool {
	if len(s.Langs) > 0 && !slices.Contains(s.Langs, rc.Lang) {
		return false
	}
	if len(s.Regions) > 0 && !slices.ContainsFunc(s.Regions, func(r string) bool { return strings.EqualFold(r, rc.Region) }) {
		return false
	}
	if s.MinAppVersion != "" && CompareVersions(rc.AppVersion, s.MinAppVersion) < 0 {
		return false
	}
	if s.StartsAt != nil && rc.Now.Before(*s.StartsAt) {
		return false
	}
	if s.EndsAt != nil && !rc.Now.Before(*s.EndsAt) {
		return false
	}
	return true
}

func (s Scope) specificity() int {
	n := 0
	for _, set := range []bool{len(s.Langs) > 0, len(s.Regions) > 0, s.MinAppVersion != "", s.StartsAt != nil || s.EndsAt != nil} {
		if set {
			n++
		}
	}
	return n
}

type Document struct {
	ID        int64           `json:"id"`
	Key       string          `json:"key"`
	Variant   string          `json:"variant"`
	Version   int             `json:"version"`
	Scope     Scope           `json:"scope"`
	Body      json.RawMessage `json:"body"`
	Status    string          `json:"status"`
	CreatedAt time.Time       `json:"created_at"`
	CreatedBy string          `json:"created_by,omitempty"`
}

// Resolve picks the document that applies to rc: the highest priority, then
// the most specific scope, then the variant name for a stable result.
func Resolve(docs []Document, rc RequestContext) (Document, bool) {
	var best *Document
	for i := range docs {
		d := &docs[i]
		if !d.Scope.Matches(rc) {
			continue
		}
		if best == nil || better(d, best) {
			best = d
		}
	}
	if best == nil {
		return Document{}, false
	}
	return *best, true
}

func better(a, b *Document) bool {
	if a.Scope.Priority != b.Scope.Priority {
		return a.Scope.Priority > b.Scope.Priority
	}
	if sa, sb := a.Scope.specificity(), b.Scope.specificity(); sa != sb {
		return sa > sb
	}
	return a.Variant < b.Variant
}

// CompareVersions compares dotted versions like "1.4.2" numerically.
// Anything after "+" or "-" is ignored. An empty version is the lowest.
func CompareVersions(a, b string) int {
	pa, pb := versionParts(a), versionParts(b)
	for i := range max(len(pa), len(pb)) {
		var x, y int
		if i < len(pa) {
			x = pa[i]
		}
		if i < len(pb) {
			y = pb[i]
		}
		if x != y {
			if x < y {
				return -1
			}
			return 1
		}
	}
	return 0
}

func versionParts(v string) []int {
	v, _, _ = strings.Cut(v, "+")
	v, _, _ = strings.Cut(v, "-")
	if v == "" {
		return nil
	}
	var out []int
	for _, p := range strings.Split(v, ".") {
		n, _ := strconv.Atoi(p)
		out = append(out, n)
	}
	return out
}

// FlagRule turns a feature on for a scope and, optionally, a share of devices (CFG-9).
type FlagRule struct {
	Enabled        bool `json:"enabled"`
	RolloutPercent *int `json:"rollout_percent,omitempty"`
	Scope
}

type FlagSet struct {
	Flags map[string]FlagRule `json:"flags"`
}

// Evaluate returns each flag's value for rc. A device stays in the same
// rollout bucket for a flag, so raising the percentage only adds devices.
func (fs FlagSet) Evaluate(rc RequestContext) map[string]bool {
	out := make(map[string]bool, len(fs.Flags))
	for name, rule := range fs.Flags {
		on := rule.Enabled && rule.Scope.Matches(rc)
		if on && rule.RolloutPercent != nil {
			on = bucket(name, rc.DeviceID) < *rule.RolloutPercent
		}
		out[name] = on
	}
	return out
}

func bucket(flag, device string) int {
	h := fnv.New32a()
	h.Write([]byte(flag + ":" + device))
	return int(h.Sum32() % 100)
}
