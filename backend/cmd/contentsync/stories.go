package main

// Daily stories as data files: stories/<MM>/<MM-DD>.json, each the body of
// PUT /admin/v1/stories/<MM-DD> ({"day", "status", "stories": [...]}).

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
)

type storyDay struct {
	Day     string            `json:"day"`
	Status  string            `json:"status"`
	Stories []json.RawMessage `json:"stories"`
}

func storyPath(dir, day string) string {
	return filepath.Join(dir, day[:2], day+".json")
}

func pullStories(c client, dir string) error {
	var list struct {
		Days []string `json:"days"`
	}
	if err := c.do("GET", "/admin/v1/stories", nil, &list); err != nil {
		return err
	}
	for _, day := range list.Days {
		var d storyDay
		if err := c.do("GET", "/admin/v1/stories/"+day, nil, &d); err != nil {
			return err
		}
		raw, err := marshal(d)
		if err != nil {
			return err
		}
		out, err := indentJSON(raw)
		if err != nil {
			return err
		}
		p := storyPath(dir, day)
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(p, out, 0o644); err != nil {
			return err
		}
	}
	fmt.Printf("wrote %d days of stories\n", len(list.Days))
	return nil
}

func pushStories(c client, dir string, dry bool) (files, changed int, problems []string, err error) {
	paths, err := filepath.Glob(filepath.Join(dir, "*", "*.json"))
	if err != nil {
		return 0, 0, nil, err
	}
	for _, p := range paths {
		files++
		body, err := os.ReadFile(p)
		if err != nil {
			return 0, 0, nil, err
		}
		var d storyDay
		if err := json.Unmarshal(body, &d); err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		if len(d.Day) != 5 || storyPath(dir, d.Day) != p {
			problems = append(problems, fmt.Sprintf("%s: must be stories/<MM>/<MM-DD>.json for its \"day\" (MM-DD)", p))
			continue
		}
		var cur json.RawMessage
		err = c.do("GET", "/admin/v1/stories/"+d.Day, nil, &cur)
		switch {
		case errors.As(err, new(notFoundError)):
		case err != nil:
			return 0, 0, nil, err
		case sameJSON(cur, body):
			continue
		}
		changed++
		if dry {
			fmt.Println("would upload stories", d.Day)
			continue
		}
		if err := c.do("PUT", "/admin/v1/stories/"+d.Day, json.RawMessage(body), nil); err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		fmt.Println("uploaded stories", d.Day)
	}
	return files, changed, problems, nil
}
