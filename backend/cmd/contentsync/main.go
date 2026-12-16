// Command contentsync keeps the library's content in data files: pull
// writes every item from the API to data/content, push uploads changed
// files through the admin API.
//
//	BAPPA_TOKEN=$(go run ./cmd/api admin-token +919800000000) \
//	  go run ./cmd/contentsync [-api URL] [-dir ../data/content] pull|push [-dry-run]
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
	dir := flag.String("dir", "../data/content", "content folder")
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
		err = pull(c, *dir)
	case "push":
		err = push(c, *dir, *dry)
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

func push(c client, dir string, dry bool) error {
	var files []string
	err := filepath.WalkDir(dir, func(p string, d fs.DirEntry, err error) error {
		if err == nil && !d.IsDir() && strings.HasSuffix(p, ".md") && d.Name() != "README.md" {
			files = append(files, p)
		}
		return err
	})
	if err != nil {
		return err
	}
	var problems []string
	changed := 0
	for _, p := range files {
		src, err := os.ReadFile(p)
		if err != nil {
			return err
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
			return err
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
	fmt.Printf("%d files, %d changed\n", len(files), changed)
	if len(problems) > 0 {
		return errors.New("\n  " + strings.Join(problems, "\n  "))
	}
	return nil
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
