package appconfig

import (
	"encoding/json"
	"testing"
)

func TestFormValidate(t *testing.T) {
	fs := FormSchema{Fields: []FormField{
		{ID: "name", Type: "text", LabelKey: "l", Required: true, MaxLength: 5},
		{ID: "dob", Type: "date", LabelKey: "l", Required: true},
		{ID: "tob", Type: "time", LabelKey: "l"},
		{ID: "height", Type: "number", LabelKey: "l"},
		{ID: "rashi", Type: "select", LabelKey: "l", Options: []string{"mesh", "meen"}},
		{ID: "phone", Type: "phone", LabelKey: "l"},
		{ID: "note", Type: "textarea", LabelKey: "l"},
	}}
	var data map[string]any
	_ = json.Unmarshal([]byte(`{
		"name": "Ramchandra", "dob": "1999-02-30", "tob": "25:00", "height": "tall",
		"rashi": "leo", "phone": "call me", "note": "", "extra": "kept"
	}`), &data)
	got := fs.Validate(data)
	want := map[string]string{
		"name": ErrTooLong, "dob": ErrInvalid, "tob": ErrInvalid, "height": ErrInvalid,
		"rashi": ErrInvalid, "phone": ErrInvalid,
	}
	if len(got) != len(want) {
		t.Fatalf("got %v, want %v", got, want)
	}
	for k, v := range want {
		if got[k] != v {
			t.Errorf("%s = %q, want %q", k, got[k], v)
		}
	}

	_ = json.Unmarshal([]byte(`{"name": "Ram", "dob": "1999-02-28", "tob": "06:30", "height": 172,
		"rashi": "meen", "phone": "+91 98000 00000", "note": "सुस्वभावी"}`), &data)
	if errs := fs.Validate(data); len(errs) != 0 {
		t.Fatalf("valid data rejected: %v", errs)
	}

	if errs := fs.Validate(map[string]any{"name": "  "}); errs["name"] != ErrRequired || errs["dob"] != ErrRequired {
		t.Fatalf("blank required fields: %v", errs)
	}
}

func TestMaxLengthCountsCharactersNotBytes(t *testing.T) {
	fs := FormSchema{Fields: []FormField{{ID: "n", Type: "text", LabelKey: "l", MaxLength: 4}}}
	if errs := fs.Validate(map[string]any{"n": "गणेश"}); len(errs) != 0 {
		t.Fatalf("4 Devanagari code points should fit max_length 4: %v", errs)
	}
}

func TestBiodataCatalogValidation(t *testing.T) {
	good := `{"field_sets": [{"key": "general", "form": "biodata", "name_key": "n"}],
		"templates": [{"key": "t", "layout": "classic", "name_key": "n",
			"colors": {"primary": "#aa0000", "accent": "#ffcc00", "background": "#ffffff", "text": "#111111"}}],
		"headers": [{"key": "ganesh", "label_key": "l", "text_key": "t"}]}`
	if err := ValidateDocument("master.biodata", json.RawMessage(good)); err != nil {
		t.Fatalf("good catalog rejected: %v", err)
	}
	bad := []string{
		`{"field_sets": [], "templates": [], "headers": []}`,
		`{"field_sets": [{"key": "g", "form": "f", "name_key": "n"}], "templates": [{"key": "t", "layout": "fancy", "name_key": "n", "colors": {}}], "headers": []}`,
		`{"field_sets": [{"key": "g", "form": "f", "name_key": "n"}], "templates": [{"key": "t", "layout": "classic", "name_key": "n", "colors": {"primary": "red"}}], "headers": []}`,
	}
	for _, b := range bad {
		if err := ValidateDocument("master.biodata", json.RawMessage(b)); err == nil {
			t.Errorf("expected error for %s", b)
		}
	}
}

func TestFormValidateDraft(t *testing.T) {
	fs := FormSchema{Fields: []FormField{
		{ID: "name", Type: "text", LabelKey: "l", Required: true},
		{ID: "dob", Type: "date", LabelKey: "l", Required: true},
		{ID: "phone", Type: "phone", LabelKey: "l"},
	}}
	got := fs.ValidateDraft(map[string]any{"phone": "call me"})
	if len(got) != 1 || got["phone"] != ErrInvalid {
		t.Fatalf("got %v, want only phone invalid: drafts may miss required fields but not hold bad values", got)
	}
	if got := fs.ValidateDraft(map[string]any{}); len(got) != 0 {
		t.Fatalf("empty draft: got %v, want no errors", got)
	}
}
