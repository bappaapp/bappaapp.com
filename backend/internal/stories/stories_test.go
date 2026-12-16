package stories

import "testing"

func TestDayValidate(t *testing.T) {
	good := Day{Day: "12-16", Status: "published", Stories: []Story{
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
