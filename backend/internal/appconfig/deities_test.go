package appconfig

import (
	"encoding/json"
	"os"
	"testing"
)

func TestDeityCatalog(t *testing.T) {
	good := `{"items":[{"key":"ganesh","name_key":"deity.ganesh","days":["tue"],
		"image_url":"https://bappaapp.com/art/ganesha-standing.webp"}]}`
	if err := ValidateDocument("master.deities", json.RawMessage(good)); err != nil {
		t.Fatal(err)
	}
	for name, body := range map[string]string{
		"empty":         `{"items":[]}`,
		"no name":       `{"items":[{"key":"ganesh"}]}`,
		"twice":         `{"items":[{"key":"a","name_key":"x"},{"key":"a","name_key":"y"}]}`,
		"bad day":       `{"items":[{"key":"a","name_key":"x","days":["monday"]}]}`,
		"http picture":  `{"items":[{"key":"a","name_key":"x","image_url":"http://x.org/a.webp"}]}`,
		"unknown field": `{"items":[{"key":"a","name_key":"x","photo":"y"}]}`,
	} {
		if ValidateDocument("master.deities", json.RawMessage(body)) == nil {
			t.Errorf("%s: accepted", name)
		}
	}
}

// The file in the data folder passes the checks the API makes on upload.
func TestDeitiesDataFile(t *testing.T) {
	raw, err := os.ReadFile("../../../data/config/master.deities.json")
	if err != nil {
		t.Skip("no data folder")
	}
	if err := ValidateDocument("master.deities", raw); err != nil {
		t.Fatal(err)
	}
}
