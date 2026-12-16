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
			{Lang: "en", Kind: "title", Body: "Ginger and honey", ReviewStatus: "published"},
			{Lang: "mr", Kind: "original", Body: "पहिली ओळ.\n\nदुसरा परिच्छेद.", ReviewStatus: "published"},
			{Lang: "mr", Kind: "title", Body: "आले आणि मध", ReviewStatus: "published"},
		},
	}
	src := Format(rec)
	if !strings.Contains(src, "### title mr\nआले आणि मध\n\n### title en") {
		t.Errorf("titles not in order, original language first:\n%s", src)
	}
	got, err := Parse(src)
	if err != nil {
		t.Fatal(err)
	}
	if !same(got, rec) {
		t.Errorf("round trip changed the record:\n%+v\n%+v", got, rec)
	}
	if want := "../data/content/remedy/cold_cough/ale-madh.md"; Path("../data/content", rec) != want {
		t.Errorf("path %s", Path("../data/content", rec))
	}
	rec.Category = ""
	if !strings.HasSuffix(Path("d", rec), "remedy/general/ale-madh.md") {
		t.Errorf("no category: %s", Path("d", rec))
	}
}

func TestParseTextsTakeTheStatus(t *testing.T) {
	got, err := Parse("---\nslug: x\ntype: aarti\nstatus: draft\n---\n### original mr\nओळ\n")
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
		"no header":       "slug: x\n",
		"unclosed header": "---\nslug: x\n",
		"unknown field":   "---\ncolour: red\n---\n",
		"bad section":     "---\nslug: x\n---\n### lyrics mr\nओळ\n",
		"stray text":      "---\nslug: x\n---\nओळ\n",
		"bad sort":        "---\nsort_order: first\n---\n",
	} {
		if _, err := Parse(src); err == nil {
			t.Errorf("%s: accepted", name)
		}
	}
}
