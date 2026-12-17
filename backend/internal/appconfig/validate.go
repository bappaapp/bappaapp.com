package appconfig

import (
	"bytes"
	"encoding/json"
	"fmt"
	"regexp"
	"slices"
	"strings"
)

var (
	keyRe     = regexp.MustCompile(`^[a-z0-9_]+(\.[a-z0-9_]+)*$`)
	variantRe = regexp.MustCompile(`^[a-z0-9][a-z0-9_-]{0,62}$`)
)

type Section struct {
	ID    string          `json:"id"`
	Type  string          `json:"type"`
	Flag  string          `json:"flag,omitempty"`
	Props json.RawMessage `json:"props,omitempty"`
}

type HomeLayout struct {
	Sections []Section `json:"sections"`
}

// ValidateDocument checks a document body against the shape its key expects (CFG-11).
func ValidateDocument(key string, body json.RawMessage) error {
	if !bytes.HasPrefix(bytes.TrimSpace(body), []byte("{")) {
		return fmt.Errorf("body must be a JSON object")
	}
	switch {
	case key == "feature_flags":
		var fs FlagSet
		if err := strictDecode(body, &fs); err != nil {
			return err
		}
		for name, r := range fs.Flags {
			if r.RolloutPercent != nil && (*r.RolloutPercent < 0 || *r.RolloutPercent > 100) {
				return fmt.Errorf("flag %s: rollout_percent must be 0 to 100", name)
			}
		}
	case key == "home_layout":
		var hl HomeLayout
		if err := strictDecode(body, &hl); err != nil {
			return err
		}
		seen := map[string]bool{}
		for i, s := range hl.Sections {
			if s.ID == "" || s.Type == "" {
				return fmt.Errorf("section %d: id and type are required", i)
			}
			if seen[s.ID] {
				return fmt.Errorf("section id %q is used twice", s.ID)
			}
			seen[s.ID] = true
		}
	case key == "master.biodata":
		var c BiodataCatalog
		if err := strictDecode(body, &c); err != nil {
			return err
		}
		if err := c.validate(); err != nil {
			return err
		}
	case key == "master.cards":
		var c CardCatalog
		if err := strictDecode(body, &c); err != nil {
			return err
		}
		if err := c.validate(); err != nil {
			return err
		}
	case key == "master.library":
		var c LibraryCatalog
		if err := strictDecode(body, &c); err != nil {
			return err
		}
		if err := c.validate(); err != nil {
			return err
		}
	case key == "master.sants":
		var c SantCatalog
		if err := strictDecode(body, &c); err != nil {
			return err
		}
		if err := c.validate(); err != nil {
			return err
		}
	case key == "master.deities":
		var c DeityCatalog
		if err := strictDecode(body, &c); err != nil {
			return err
		}
		if err := c.validate(); err != nil {
			return err
		}
	case key == "master.darshan":
		var c DarshanCatalog
		if err := strictDecode(body, &c); err != nil {
			return err
		}
		if err := c.validate(); err != nil {
			return err
		}
	case strings.HasPrefix(key, "form."):
		var fs FormSchema
		if err := strictDecode(body, &fs); err != nil {
			return err
		}
		if len(fs.Fields) == 0 {
			return fmt.Errorf("a form needs at least one field")
		}
		seen := map[string]bool{}
		for i, f := range fs.Fields {
			switch {
			case f.ID == "" || f.LabelKey == "":
				return fmt.Errorf("field %d: id and label_key are required", i)
			case !slices.Contains(fieldTypes, f.Type):
				return fmt.Errorf("field %s: type must be one of %s", f.ID, strings.Join(fieldTypes, ", "))
			case f.Type == "select" && len(f.Options) == 0:
				return fmt.Errorf("field %s: a select needs options", f.ID)
			case seen[f.ID]:
				return fmt.Errorf("field id %q is used twice", f.ID)
			}
			seen[f.ID] = true
		}
	}
	return nil
}

func strictDecode(body json.RawMessage, v any) error {
	dec := json.NewDecoder(bytes.NewReader(body))
	dec.DisallowUnknownFields()
	return dec.Decode(v)
}
