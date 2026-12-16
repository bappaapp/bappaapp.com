// Command contentsync keeps the app's data in JSON files under data/:
// library items in content/, config documents in config/, UI strings in
// strings/ and the daily stories in stories/. Pull writes them from the API; push uploads what changed through
// the admin API (strings, then config, then content).
//
//	BAPPA_TOKEN=$(go run ./cmd/api admin-token +919800000000) \
//	  go run ./cmd/contentsync [-api URL] [-dir ../data] [-dry-run] pull|push
//
// A token comes from "api admin-token" (see the README).
package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"io/fs"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"time"

	"bappaapp.com/backend/internal/content"
)

func main() {
	api := flag.String("api", "http://localhost:8080", "API base URL")
	dir := flag.String("dir", "../data", "data folder")
	dry := flag.Bool("dry-run", false, "push: only check the files and report what would change")
	flag.Usage = func() {
		fmt.Fprintln(os.Stderr, "usage: contentsync [flags] pull|push  (token in BAPPA_TOKEN)")
		flag.PrintDefaults()
	}
	flag.Parse()
	c := client{base: strings.TrimRight(*api, "/"), token: os.Getenv("BAPPA_TOKEN"), http: &http.Client{Timeout: 30 * time.Second}}
	if c.token == "" {
		fail(errors.New("set BAPPA_TOKEN (see: api admin-token)"))
	}
	var err error
	switch flag.Arg(0) {
	case "pull":
		err = pullAll(c, *dir)
	case "push":
		err = pushAll(c, *dir, *dry)
	default:
		flag.Usage()
		os.Exit(2)
	}
	if err != nil {
		fail(err)
	}
}

func fail(err error) {
	fmt.Fprintln(os.Stderr, "contentsync:", err)
	os.Exit(1)
}

func pullAll(c client, dir string) error {
	if err := pullStrings(c, filepath.Join(dir, "strings")); err != nil {
		return err
	}
	if err := pullConfig(c, filepath.Join(dir, "config")); err != nil {
		return err
	}
	if err := pull(c, filepath.Join(dir, "content")); err != nil {
		return err
	}
	return pullStories(c, filepath.Join(dir, "stories"))
}

func pushAll(c client, dir string, dry bool) error {
	var problems []string
	for _, part := range []struct {
		name string
		push func(client, string, bool) (int, int, []string, error)
	}{{"strings", pushStrings}, {"config", pushConfig}, {"content", push}, {"stories", pushStories}} {
		files, changed, probs, err := part.push(c, filepath.Join(dir, part.name), dry)
		if err != nil {
			return err
		}
		fmt.Printf("%s: %d files, %d changed\n", part.name, files, changed)
		problems = append(problems, probs...)
	}
	if len(problems) > 0 {
		return errors.New("\n  " + strings.Join(problems, "\n  "))
	}
	return nil
}

func pull(c client, dir string) error {
	var list struct {
		Items []content.Summary `json:"items"`
	}
	if err := c.do("GET", "/admin/v1/content?limit=1000", nil, &list); err != nil {
		return err
	}
	for _, it := range list.Items {
		rec, err := c.record(it.Slug)
		if err != nil {
			return err
		}
		p := Path(dir, rec)
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(p, []byte(Format(rec)), 0o644); err != nil {
			return err
		}
		fmt.Println("wrote", p)
	}
	fmt.Printf("%d items\n", len(list.Items))
	return nil
}

func push(c client, dir string, dry bool) (int, int, []string, error) {
	var files []string
	err := filepath.WalkDir(dir, func(p string, d fs.DirEntry, err error) error {
		if err == nil && !d.IsDir() && strings.HasSuffix(p, ".json") {
			files = append(files, p)
		}
		return err
	})
	if errors.Is(err, fs.ErrNotExist) {
		return 0, 0, nil, nil
	} else if err != nil {
		return 0, 0, nil, err
	}
	var problems []string
	changed := 0
	for _, p := range files {
		src, err := os.ReadFile(p)
		if err != nil {
			return 0, 0, nil, err
		}
		rec, err := Parse(string(src))
		if err == nil && Path(dir, rec) != p {
			err = fmt.Errorf("belongs at %s (type/category/slug)", Path(dir, rec))
		}
		if err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		cur, err := c.record(rec.Slug)
		var notFound notFoundError
		switch {
		case errors.As(err, &notFound):
		case err != nil:
			return 0, 0, nil, err
		case same(cur, rec):
			continue
		}
		changed++
		if dry {
			fmt.Println("would upload", rec.Slug)
			continue
		}
		if err := c.do("PUT", "/admin/v1/content/"+url.PathEscape(rec.Slug), rec, nil); err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		fmt.Println("uploaded", rec.Slug)
	}
	return len(files), changed, problems, nil
}

// same compares two records as their files would show them.
func same(a, b content.Record) bool {
	ta, tb := a, b
	ta.Texts, tb.Texts = nil, nil
	if !reflect.DeepEqual(ta, tb) || len(a.Texts) != len(b.Texts) {
		return false
	}
	sortTexts(a.Texts, a.OriginalLang)
	sortTexts(b.Texts, b.OriginalLang)
	for i := range a.Texts {
		x, y := a.Texts[i], b.Texts[i]
		if x.Kind != y.Kind || x.Lang != y.Lang || x.ReviewStatus != y.ReviewStatus ||
			strings.TrimSpace(x.Body) != strings.TrimSpace(y.Body) {
			return false
		}
	}
	return true
}

type client struct {
	base, token string
	http        *http.Client
}

type notFoundError struct{}

func (notFoundError) Error() string { return "not found" }

func (c client) record(slug string) (content.Record, error) {
	var rec content.Record
	err := c.do("GET", "/admin/v1/content/"+url.PathEscape(slug), nil, &rec)
	return rec, err
}

func (c client) do(method, path string, in, out any) error {
	var body io.Reader
	if in != nil {
		b, err := json.Marshal(in)
		if err != nil {
			return err
		}
		body = bytes.NewReader(b)
	}
	req, err := http.NewRequest(method, c.base+path, body)
	if err != nil {
		return err
	}
	req.Header.Set("Authorization", "Bearer "+c.token)
	req.Header.Set("Content-Type", "application/json")
	res, err := c.http.Do(req)
	if err != nil {
		return err
	}
	defer res.Body.Close()
	data, _ := io.ReadAll(res.Body)
	switch {
	case res.StatusCode == http.StatusNotFound:
		return notFoundError{}
	case res.StatusCode >= 300:
		return fmt.Errorf("%s %s: %d %s", method, path, res.StatusCode, strings.TrimSpace(string(data)))
	}
	if out != nil {
		return json.Unmarshal(data, out)
	}
	return nil
}
