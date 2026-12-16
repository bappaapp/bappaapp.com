package appconfig

import (
	"fmt"
	"regexp"
	"slices"
)

// LibraryCatalog is the "master.library" document behind the app's reading
// tab: shelves (aartis, stotras, mantras, home remedies, ...) and the
// categories inside each. Content items join a shelf by their type and a
// category by their category.
type LibraryCatalog struct {
	Shelves []LibraryShelf `json:"shelves"`
}

type LibraryShelf struct {
	Key string `json:"key"`
	// Type is the content type on this shelf, e.g. "aarti".
	Type    string `json:"type"`
	NameKey string `json:"name_key"`
	DescKey string `json:"desc_key,omitempty"`
	// Icon names a picture the app draws on the shelf's card (flame, book,
	// leaf, ...); Glyph is short text drawn instead, e.g. "ॐ".
	Icon  string `json:"icon,omitempty"`
	Glyph string `json:"glyph,omitempty"`
	// Gradient names one of the app's gradients.
	Gradient string `json:"gradient"`
	// Layout is how an item reads: "verse" (centred, like a printed aarti
	// book) or "prose" (left-aligned paragraphs).
	Layout string `json:"layout,omitempty"`
	// NoteKey, if set, is shown above every item, e.g. a health disclaimer.
	NoteKey string `json:"note_key,omitempty"`
	// Flat shelves open straight on all their items, each labelled with its
	// category, e.g. aartis, where every deity has one.
	Flat       bool              `json:"flat,omitempty"`
	Categories []LibraryCategory `json:"categories,omitempty"`
}

type LibraryCategory struct {
	Key     string `json:"key"`
	NameKey string `json:"name_key"`
}

var (
	libraryGradients = []string{"sunrise", "dusk", "kumkum", "rose", "gold", "teal", "night"}
	libraryLayouts   = []string{"", "verse", "prose"}
	libraryKeyRe     = regexp.MustCompile(`^[a-z0-9]+(_[a-z0-9]+)*$`)
)

func (c LibraryCatalog) validate() error {
	if len(c.Shelves) == 0 {
		return fmt.Errorf("at least one shelf is required")
	}
	shelves, types := map[string]bool{}, map[string]bool{}
	for _, s := range c.Shelves {
		switch {
		case !libraryKeyRe.MatchString(s.Key) || shelves[s.Key]:
			return fmt.Errorf("shelf %q needs a unique key of lowercase letters, digits and _", s.Key)
		case !libraryKeyRe.MatchString(s.Type) || types[s.Type]:
			return fmt.Errorf("shelf %s: type %q must be unique and lowercase", s.Key, s.Type)
		case s.NameKey == "":
			return fmt.Errorf("shelf %s: name_key is required", s.Key)
		case !slices.Contains(libraryGradients, s.Gradient):
			return fmt.Errorf("shelf %s: gradient must be one of %v", s.Key, libraryGradients)
		case !slices.Contains(libraryLayouts, s.Layout):
			return fmt.Errorf("shelf %s: layout must be verse or prose", s.Key)
		}
		shelves[s.Key], types[s.Type] = true, true
		cats := map[string]bool{}
		for _, cat := range s.Categories {
			if !libraryKeyRe.MatchString(cat.Key) || cats[cat.Key] || cat.NameKey == "" {
				return fmt.Errorf("shelf %s: category %q needs a unique key and a name_key", s.Key, cat.Key)
			}
			cats[cat.Key] = true
		}
	}
	return nil
}
