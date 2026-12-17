package appconfig

import (
	"fmt"
	"slices"
)

// DeityCatalog is the "master.deities" document: the deities the app
// knows, the weekdays that are theirs, and their pictures, shown on their
// aartis and stotras.
type DeityCatalog struct {
	Items []Deity `json:"items"`
}

type Deity struct {
	Key     string   `json:"key"`
	NameKey string   `json:"name_key"`
	Days    []string `json:"days,omitempty"`
	// ImageURL is an https cut-out of the deity (transparent background).
	ImageURL string `json:"image_url,omitempty"`
	// SceneURL is an https backdrop to stand the deity in.
	SceneURL string `json:"scene_url,omitempty"`
}

func (c DeityCatalog) validate() error {
	if len(c.Items) == 0 {
		return fmt.Errorf("at least one deity is required")
	}
	seen := map[string]bool{}
	for _, d := range c.Items {
		if !keyRe.MatchString(d.Key) || d.NameKey == "" || seen[d.Key] {
			return fmt.Errorf("deity %q needs a unique key like ganesh and a name_key", d.Key)
		}
		seen[d.Key] = true
		for _, day := range d.Days {
			if !slices.Contains(weekdayKeys, day) {
				return fmt.Errorf("deity %s: day %q must be one of sun..sat", d.Key, day)
			}
		}
		for field, v := range map[string]string{"image_url": d.ImageURL, "scene_url": d.SceneURL} {
			if v != "" && !IsHTTPS(v) {
				return fmt.Errorf("deity %s: %s must be an https URL", d.Key, field)
			}
		}
	}
	return nil
}
