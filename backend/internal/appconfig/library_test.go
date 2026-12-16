package appconfig

import (
	"encoding/json"
	"os"
	"regexp"
	"strings"
	"testing"
)

func libraryFixture() LibraryCatalog {
	return LibraryCatalog{Shelves: []LibraryShelf{
		{Key: "aarti", Type: "aarti", NameKey: "library.aarti", Gradient: "sunrise", Layout: "verse",
			Categories: []LibraryCategory{{Key: "ganesh", NameKey: "deity.ganesh"}}},
		{Key: "remedy", Type: "remedy", NameKey: "library.remedy", Gradient: "teal", Layout: "prose",
			NoteKey: "library.remedy.note"},
	}}
}

func TestLibraryValidate(t *testing.T) {
	if err := libraryFixture().validate(); err != nil {
		t.Fatalf("valid catalog rejected: %v", err)
	}
	cases := map[string]func(c *LibraryCatalog){
		"no shelves":       func(c *LibraryCatalog) { c.Shelves = nil },
		"duplicate shelf":  func(c *LibraryCatalog) { c.Shelves[1].Key = "aarti" },
		"duplicate type":   func(c *LibraryCatalog) { c.Shelves[1].Type = "aarti" },
		"bad type":         func(c *LibraryCatalog) { c.Shelves[0].Type = "Aarti Songs" },
		"missing name":     func(c *LibraryCatalog) { c.Shelves[0].NameKey = "" },
		"unknown gradient": func(c *LibraryCatalog) { c.Shelves[0].Gradient = "neon" },
		"unknown layout":   func(c *LibraryCatalog) { c.Shelves[0].Layout = "grid" },
		"duplicate category": func(c *LibraryCatalog) {
			c.Shelves[0].Categories = append(c.Shelves[0].Categories, c.Shelves[0].Categories[0])
		},
		"category no name": func(c *LibraryCatalog) { c.Shelves[0].Categories[0].NameKey = "" },
	}
	for name, breakIt := range cases {
		c := libraryFixture()
		breakIt(&c)
		if err := c.validate(); err == nil {
			t.Errorf("%s: accepted", name)
		}
	}
}

func TestLibraryDocumentIsValidated(t *testing.T) {
	body, _ := json.Marshal(libraryFixture())
	if err := ValidateDocument("master.library", body); err != nil {
		t.Fatalf("valid document rejected: %v", err)
	}
	if err := ValidateDocument("master.library", json.RawMessage(`{"shelves": [], "extra": 1}`)); err == nil {
		t.Fatal("bad document accepted")
	}
}

// The library the migration seeds must pass the same validation as an
// admin's publish.
func TestSeededLibraryIsValid(t *testing.T) {
	sql, err := os.ReadFile("../../migrations/0010_library.sql")
	if err != nil {
		t.Fatal(err)
	}
	m := regexp.MustCompile(`(?s)'master\.library', 'default', 1, '\{\}', \$t\$(.*?)\$t\$`).FindSubmatch(sql)
	if m == nil {
		t.Fatal("master.library not found in the migration")
	}
	if err := ValidateDocument("master.library", json.RawMessage(m[1])); err != nil {
		t.Fatalf("seeded library is invalid: %v", err)
	}
	if !strings.Contains(string(m[1]), `"note_key": "library.remedy.note"`) {
		t.Error("remedies lost their note")
	}
}
