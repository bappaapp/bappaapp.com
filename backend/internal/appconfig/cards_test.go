package appconfig

import (
	"encoding/json"
	"strings"
	"testing"
)

const goodCards = `{
  "designs": [
    {"key": "marigold", "layout": "festive", "name_key": "card.design.marigold",
     "colors": {"primary": "#B33F00", "accent": "#FFB300", "background": "#FFF8EF", "text": "#2B1A12"}}
  ],
  "occasions": [
    {"key": "diwali", "kind": "greeting", "name_key": "card.occasion.diwali", "title_key": "card.title.diwali",
     "form": "card_greeting", "motif": "diya", "message_keys": ["card.msg.diwali.1"], "designs": ["marigold"]}
  ]
}`

func TestCardCatalog(t *testing.T) {
	if err := ValidateDocument("master.cards", json.RawMessage(goodCards)); err != nil {
		t.Fatalf("good catalog rejected: %v", err)
	}
	bad := map[string]string{
		"unknown design":  `"designs": ["marigold"]}`,
		"unknown kind":    `"kind": "greeting"`,
		"unknown motif":   `"motif": "diya"`,
		"bad colour":      `"#B33F00"`,
		"unknown layout":  `"layout": "festive"`,
		"missing form":    `"form": "card_greeting", `,
		"unknown field":   `"designs": [`,
		"no occasions":    `"occasions": [`,
		"duplicate key":   `"occasions": [`,
		"missing title":   `"title_key": "card.title.diwali",`,
		"no designs used": `"designs": ["marigold"]}`,
	}
	replace := map[string]string{
		"unknown design":  `"designs": ["gold"]}`,
		"unknown kind":    `"kind": "poster"`,
		"unknown motif":   `"motif": "fireworks"`,
		"bad colour":      `"orange"`,
		"unknown layout":  `"layout": "billboard"`,
		"missing form":    ``,
		"unknown field":   `"extra": 1, "designs": [`,
		"no occasions":    `"occasions": [], "old": [`,
		"duplicate key":   `"occasions": [{"key": "diwali", "kind": "greeting", "name_key": "n", "title_key": "t", "form": "f", "motif": "diya", "designs": ["marigold"]},`,
		"missing title":   ``,
		"no designs used": `"designs": []}`,
	}
	for name, old := range bad {
		body := strings.Replace(goodCards, old, replace[name], 1)
		if body == goodCards {
			t.Fatalf("%s: test did not change the document", name)
		}
		if err := ValidateDocument("master.cards", json.RawMessage(body)); err == nil {
			t.Errorf("%s: expected an error", name)
		}
	}
}
