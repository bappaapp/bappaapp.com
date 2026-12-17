package main

// Config documents and UI strings kept as data files next to the content:
//
//	config/<key>.json     the body of the key's "default" variant
//	strings/<name>.json   {"key": {"en": "...", "hi": "...", "mr": "..."}}
//
// Push turns a changed config file into a new version and publishes it, and
// uploads each string value that differs from the API's.

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// pulledConfigs are written by pull even before a file exists for them.
var pulledConfigs = []string{"home_layout", "master.darshan", "master.deities", "master.library", "master.sants"}

// pulledStrings maps a strings file to the key prefixes pull fills it with.
var pulledStrings = map[string][]string{
	"library":  {"library.", "remedy.cat.", "deity."},
	"stories":  {"stories.", "sant."},
	"sadhana":  {"sadhana.", "pranayam.", "surya.", "dhyan.", "jap.", "nav.sadhana"},
	"panchang": {"panchang.", "tithi.", "paksha.", "nakshatra.", "yoga.", "karana.", "masa.", "ritu.", "samvatsara.", "time."},
}

const configVariant = "default"

type configDoc struct {
	Version int             `json:"version"`
	Scope   json.RawMessage `json:"scope"`
	Body    json.RawMessage `json:"body"`
	Status  string          `json:"status"`
}

func (c client) publishedConfig(key string) (configDoc, error) {
	var out struct {
		Versions []configDoc `json:"versions"`
	}
	err := c.do("GET", "/admin/v1/config/"+url.PathEscape(key)+"/"+configVariant, nil, &out)
	if err != nil {
		return configDoc{}, err
	}
	for _, d := range out.Versions {
		if d.Status == "published" {
			return d, nil
		}
	}
	return configDoc{}, notFoundError{}
}

// configKeys lists the keys with a file in dir, plus pulledConfigs.
func configKeys(dir string, withPulled bool) ([]string, error) {
	seen := map[string]bool{}
	if withPulled {
		for _, k := range pulledConfigs {
			seen[k] = true
		}
	}
	files, err := filepath.Glob(filepath.Join(dir, "*.json"))
	if err != nil {
		return nil, err
	}
	for _, f := range files {
		seen[strings.TrimSuffix(filepath.Base(f), ".json")] = true
	}
	keys := make([]string, 0, len(seen))
	for k := range seen {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	return keys, nil
}

func indentJSON(raw []byte) ([]byte, error) {
	var buf bytes.Buffer
	if err := json.Indent(&buf, raw, "", "  "); err != nil {
		return nil, err
	}
	buf.WriteByte('\n')
	return buf.Bytes(), nil
}

// sameJSON compares two documents ignoring formatting and key order.
func sameJSON(a, b []byte) bool {
	var x, y any
	if json.Unmarshal(a, &x) != nil || json.Unmarshal(b, &y) != nil {
		return false
	}
	ja, _ := json.Marshal(x)
	jb, _ := json.Marshal(y)
	return bytes.Equal(ja, jb)
}

func pullConfig(c client, dir string) error {
	keys, err := configKeys(dir, true)
	if err != nil {
		return err
	}
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	for _, key := range keys {
		doc, err := c.publishedConfig(key)
		if errors.As(err, new(notFoundError)) {
			fmt.Println("no published", key)
			continue
		} else if err != nil {
			return err
		}
		b, err := indentJSON(doc.Body)
		if err != nil {
			return err
		}
		p := filepath.Join(dir, key+".json")
		if err := os.WriteFile(p, b, 0o644); err != nil {
			return err
		}
		fmt.Println("wrote", p)
	}
	return nil
}

func pushConfig(c client, dir string, dry bool) (files, changed int, problems []string, err error) {
	keys, err := configKeys(dir, false)
	if err != nil {
		return 0, 0, nil, err
	}
	for _, key := range keys {
		p := filepath.Join(dir, key+".json")
		body, err := os.ReadFile(p)
		if err != nil {
			return 0, 0, nil, err
		}
		files++
		if !json.Valid(body) {
			problems = append(problems, p+": not valid JSON")
			continue
		}
		cur, err := c.publishedConfig(key)
		scope := json.RawMessage(`{}`)
		switch {
		case errors.As(err, new(notFoundError)):
		case err != nil:
			return 0, 0, nil, err
		case sameJSON(cur.Body, body):
			continue
		default:
			scope = cur.Scope
		}
		changed++
		if dry {
			fmt.Println("would publish config", key)
			continue
		}
		var draft configDoc
		path := "/admin/v1/config/" + url.PathEscape(key) + "/" + configVariant
		in := map[string]json.RawMessage{"scope": scope, "body": body}
		if err := c.do("POST", path, in, &draft); err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		if err := c.do("POST", fmt.Sprintf("%s/versions/%d/publish", path, draft.Version), nil, nil); err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		fmt.Printf("published config %s v%d\n", key, draft.Version)
	}
	return files, changed, problems, nil
}

// stringSet maps key -> lang -> value.
type stringSet map[string]map[string]string

func (c client) strings(prefix string) (stringSet, error) {
	var langs struct {
		Languages []struct {
			Code string `json:"code"`
		} `json:"languages"`
	}
	if err := c.do("GET", "/admin/v1/languages", nil, &langs); err != nil {
		return nil, err
	}
	codes := make([]string, 0, len(langs.Languages))
	for _, l := range langs.Languages {
		codes = append(codes, l.Code)
	}
	var out struct {
		Values stringSet `json:"values"`
	}
	q := url.Values{"langs": {strings.Join(codes, ",")}, "prefix": {prefix}}
	if err := c.do("GET", "/admin/v1/i18n?"+q.Encode(), nil, &out); err != nil {
		return nil, err
	}
	return out.Values, nil
}

func readStrings(p string) (stringSet, error) {
	b, err := os.ReadFile(p)
	if err != nil {
		return nil, err
	}
	var s stringSet
	dec := json.NewDecoder(bytes.NewReader(b))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&s); err != nil {
		return nil, fmt.Errorf("want {\"key\": {\"lang\": \"text\"}}: %w", err)
	}
	return s, nil
}

func writeStrings(p string, s stringSet) error {
	b, err := json.MarshalIndent(s, "", "  ") // maps marshal with sorted keys
	if err != nil {
		return err
	}
	return os.WriteFile(p, append(b, '\n'), 0o644)
}

func pullStrings(c client, dir string) error {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	all, err := c.strings("")
	if err != nil {
		return err
	}
	files, err := filepath.Glob(filepath.Join(dir, "*.json"))
	if err != nil {
		return err
	}
	names := map[string]bool{}
	for _, f := range files {
		names[strings.TrimSuffix(filepath.Base(f), ".json")] = true
	}
	for n := range pulledStrings {
		names[n] = true
	}
	for name := range names {
		p := filepath.Join(dir, name+".json")
		keep := map[string]bool{}
		if old, err := readStrings(p); err == nil {
			for k := range old {
				keep[k] = true
			}
		} else if !errors.Is(err, os.ErrNotExist) {
			return fmt.Errorf("%s: %w", p, err)
		}
		out := stringSet{}
		for k, v := range all {
			if keep[k] || hasAnyPrefix(k, pulledStrings[name]) {
				out[k] = v
			}
		}
		if err := writeStrings(p, out); err != nil {
			return err
		}
		fmt.Println("wrote", p)
	}
	return nil
}

func hasAnyPrefix(s string, prefixes []string) bool {
	for _, p := range prefixes {
		if strings.HasPrefix(s, p) {
			return true
		}
	}
	return false
}

func pushStrings(c client, dir string, dry bool) (files, changed int, problems []string, err error) {
	paths, err := filepath.Glob(filepath.Join(dir, "*.json"))
	if err != nil || len(paths) == 0 {
		return 0, 0, nil, err
	}
	cur, err := c.strings("")
	if err != nil {
		return 0, 0, nil, err
	}
	for _, p := range paths {
		files++
		s, err := readStrings(p)
		if err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		keys := make([]string, 0, len(s))
		for k := range s {
			keys = append(keys, k)
		}
		sort.Strings(keys)
		for _, k := range keys {
			langs := make([]string, 0, len(s[k]))
			for l := range s[k] {
				langs = append(langs, l)
			}
			sort.Strings(langs)
			for _, l := range langs {
				v := s[k][l]
				if cur[k][l] == v {
					continue
				}
				changed++
				if dry {
					fmt.Printf("would set %s [%s]\n", k, l)
					continue
				}
				path := "/admin/v1/i18n/" + url.PathEscape(l) + "/" + url.PathEscape(k)
				if err := c.do("PUT", path, map[string]string{"value": v}, nil); err != nil {
					problems = append(problems, fmt.Sprintf("%s: %s [%s]: %v", p, k, l, err))
					continue
				}
				fmt.Printf("set %s [%s]\n", k, l)
			}
		}
	}
	return files, changed, problems, nil
}
