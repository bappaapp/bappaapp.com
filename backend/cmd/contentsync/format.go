package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"path/filepath"
	"slices"
	"strings"

	"bappaapp.com/backend/internal/content"
)

// A content file is one library item as JSON:
//
//	{
//	  "slug": "sukhkarta-dukhharta",
//	  "type": "aarti",
//	  "category": "ganesh",
//	  "deity": "ganesh",
//	  "original_lang": "mr",
//	  "status": "published",
//	  "sort_order": 1,
//	  "title": {"mr": "सुखकर्ता दुःखहर्ता", "en": "Sukhkarta Dukhharta"},
//	  "original": {"mr": ["सुखकर्ता दुःखहर्ता वार्ता विघ्नाची ।", "..."]},
//	  "transliteration": {"en": ["..."]},
//	  "meaning": {"en": ["..."]}
//	}
//
// Titles are strings; the other texts are lists of lines ("" for a blank
// line between stanzas), one list per language. Texts share the item's
// status: published items have published texts. Files live at
// data/content/<type>/<category>/<slug>.json ("general" when an item has no
// category).

const noCategory = "general"

var kindOrder = []string{"title", "original", "transliteration", "meaning"}

// Path is where rec's file goes under root.
func Path(root string, rec content.Record) string {
	cat := rec.Category
	if cat == "" {
		cat = noCategory
	}
	return filepath.Join(root, rec.Type, cat, rec.Slug+".json")
}

type file struct {
	Slug            string    `json:"slug"`
	Type            string    `json:"type"`
	Category        string    `json:"category"`
	Deity           string    `json:"deity"`
	OriginalLang    string    `json:"original_lang"`
	Status          string    `json:"status"`
	SortOrder       int       `json:"sort_order"`
	AudioURL        string    `json:"audio_url,omitempty"`
	Title           langTexts `json:"title"`
	Original        langTexts `json:"original"`
	Transliteration langTexts `json:"transliteration,omitempty"`
	Meaning         langTexts `json:"meaning,omitempty"`
}

func (f *file) kind(k string) *langTexts {
	switch k {
	case "title":
		return &f.Title
	case "original":
		return &f.Original
	case "transliteration":
		return &f.Transliteration
	default:
		return &f.Meaning
	}
}

// langTexts is one kind of text in each language, kept in file order.
type langTexts []langText

type langText struct {
	Lang, Body string
	Lines      bool // written as a list of lines rather than one string
}

func (ts langTexts) MarshalJSON() ([]byte, error) {
	var b bytes.Buffer
	b.WriteByte('{')
	for i, t := range ts {
		if i > 0 {
			b.WriteByte(',')
		}
		k, _ := marshal(t.Lang)
		b.Write(k)
		b.WriteByte(':')
		var v []byte
		if t.Lines {
			v, _ = marshal(strings.Split(t.Body, "\n"))
		} else {
			v, _ = marshal(t.Body)
		}
		b.Write(v)
	}
	b.WriteByte('}')
	return b.Bytes(), nil
}

func (ts *langTexts) UnmarshalJSON(data []byte) error {
	dec := json.NewDecoder(bytes.NewReader(data))
	if tok, err := dec.Token(); err != nil || tok != json.Delim('{') {
		return fmt.Errorf("want an object of language: text")
	}
	for dec.More() {
		tok, err := dec.Token()
		if err != nil {
			return err
		}
		lang := tok.(string)
		var raw json.RawMessage
		if err := dec.Decode(&raw); err != nil {
			return err
		}
		var s string
		var lines []string
		switch {
		case json.Unmarshal(raw, &s) == nil:
			*ts = append(*ts, langText{Lang: lang, Body: s})
		case json.Unmarshal(raw, &lines) == nil:
			*ts = append(*ts, langText{Lang: lang, Body: strings.Join(lines, "\n"), Lines: true})
		default:
			return fmt.Errorf("%q: want a string or a list of lines", lang)
		}
	}
	_, err := dec.Token()
	return err
}

func marshal(v any) ([]byte, error) {
	var b bytes.Buffer
	enc := json.NewEncoder(&b)
	enc.SetEscapeHTML(false)
	if err := enc.Encode(v); err != nil {
		return nil, err
	}
	return bytes.TrimRight(b.Bytes(), "\n"), nil
}

// Format writes rec as a content file.
func Format(rec content.Record) string {
	f := file{
		Slug: rec.Slug, Type: rec.Type, Category: rec.Category, Deity: rec.Deity,
		OriginalLang: rec.OriginalLang, Status: rec.Status, SortOrder: rec.SortOrder, AudioURL: rec.AudioURL,
	}
	texts := slices.Clone(rec.Texts)
	sortTexts(texts, rec.OriginalLang)
	for _, t := range texts {
		lt := f.kind(t.Kind)
		*lt = append(*lt, langText{Lang: t.Lang, Body: strings.TrimSpace(t.Body), Lines: t.Kind != "title"})
	}
	raw, _ := marshal(f)
	out, _ := indentJSON(raw)
	return string(out)
}

// Parse reads a content file. Texts take the item's status.
func Parse(src string) (content.Record, error) {
	var f file
	dec := json.NewDecoder(strings.NewReader(src))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&f); err != nil {
		return content.Record{}, err
	}
	if dec.More() {
		return content.Record{}, fmt.Errorf("text after the JSON object")
	}
	rec := content.Record{
		Slug: f.Slug, Type: f.Type, Category: f.Category, Deity: f.Deity, OriginalLang: f.OriginalLang,
		Status: f.Status, SortOrder: f.SortOrder, AudioURL: f.AudioURL, Texts: []content.Text{},
	}
	if rec.Status == "" {
		rec.Status = "draft"
	}
	review := rec.Status
	if review == "archived" {
		review = "draft"
	}
	for _, k := range kindOrder {
		for _, t := range *f.kind(k) {
			rec.Texts = append(rec.Texts, content.Text{Lang: t.Lang, Kind: k, Body: strings.TrimSpace(t.Body), ReviewStatus: review})
		}
	}
	return rec, nil
}

// sortTexts orders texts by kind, then the original language first.
func sortTexts(ts []content.Text, original string) {
	langRank := func(l string) string {
		if l == original {
			return "0"
		}
		return "1" + l
	}
	slices.SortStableFunc(ts, func(a, b content.Text) int {
		if d := slices.Index(kindOrder, a.Kind) - slices.Index(kindOrder, b.Kind); d != 0 {
			return d
		}
		return strings.Compare(langRank(a.Lang), langRank(b.Lang))
	})
}
