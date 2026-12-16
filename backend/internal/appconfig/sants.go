package appconfig

import (
	"fmt"
	"regexp"
	"slices"
)

// SantCatalog is the "master.sants" document: the saints whose abhangs and
// sayings appear in the daily stories, with how the app draws each one
// until there is artwork (ImageURL).
type SantCatalog struct {
	Sants []Sant `json:"sants"`
}

type Sant struct {
	Key     string `json:"key"`
	NameKey string `json:"name_key"`
	// ImageURL, if set, is a portrait to show instead of the drawing.
	ImageURL string   `json:"image_url,omitempty"`
	Look     SantLook `json:"look"`
}

// SantLook describes the drawn portrait.
type SantLook struct {
	// Headwear: pagdi (turban), topi (cap), pallu (sari over the head) or none.
	Headwear      string `json:"headwear"`
	HeadwearColor string `json:"headwear_color,omitempty"`
	ShawlColor    string `json:"shawl_color"`
	Skin          string `json:"skin,omitempty"`
	Beard         bool   `json:"beard,omitempty"`
	// Tilak: vaishnav (the U of gopichandan), shaiva (three lines) or none.
	Tilak string `json:"tilak,omitempty"`
}

var (
	santHeadwear = []string{"pagdi", "topi", "pallu", "none"}
	santTilak    = []string{"", "vaishnav", "shaiva", "none"}
	hexColorRe   = regexp.MustCompile(`^#[0-9A-Fa-f]{6}$`)
)

func (c SantCatalog) validate() error {
	seen := map[string]bool{}
	for _, s := range c.Sants {
		l := s.Look
		switch {
		case !libraryKeyRe.MatchString(s.Key) || seen[s.Key]:
			return fmt.Errorf("sant %q needs a unique key of lowercase letters, digits and _", s.Key)
		case s.NameKey == "":
			return fmt.Errorf("sant %s: name_key is required", s.Key)
		case !slices.Contains(santHeadwear, l.Headwear):
			return fmt.Errorf("sant %s: headwear must be one of %v", s.Key, santHeadwear)
		case !slices.Contains(santTilak, l.Tilak):
			return fmt.Errorf("sant %s: tilak must be vaishnav, shaiva or none", s.Key)
		case !hexColorRe.MatchString(l.ShawlColor),
			l.HeadwearColor != "" && !hexColorRe.MatchString(l.HeadwearColor),
			l.Skin != "" && !hexColorRe.MatchString(l.Skin):
			return fmt.Errorf("sant %s: colours are #RRGGBB", s.Key)
		}
		seen[s.Key] = true
	}
	return nil
}
