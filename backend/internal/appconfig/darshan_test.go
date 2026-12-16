package appconfig

import (
	"encoding/json"
	"strings"
	"testing"
	"time"
)

func darshanFixture() DarshanCatalog {
	colors := map[string]string{"primary": "#FF5722", "accent": "#FFB020", "background": "#2A1D17"}
	c := DarshanCatalog{
		Deities: []DarshanDeity{
			{Key: "ganesh", NameKey: "deity.ganesh", Mantra: "ॐ गं गणपतये नमः", MeaningKey: "m.g", Colors: colors},
			{Key: "shiv", NameKey: "deity.shiv", Mantra: "ॐ नमः शिवाय", MeaningKey: "m.s", Colors: colors},
		},
		Weekdays:  map[string]string{},
		Festivals: map[string]string{"maha_shivratri": "shiv"},
	}
	for _, d := range weekdayKeys {
		c.Weekdays[d] = "ganesh"
	}
	c.Weekdays["mon"] = "shiv"
	return c
}

func TestDarshanPick(t *testing.T) {
	c := darshanFixture()
	monday := time.Date(2026, 12, 14, 0, 0, 0, 0, time.UTC)
	tuesday := monday.AddDate(0, 0, 1)

	if d, f := c.Pick(monday, nil); d.Key != "shiv" || f != "" {
		t.Errorf("monday: got %s %q, want shiv by weekday", d.Key, f)
	}
	if d, f := c.Pick(tuesday, nil); d.Key != "ganesh" || f != "" {
		t.Errorf("tuesday: got %s %q, want ganesh", d.Key, f)
	}
	if d, f := c.Pick(tuesday, []string{"some_vrat", "maha_shivratri"}); d.Key != "shiv" || f != "maha_shivratri" {
		t.Errorf("festival day: got %s %q, want shiv for maha_shivratri", d.Key, f)
	}
}

func TestDarshanValidate(t *testing.T) {
	if err := darshanFixture().validate(); err != nil {
		t.Fatalf("valid catalog: %v", err)
	}
	cases := map[string]func(c *DarshanCatalog){
		"weekdays.sun is missing": func(c *DarshanCatalog) { delete(c.Weekdays, "sun") },
		"unknown deity":           func(c *DarshanCatalog) { c.Weekdays["fri"] = "zeus" },
		"festivals.holi":          func(c *DarshanCatalog) { c.Festivals["holi"] = "krishna" },
		"must be an https URL":    func(c *DarshanCatalog) { c.Deities[0].ImageURL = "http://x/a.jpg" },
		"colors.accent":           func(c *DarshanCatalog) { c.Deities[1].Colors = map[string]string{"primary": "#000000"} },
		"needs a unique key":      func(c *DarshanCatalog) { c.Deities[1].Key = "ganesh" },
		"exactly sun, mon":        func(c *DarshanCatalog) { c.Weekdays["someday"] = "ganesh" },
	}
	for want, breakIt := range cases {
		c := darshanFixture()
		breakIt(&c)
		err := c.validate()
		if err == nil || !strings.Contains(err.Error(), want) {
			t.Errorf("%s: got error %v", want, err)
		}
	}
}

func TestDarshanDocumentIsValidated(t *testing.T) {
	body, _ := json.Marshal(darshanFixture())
	if err := ValidateDocument("master.darshan", body); err != nil {
		t.Fatalf("valid document rejected: %v", err)
	}
	if err := ValidateDocument("master.darshan", json.RawMessage(`{"deities": []}`)); err == nil {
		t.Fatal("empty catalog accepted")
	}
}
