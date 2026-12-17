package panchang

import (
	"net/http"
	"strings"
	"time"

	"bappaapp.com/backend/internal/platform/httpx"
)

// panchang returns the day's panchang for ?date=YYYY-MM-DD (default: today
// in India) at the region's reference place (?region=MH; Mumbai by default).
// Names come as string keys, so the app shows them in its own language.
func (h *Handler) panchang(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	date := time.Now().In(IST)
	if v := q.Get("date"); v != "" {
		d, err := time.Parse(dateLayout, v)
		if err != nil {
			return httpx.BadRequest("date must be YYYY-MM-DD")
		}
		if d.Year() < 1900 || d.Year() > 2100 {
			return httpx.BadRequest("date must be between 1900 and 2100")
		}
		date = d
	}
	w.Header().Set("Cache-Control", "public, max-age=3600")
	return httpx.WriteJSON(w, http.StatusOK, Compute(date, PlaceFor(strings.ToUpper(q.Get("region")))))
}
