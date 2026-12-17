package stories

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestDayValidate(t *testing.T) {
	good := Day{Day: "12-16", Status: "published", Stories: []Story{
		{Kind: "dinvishesh", Year: 1971, Title: map[string]string{"mr": "विजय दिवस"}, Text: map[string]string{"mr": "मजकूर"}},
		{Kind: "katha", Title: map[string]string{"mr": "एकलव्य"}, Image: "https://bappaapp.com/art/ekalavya-archer.webp", Scene: "https://bappaapp.com/art/scene-ashram.webp", Text: map[string]string{"mr": "कथा"}},
		{Kind: "suvichar", Text: map[string]string{"mr": "सुविचार", "en": "A thought"}},
		{Kind: "abhang", Sant: "tukaram", Text: map[string]string{"mr": "ओळ"}, Meaning: map[string]string{"en": "meaning"}},
	}}
	if err := good.validate(); err != nil {
		t.Fatal(err)
	}
	for name, edit := range map[string]func(*Day){
		"bad day":           func(d *Day) { d.Day = "13-01" },
		"bad status":        func(d *Day) { d.Status = "live" },
		"no stories":        func(d *Day) { d.Stories = nil },
		"unknown kind":      func(d *Day) { d.Stories[0].Kind = "joke" },
		"abhang no sant":    func(d *Day) { d.Stories[1].Sant = "" },
		"bad sant key":      func(d *Day) { d.Stories[1].Sant = "Sant Tukaram" },
		"no text":           func(d *Day) { d.Stories[0].Text = nil },
		"empty translation": func(d *Day) { d.Stories[0].Text["hi"] = " " },
		"bad language":      func(d *Day) { d.Stories[1].Meaning = map[string]string{"English": "x"} },
		"dinvishesh no title": func(d *Day) {
			d.Stories = append(d.Stories, Story{Kind: "dinvishesh", Text: map[string]string{"mr": "x"}})
		},
		"empty title": func(d *Day) {
			d.Stories = append(d.Stories, Story{Kind: "dinvishesh", Title: map[string]string{"mr": ""}, Text: map[string]string{"mr": "x"}})
		},
		"bad year": func(d *Day) { d.Stories[0].Year = -5 },
		"katha no image": func(d *Day) {
			d.Stories = append(d.Stories, Story{Kind: "katha", Title: map[string]string{"mr": "क"}, Text: map[string]string{"mr": "x"}})
		},
		"katha no title": func(d *Day) {
			d.Stories = append(d.Stories, Story{Kind: "katha", Image: "https://a.b/c.webp", Text: map[string]string{"mr": "x"}})
		},
		"http image":     func(d *Day) { d.Stories[0].Image = "http://bappaapp.com/art/x.webp" },
		"relative scene": func(d *Day) { d.Stories[0].Scene = "/art/scene-ashram.webp" },
	} {
		d := good
		d.Stories = []Story{
			{Kind: "suvichar", Text: map[string]string{"mr": "सुविचार"}},
			{Kind: "abhang", Sant: "tukaram", Text: map[string]string{"mr": "ओळ"}},
		}
		edit(&d)
		if d.validate() == nil {
			t.Errorf("%s: accepted", name)
		}
	}
}

// Every day in the data folder must pass the checks the API makes on upload.
func TestDataFiles(t *testing.T) {
	files, err := filepath.Glob("../../../data/stories/*/*.json")
	if err != nil || len(files) == 0 {
		t.Skip("no data folder")
	}
	for _, f := range files {
		raw, err := os.ReadFile(f)
		if err != nil {
			t.Fatal(err)
		}
		var d Day
		dec := json.NewDecoder(bytes.NewReader(raw))
		dec.DisallowUnknownFields()
		if err := dec.Decode(&d); err != nil {
			t.Errorf("%s: %v", f, err)
			continue
		}
		if err := d.validate(); err != nil {
			t.Errorf("%s: %v", f, err)
		}
		if want := strings.TrimSuffix(filepath.Base(f), ".json"); d.Day != want {
			t.Errorf("%s: day is %q", f, d.Day)
		}
	}
}
