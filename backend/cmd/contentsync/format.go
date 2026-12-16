package main

import (
	"bufio"
	"fmt"
	"path/filepath"
	"slices"
	"strconv"
	"strings"

	"bappaapp.com/backend/internal/content"
)

// A content file is one library item:
//
//	---
//	slug: sukhkarta-dukhharta
//	type: aarti
//	category: ganesh
//	deity: ganesh
//	original_lang: mr
//	status: published
//	sort_order: 1
//	---
//
//	### title mr
//	सुखकर्ता दुःखहर्ता
//
//	### original mr
//	सुखकर्ता दुःखहर्ता वार्ता विघ्नाची ।
//	...
//
// The header holds the item's fields; each "### <kind> <lang>" section is
// one text (kind: title, original, transliteration or meaning). Its texts
// share the item's status: published items have published texts.
// Files live at data/content/<type>/<category>/<slug>.md ("general" when an
// item has no category).

const noCategory = "general"

var kindOrder = []string{"title", "original", "transliteration", "meaning"}

// Path is where rec's file goes under root.
func Path(root string, rec content.Record) string {
	cat := rec.Category
	if cat == "" {
		cat = noCategory
	}
	return filepath.Join(root, rec.Type, cat, rec.Slug+".md")
}

// Format writes rec as a content file.
func Format(rec content.Record) string {
	var b strings.Builder
	b.WriteString("---\n")
	for _, kv := range [][2]string{
		{"slug", rec.Slug}, {"type", rec.Type}, {"category", rec.Category},
		{"deity", rec.Deity}, {"original_lang", rec.OriginalLang},
		{"status", rec.Status}, {"sort_order", strconv.Itoa(rec.SortOrder)},
		{"audio_url", rec.AudioURL},
	} {
		if kv[1] != "" || kv[0] == "category" || kv[0] == "deity" {
			fmt.Fprintf(&b, "%s:%s\n", kv[0], strings.TrimRight(" "+kv[1], " "))
		}
	}
	b.WriteString("---\n")
	texts := slices.Clone(rec.Texts)
	sortTexts(texts, rec.OriginalLang)
	for _, t := range texts {
		fmt.Fprintf(&b, "\n### %s %s\n%s\n", t.Kind, t.Lang, strings.TrimSpace(t.Body))
	}
	return b.String()
}

// Parse reads a content file. Texts take the item's status.
func Parse(src string) (content.Record, error) {
	rec := content.Record{Texts: []content.Text{}}
	sc := bufio.NewScanner(strings.NewReader(src))
	sc.Buffer(make([]byte, 1024*1024), 1024*1024)
	if !sc.Scan() || strings.TrimSpace(sc.Text()) != "---" {
		return rec, fmt.Errorf("must start with a --- header")
	}
	closed := false
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "---" {
			closed = true
			break
		}
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		k, v, ok := strings.Cut(line, ":")
		if !ok {
			return rec, fmt.Errorf("header line %q is not key: value", line)
		}
		v = strings.TrimSpace(v)
		switch strings.TrimSpace(k) {
		case "slug":
			rec.Slug = v
		case "type":
			rec.Type = v
		case "category":
			rec.Category = v
		case "deity":
			rec.Deity = v
		case "original_lang":
			rec.OriginalLang = v
		case "status":
			rec.Status = v
		case "audio_url":
			rec.AudioURL = v
		case "sort_order":
			n, err := strconv.Atoi(v)
			if err != nil {
				return rec, fmt.Errorf("sort_order must be a number")
			}
			rec.SortOrder = n
		default:
			return rec, fmt.Errorf("unknown header field %q", k)
		}
	}
	if !closed {
		return rec, fmt.Errorf("the header has no closing ---")
	}
	if rec.Status == "" {
		rec.Status = "draft"
	}
	review := rec.Status
	if review == "archived" {
		review = "draft"
	}
	var cur *content.Text
	var body []string
	flush := func() {
		if cur != nil {
			cur.Body = strings.TrimSpace(strings.Join(body, "\n"))
			rec.Texts = append(rec.Texts, *cur)
		}
		body = nil
	}
	for sc.Scan() {
		line := sc.Text()
		if rest, ok := strings.CutPrefix(line, "### "); ok {
			flush()
			f := strings.Fields(rest)
			if len(f) != 2 || !slices.Contains(kindOrder, f[0]) {
				return rec, fmt.Errorf("section %q must be \"### <title|original|transliteration|meaning> <lang>\"", line)
			}
			cur = &content.Text{Kind: f[0], Lang: f[1], ReviewStatus: review}
			continue
		}
		if cur == nil {
			if strings.TrimSpace(line) != "" {
				return rec, fmt.Errorf("text %q before the first ### section", line)
			}
			continue
		}
		body = append(body, line)
	}
	flush()
	return rec, sc.Err()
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
