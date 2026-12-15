package i18n

import "testing"

func TestMergeUsesFirstLanguageThatHasKey(t *testing.T) {
	byLang := map[string]map[string]string{
		"mr": {"greet": "नमस्कार"},
		"hi": {"greet": "नमस्ते", "bye": "अलविदा"},
		"en": {"greet": "Hello", "bye": "Bye", "only_en": "English"},
	}
	got := Merge([]string{"mr", "hi", "en"}, byLang)
	want := map[string]string{"greet": "नमस्कार", "bye": "अलविदा", "only_en": "English"}
	if len(got) != len(want) {
		t.Fatalf("got %v", got)
	}
	for k, v := range want {
		if got[k] != v {
			t.Errorf("%s = %q, want %q", k, got[k], v)
		}
	}
}

func TestMergeMissingLanguage(t *testing.T) {
	got := Merge([]string{"gu", "en"}, map[string]map[string]string{"en": {"a": "A"}})
	if got["a"] != "A" {
		t.Fatalf("got %v", got)
	}
}
