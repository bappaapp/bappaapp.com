package appconfig

import (
	"fmt"
	"net/url"
	"time"
)

// DarshanCatalog is the "master.darshan" document behind the home screen's
// daily darshan: which deity each weekday belongs to, which festivals
// override that, and what to show for each deity.
type DarshanCatalog struct {
	Deities []DarshanDeity `json:"deities"`
	// Weekdays maps mon..sun to a deity key; all seven are required.
	Weekdays map[string]string `json:"weekdays"`
	// Festivals maps a festival key (as in festival_dates) to a deity key.
	// On that festival's date it wins over the weekday.
	Festivals map[string]string `json:"festivals,omitempty"`
}

// DarshanDeity is what the app shows for one deity. The mantra is kept as
// written (usually Sanskrit or Marathi); its meaning is translated.
type DarshanDeity struct {
	Key        string `json:"key"`
	NameKey    string `json:"name_key"`
	Mantra     string `json:"mantra"`
	MeaningKey string `json:"meaning_key"`
	// Symbol is drawn in the deity's halo until a photo is licensed.
	Symbol string `json:"symbol,omitempty"`
	// ImageURL is an https photo the app shows instead, when set.
	ImageURL string `json:"image_url,omitempty"`
	// SceneURL is an https backdrop behind the deity in the story.
	SceneURL string `json:"scene_url,omitempty"`
	// Aarti is the slug of a content item to open from the darshan.
	Aarti string `json:"aarti,omitempty"`
	// Colors: primary, accent and background, each #RRGGBB.
	Colors map[string]string `json:"colors"`
}

var weekdayKeys = []string{"sun", "mon", "tue", "wed", "thu", "fri", "sat"}

// WeekdayKey is mon..sun for a date, matching DarshanCatalog.Weekdays.
func WeekdayKey(d time.Time) string { return weekdayKeys[d.Weekday()] }

func (c DarshanCatalog) deity(key string) (DarshanDeity, bool) {
	for _, d := range c.Deities {
		if d.Key == key {
			return d, true
		}
	}
	return DarshanDeity{}, false
}

// Pick returns the darshan for a date: the deity of the first of the day's
// festivals that has one, otherwise the weekday's deity. festival is the
// key of the festival that won, or "".
func (c DarshanCatalog) Pick(date time.Time, festivals []string) (d DarshanDeity, festival string) {
	for _, f := range festivals {
		if key, ok := c.Festivals[f]; ok {
			if d, ok := c.deity(key); ok {
				return d, f
			}
		}
	}
	d, _ = c.deity(c.Weekdays[WeekdayKey(date)])
	return d, ""
}

func (c DarshanCatalog) validate() error {
	if len(c.Deities) == 0 {
		return fmt.Errorf("at least one deity is required")
	}
	seen := map[string]bool{}
	for _, d := range c.Deities {
		if d.Key == "" || d.NameKey == "" || d.Mantra == "" || d.MeaningKey == "" || seen[d.Key] {
			return fmt.Errorf("deity %q needs a unique key, a name_key, a mantra and a meaning_key", d.Key)
		}
		seen[d.Key] = true
		for _, name := range []string{"primary", "accent", "background"} {
			if !colorRe.MatchString(d.Colors[name]) {
				return fmt.Errorf("deity %s: colors.%s must look like #RRGGBB", d.Key, name)
			}
		}
		for field, v := range map[string]string{"image_url": d.ImageURL, "scene_url": d.SceneURL} {
			if v != "" && !IsHTTPS(v) {
				return fmt.Errorf("deity %s: %s must be an https URL", d.Key, field)
			}
		}
	}
	for _, day := range weekdayKeys {
		key, ok := c.Weekdays[day]
		if !ok {
			return fmt.Errorf("weekdays.%s is missing", day)
		}
		if !seen[key] {
			return fmt.Errorf("weekdays.%s: unknown deity %q", day, key)
		}
	}
	if len(c.Weekdays) != len(weekdayKeys) {
		return fmt.Errorf("weekdays must be exactly sun, mon, tue, wed, thu, fri, sat")
	}
	for f, key := range c.Festivals {
		if !seen[key] {
			return fmt.Errorf("festivals.%s: unknown deity %q", f, key)
		}
	}
	return nil
}

// IsHTTPS reports whether v is an absolute https URL.
func IsHTTPS(v string) bool {
	u, err := url.Parse(v)
	return err == nil && u.Scheme == "https" && u.Host != ""
}
