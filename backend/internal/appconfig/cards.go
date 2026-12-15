package appconfig

import (
	"fmt"
	"slices"
	"strings"
)

// CardCatalog is the "master.cards" document: occasions for greetings and
// invitations, and the designs they can be drawn in. The app renders cards on
// the phone and shares them; nothing is stored on the server.
type CardCatalog struct {
	Occasions []CardOccasion `json:"occasions"`
	Designs   []CardDesign   `json:"designs"`
}

// CardOccasion is one thing to make a card for, such as Diwali greetings or a
// griha pravesh invitation. Form names the "form.<form>" document.
type CardOccasion struct {
	Key         string   `json:"key"`
	Kind        string   `json:"kind"`
	NameKey     string   `json:"name_key"`
	TitleKey    string   `json:"title_key"`
	HeaderKey   string   `json:"header_key,omitempty"`
	Form        string   `json:"form"`
	Motif       string   `json:"motif"`
	MessageKeys []string `json:"message_keys,omitempty"`
	Designs     []string `json:"designs"`
}

// CardDesign is a layout drawn by the app plus colours.
type CardDesign struct {
	Key     string            `json:"key"`
	Layout  string            `json:"layout"`
	NameKey string            `json:"name_key"`
	Colors  map[string]string `json:"colors"`
}

var (
	cardKinds   = []string{"greeting", "invite"}
	cardLayouts = []string{"festive", "night", "rangoli", "aurora", "poster", "photo"}
	cardMotifs  = []string{"diya", "toran", "mandala", "kalash"}
)

func (c CardCatalog) validate() error {
	if len(c.Occasions) == 0 || len(c.Designs) == 0 {
		return fmt.Errorf("at least one occasion and one design are required")
	}
	designs := map[string]bool{}
	for _, d := range c.Designs {
		if d.Key == "" || d.NameKey == "" || designs[d.Key] {
			return fmt.Errorf("design %q needs a unique key and a name_key", d.Key)
		}
		designs[d.Key] = true
		if !slices.Contains(cardLayouts, d.Layout) {
			return fmt.Errorf("design %s: layout must be one of %s", d.Key, strings.Join(cardLayouts, ", "))
		}
		for _, name := range []string{"primary", "accent", "background", "text"} {
			if !colorRe.MatchString(d.Colors[name]) {
				return fmt.Errorf("design %s: colors.%s must look like #RRGGBB", d.Key, name)
			}
		}
	}
	seen := map[string]bool{}
	for _, o := range c.Occasions {
		if o.Key == "" || o.NameKey == "" || o.TitleKey == "" || o.Form == "" || seen[o.Key] {
			return fmt.Errorf("occasion %q needs a unique key, a name_key, a title_key and a form", o.Key)
		}
		seen[o.Key] = true
		if !slices.Contains(cardKinds, o.Kind) {
			return fmt.Errorf("occasion %s: kind must be one of %s", o.Key, strings.Join(cardKinds, ", "))
		}
		if !slices.Contains(cardMotifs, o.Motif) {
			return fmt.Errorf("occasion %s: motif must be one of %s", o.Key, strings.Join(cardMotifs, ", "))
		}
		if len(o.Designs) == 0 {
			return fmt.Errorf("occasion %s: at least one design is required", o.Key)
		}
		for _, d := range o.Designs {
			if !designs[d] {
				return fmt.Errorf("occasion %s: unknown design %q", o.Key, d)
			}
		}
	}
	return nil
}
