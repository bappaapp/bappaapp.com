package appconfig

import "testing"

func TestSantCatalog(t *testing.T) {
	good := `{"sants": [{"key": "tukaram", "name_key": "sant.tukaram",
		"look": {"headwear": "pagdi", "headwear_color": "#FFFFFF", "shawl_color": "#E65100", "beard": true, "tilak": "vaishnav"}}]}`
	if err := ValidateDocument("master.sants", []byte(good)); err != nil {
		t.Fatal(err)
	}
	for name, body := range map[string]string{
		"unknown field": `{"sants": [{"key": "a", "name_key": "n", "look": {"headwear": "none", "shawl_color": "#000000", "hat": "x"}}]}`,
		"bad headwear":  `{"sants": [{"key": "a", "name_key": "n", "look": {"headwear": "crown", "shawl_color": "#000000"}}]}`,
		"bad colour":    `{"sants": [{"key": "a", "name_key": "n", "look": {"headwear": "none", "shawl_color": "orange"}}]}`,
		"no name":       `{"sants": [{"key": "a", "look": {"headwear": "none", "shawl_color": "#000000"}}]}`,
		"twice":         `{"sants": [{"key": "a", "name_key": "n", "look": {"headwear": "none", "shawl_color": "#000000"}}, {"key": "a", "name_key": "n", "look": {"headwear": "none", "shawl_color": "#000000"}}]}`,
	} {
		if ValidateDocument("master.sants", []byte(body)) == nil {
			t.Errorf("%s: accepted", name)
		}
	}
}
