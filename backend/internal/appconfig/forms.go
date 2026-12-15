package appconfig

import (
	"fmt"
	"regexp"
	"slices"
	"strings"
	"time"
	"unicode/utf8"
)

var fieldTypes = []string{"text", "textarea", "number", "date", "time", "phone", "select", "boolean"}

// FormField is one input of a server-defined form (CFG-11).
type FormField struct {
	ID       string `json:"id"`
	Type     string `json:"type"`
	LabelKey string `json:"label_key"`
	// SectionKey groups fields under a heading; consecutive fields share it.
	SectionKey string   `json:"section_key,omitempty"`
	Required   bool     `json:"required,omitempty"`
	Options    []string `json:"options,omitempty"`
	// OptionLabelPrefix makes option labels come from i18n keys "<prefix>.<option>".
	OptionLabelPrefix string `json:"option_label_prefix,omitempty"`
	MaxLength         int    `json:"max_length,omitempty"`
}

type FormSchema struct {
	Fields []FormField `json:"fields"`
}

// Form-value error codes, shown by the apps through i18n.
const (
	ErrRequired = "required"
	ErrInvalid  = "invalid"
	ErrTooLong  = "too_long"
)

var formPhoneRe = regexp.MustCompile(`^\+?[0-9][0-9 -]{6,18}$`)

func (f FormField) maxLength() int {
	if f.MaxLength > 0 {
		return f.MaxLength
	}
	if f.Type == "textarea" {
		return 2000
	}
	return 200
}

// ValidateDraft is Validate for a draft: values given must be well formed,
// but required fields may still be empty.
func (fs FormSchema) ValidateDraft(data map[string]any) map[string]string {
	errs := fs.Validate(data)
	for id, code := range errs {
		if code == ErrRequired {
			delete(errs, id)
		}
	}
	return errs
}

// Validate checks values from a JSON object against the schema and returns
// field id → error code. Fields not in the schema are left alone, so data
// survives when an admin removes a field.
func (fs FormSchema) Validate(data map[string]any) map[string]string {
	errs := map[string]string{}
	for _, f := range fs.Fields {
		v, present := data[f.ID]
		if s, ok := v.(string); ok && strings.TrimSpace(s) == "" {
			present = false
		}
		if v == nil {
			present = false
		}
		if !present {
			if f.Required {
				errs[f.ID] = ErrRequired
			}
			continue
		}
		if code := f.check(v); code != "" {
			errs[f.ID] = code
		}
	}
	return errs
}

func (f FormField) check(v any) string {
	switch f.Type {
	case "number":
		n, ok := v.(float64)
		if !ok || n < 0 || n > 1e9 {
			return ErrInvalid
		}
		return ""
	case "boolean":
		if _, ok := v.(bool); !ok {
			return ErrInvalid
		}
		return ""
	}
	s, ok := v.(string)
	if !ok {
		return ErrInvalid
	}
	if utf8.RuneCountInString(s) > f.maxLength() {
		return ErrTooLong
	}
	switch f.Type {
	case "date":
		if _, err := time.Parse("2006-01-02", s); err != nil {
			return ErrInvalid
		}
	case "time":
		if _, err := time.Parse("15:04", s); err != nil {
			return ErrInvalid
		}
	case "phone":
		if !formPhoneRe.MatchString(s) {
			return ErrInvalid
		}
	case "select":
		if !slices.Contains(f.Options, s) {
			return ErrInvalid
		}
	}
	return ""
}

// BiodataCatalog lists the biodata field sets, designs and header lines (M4).
// It lives in the "master.biodata" config document.
type BiodataCatalog struct {
	FieldSets []BiodataFieldSet `json:"field_sets"`
	Templates []BiodataTemplate `json:"templates"`
	Headers   []BiodataHeader   `json:"headers"`
}

// BiodataFieldSet is a community format; Form names the "form.<form>" document.
type BiodataFieldSet struct {
	Key     string `json:"key"`
	Form    string `json:"form"`
	NameKey string `json:"name_key"`
}

// BiodataTemplate is a design: a layout drawn by the app plus colours.
type BiodataTemplate struct {
	Key     string            `json:"key"`
	Layout  string            `json:"layout"`
	NameKey string            `json:"name_key"`
	Premium bool              `json:"premium,omitempty"`
	Colors  map[string]string `json:"colors"`
}

// BiodataHeader is the line at the top, such as "॥ श्री गणेशाय नमः ॥".
type BiodataHeader struct {
	Key      string `json:"key"`
	LabelKey string `json:"label_key"`
	TextKey  string `json:"text_key,omitempty"`
	Shloka   string `json:"shloka,omitempty"`
}

var (
	biodataLayouts = []string{"classic", "modern", "minimal"}
	colorRe        = regexp.MustCompile(`^#[0-9a-fA-F]{6}$`)
)

func (c BiodataCatalog) FieldSet(key string) (BiodataFieldSet, bool) {
	i := slices.IndexFunc(c.FieldSets, func(f BiodataFieldSet) bool { return f.Key == key })
	if i < 0 {
		return BiodataFieldSet{}, false
	}
	return c.FieldSets[i], true
}

func (c BiodataCatalog) Template(key string) (BiodataTemplate, bool) {
	i := slices.IndexFunc(c.Templates, func(t BiodataTemplate) bool { return t.Key == key })
	if i < 0 {
		return BiodataTemplate{}, false
	}
	return c.Templates[i], true
}

func (c BiodataCatalog) HasHeader(key string) bool {
	return slices.ContainsFunc(c.Headers, func(h BiodataHeader) bool { return h.Key == key })
}

func (c BiodataCatalog) validate() error {
	if len(c.FieldSets) == 0 {
		return fmt.Errorf("at least one field set is required")
	}
	seen := map[string]bool{}
	for _, f := range c.FieldSets {
		if f.Key == "" || f.Form == "" || f.NameKey == "" || seen["f:"+f.Key] {
			return fmt.Errorf("field set %q needs a unique key, a form and a name_key", f.Key)
		}
		seen["f:"+f.Key] = true
	}
	for _, t := range c.Templates {
		if t.Key == "" || t.NameKey == "" || seen["t:"+t.Key] {
			return fmt.Errorf("template %q needs a unique key and a name_key", t.Key)
		}
		seen["t:"+t.Key] = true
		if !slices.Contains(biodataLayouts, t.Layout) {
			return fmt.Errorf("template %s: layout must be one of %s", t.Key, strings.Join(biodataLayouts, ", "))
		}
		for _, name := range []string{"primary", "accent", "background", "text"} {
			if !colorRe.MatchString(t.Colors[name]) {
				return fmt.Errorf("template %s: colors.%s must look like #RRGGBB", t.Key, name)
			}
		}
	}
	for _, h := range c.Headers {
		if h.Key == "" || h.LabelKey == "" || seen["h:"+h.Key] {
			return fmt.Errorf("header %q needs a unique key and a label_key", h.Key)
		}
		seen["h:"+h.Key] = true
	}
	return nil
}
