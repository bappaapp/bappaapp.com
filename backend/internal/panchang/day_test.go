package panchang

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

func day(s string) Day {
	t, _ := time.Parse("2006-01-02", s)
	return Compute(t, PlaceFor("MH"))
}

// Dates from the Marathi calendar that any panchang agrees on.
func TestFestivalDays(t *testing.T) {
	cases := []struct {
		date  string
		masa  int // Chaitra = 0
		adhik bool
		tithi int // 0–29
		shaka int
		what  string
	}{
		{"2024-04-09", 0, false, 0, 1946, "Gudi Padwa"},
		{"2025-03-30", 0, false, 0, 1947, "Gudi Padwa"},
		{"2026-04-01", 0, false, -1, 1948, "Chaitra 2026"},
		{"2025-08-27", 5, false, 3, 1947, "Ganesh Chaturthi"},
		{"2025-07-06", 3, false, 10, 1947, "Ashadhi Ekadashi"},
		{"2025-03-14", 11, false, 14, 1946, "Dhulivandan, Phalgun purnima"},
		{"2025-10-21", 6, false, 29, 1947, "Lakshmi pujan, Ashwin amavasya"},
		{"2025-10-02", 6, false, 9, 1947, "Dasara"},
		{"2026-06-01", 2, true, -1, 1948, "Adhik Jyeshtha 2026"},
		{"2026-06-20", 2, false, -1, 1948, "Nij Jyeshtha 2026"},
	}
	for _, c := range cases {
		d := day(c.date)
		if d.Masa.Index != c.masa || d.Adhik != c.adhik || (c.tithi >= 0 && d.Tithi.Index != c.tithi) || d.Shaka != c.shaka {
			t.Errorf("%s (%s): masa %d adhik %v tithi %d shaka %d; want %d %v %d %d",
				c.date, c.what, d.Masa.Index, d.Adhik, d.Tithi.Index, d.Shaka, c.masa, c.adhik, c.tithi, c.shaka)
		}
	}
}

func TestSamvatsara(t *testing.T) {
	if d := day("2024-06-01"); d.Samvatsara.Key != "samvatsara.38" { // Krodhi
		t.Errorf("2024: %s", d.Samvatsara.Key)
	}
	if d := day("2025-06-01"); d.Samvatsara.Key != "samvatsara.39" { // Vishvavasu
		t.Errorf("2025: %s", d.Samvatsara.Key)
	}
}

// On a purnima the moon stands in the nakshatra the month is named for.
func TestPurnimaNakshatra(t *testing.T) {
	for date, want := range map[string][]int{
		"2025-03-14": {9, 10, 11},  // Phalguna: Purva/Uttara Phalguni
		"2025-11-05": {0, 1, 2},    // Kartika: Krittika by the full moon itself
		"2025-07-10": {18, 19, 20}, // Ashadha: Purva/Uttara Ashadha
	} {
		d := day(date)
		ok := false
		for _, w := range want {
			ok = ok || d.Nakshatra.Index == w
		}
		if !ok || d.Tithi.Index != 14 {
			t.Errorf("%s: tithi %d nakshatra %d, want purnima in %v", date, d.Tithi.Index, d.Nakshatra.Index, want)
		}
	}
}

// The new moon of 19 March 2026 is at 01:23 UT, 06:53 IST, minutes after
// Mumbai's sunrise: amavasya at sunrise, then pratipada, Gudi Padwa.
func TestNewMoonTime(t *testing.T) {
	d := day("2026-03-19")
	end, _ := time.Parse(time.RFC3339, d.Tithi.EndsAt)
	want := time.Date(2026, 3, 19, 1, 23, 0, 0, time.UTC)
	if d.Tithi.Key != "tithi.amavasya" || end.Sub(want).Abs() > 5*time.Minute {
		t.Errorf("tithi %s ends %s, want amavasya ending near %s", d.Tithi.Key, d.Tithi.EndsAt, want.In(IST))
	}
}

func TestSunriseMumbai(t *testing.T) {
	near := func(got, want string) bool {
		g, _ := time.Parse("15:04", got)
		w, _ := time.Parse("15:04", want)
		diff := g.Sub(w)
		return diff < 4*time.Minute && diff > -4*time.Minute
	}
	for date, want := range map[string][2]string{
		"2025-06-21": {"06:02", "19:18"},
		"2025-12-21": {"07:09", "18:06"},
	} {
		d := day(date)
		if !near(d.Sunrise, want[0]) || !near(d.Sunset, want[1]) {
			t.Errorf("%s: %s–%s, want about %s–%s", date, d.Sunrise, d.Sunset, want[0], want[1])
		}
	}
}

func TestEndsAfterSunrise(t *testing.T) {
	d := day("2026-12-17")
	t.Logf("%+v", d)
	for _, p := range []Part{d.Tithi, d.Nakshatra, d.Yoga, d.Karana} {
		e, err := time.Parse(time.RFC3339, p.EndsAt)
		if err != nil || !e.After(time.Date(2026, 12, 17, 6, 0, 0, 0, IST)) || e.After(time.Date(2026, 12, 19, 0, 0, 0, 0, IST)) {
			t.Errorf("%s ends at %q", p.Key, p.EndsAt)
		}
	}
}

func TestHandler(t *testing.T) {
	h := &Handler{}
	mux := http.NewServeMux()
	h.Register(mux)
	rec := httptest.NewRecorder()
	mux.ServeHTTP(rec, httptest.NewRequest("GET", "/v1/panchang?date=2025-08-27&region=mh", nil))
	var d Day
	if rec.Code != 200 || json.Unmarshal(rec.Body.Bytes(), &d) != nil || d.Tithi.Key != "tithi.4" || d.Masa.Key != "masa.6" {
		t.Fatalf("%d %s", rec.Code, rec.Body)
	}
	rec = httptest.NewRecorder()
	mux.ServeHTTP(rec, httptest.NewRequest("GET", "/v1/panchang?date=27-08-2025", nil))
	if rec.Code != 400 {
		t.Errorf("bad date: %d", rec.Code)
	}
}
