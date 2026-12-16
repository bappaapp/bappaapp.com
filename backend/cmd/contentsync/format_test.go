package main

import (
	"reflect"
	"strings"
	"testing"

	"bappaapp.com/backend/internal/content"
)

func TestFormatParseRoundTrip(t *testing.T) {
	rec := content.Record{
		Slug: "ale-madh", Type: "remedy", Category: "cold_cough", OriginalLang: "mr",
		Status: "published", SortOrder: 2,
		Texts: []content.Text{
			{Lang: "en", Kind: "title", Body: "Ginger & honey", ReviewStatus: "published"},
			{Lang: "mr", Kind: "original", Body: "पहिली ओळ.\n\nदुसरा परिच्छेद.", ReviewStatus: "published"},
			{Lang: "mr", Kind: "title", Body: "आले आणि मध", ReviewStatus: "published"},
		},
	}
	src := Format(rec)
	for _, want := range []string{
		`"mr": "आले आणि मध",` + "\n    \"en\": \"Ginger & honey\"",
		`"mr": [` + "\n      \"पहिली ओळ.\",\n      \"\",\n      \"दुसरा परिच्छेद.\"",
	} {
		if !strings.Contains(src, want) {
			t.Errorf("missing %q in:\n%s", want, src)
		}
	}
	got, err := Parse(src)
	if err != nil {
		t.Fatal(err)
	}
	if !same(got, rec) {
		t.Errorf("round trip changed the record:\n%+v\n%+v", got, rec)
	}
	if again := Format(got); again != src {
		t.Errorf("format is not stable:\n%s\n%s", src, again)
	}
	if want := "../data/content/remedy/cold_cough/ale-madh.json"; Path("../data/content", rec) != want {
		t.Errorf("path %s", Path("../data/content", rec))
	}
	rec.Category = ""
	if !strings.HasSuffix(Path("d", rec), "remedy/general/ale-madh.json") {
		t.Errorf("no category: %s", Path("d", rec))
	}
}

func TestParseTextsTakeTheStatus(t *testing.T) {
	got, err := Parse(`{"slug": "x", "type": "aarti", "status": "draft", "title": {}, "original": {"mr": "ओळ"}}`)
	if err != nil {
		t.Fatal(err)
	}
	want := []content.Text{{Lang: "mr", Kind: "original", Body: "ओळ", ReviewStatus: "draft"}}
	if !reflect.DeepEqual(got.Texts, want) {
		t.Errorf("texts %+v", got.Texts)
	}
}

func TestParseRejects(t *testing.T) {
	for name, src := range map[string]string{
		"not json":      "slug: x\n",
		"unknown field": `{"colour": "red"}`,
		"bad text":      `{"slug": "x", "original": {"mr": 5}}`,
		"text as list":  `{"slug": "x", "original": ["ओळ"]}`,
		"trailing":      `{"slug": "x"} {}`,
		"bad sort":      `{"sort_order": "first"}`,
	} {
		if _, err := Parse(src); err == nil {
			t.Errorf("%s: accepted", name)
		}
	}
}

func TestSameJSON(t *testing.T) {
	if !sameJSON([]byte(`{"a": 1, "b": [1, 2]}`), []byte("{\n  \"b\": [1,2],\n  \"a\": 1\n}")) {
		t.Error("formatting and key order should not matter")
	}
	if sameJSON([]byte(`{"a": 1}`), []byte(`{"a": 2}`)) {
		t.Error("different values compare equal")
	}
}
