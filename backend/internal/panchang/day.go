package panchang

import (
	"fmt"
	"math"
	"time"
)

// IST is India Standard Time; panchang times are given in it.
var IST = time.FixedZone("IST", 5*3600+1800)

// Place is where sunrise is reckoned, which decides the day's tithi.
type Place struct {
	Key string  `json:"key"`
	Lat float64 `json:"lat"`
	Lon float64 `json:"lon"`
}

// places by region code. Maharashtra reckons from Mumbai, as the common
// Marathi calendars do.
var places = map[string]Place{
	"MH": {"mumbai", 19.0760, 72.8777},
	"GJ": {"ahmedabad", 23.0225, 72.5714},
	"KA": {"bengaluru", 12.9716, 77.5946},
	"GA": {"panaji", 15.4909, 73.8278},
	"DL": {"delhi", 28.6139, 77.2090},
	"MP": {"ujjain", 23.1765, 75.7885},
	"UP": {"varanasi", 25.3176, 82.9739},
	"TN": {"chennai", 13.0827, 80.2707},
	"TG": {"hyderabad", 17.3850, 78.4867},
	"WB": {"kolkata", 22.5726, 88.3639},
}

// PlaceFor returns the place for a region code, Mumbai when unknown.
func PlaceFor(region string) Place {
	if p, ok := places[region]; ok {
		return p
	}
	return places["MH"]
}

// Part is one limb of the panchang: which one is current at sunrise, the
// string key for its name, and when it ends.
type Part struct {
	Index  int    `json:"index"`
	Key    string `json:"key"`
	EndsAt string `json:"ends_at,omitempty"`
}

type Span struct {
	Start string `json:"start"`
	End   string `json:"end"`
}

type Day struct {
	Date       string `json:"date"`
	Weekday    string `json:"weekday"`
	Place      string `json:"place"`
	Sunrise    string `json:"sunrise"`
	Sunset     string `json:"sunset"`
	RahuKaal   Span   `json:"rahu_kaal"`
	Tithi      Part   `json:"tithi"`
	Paksha     string `json:"paksha"`
	Nakshatra  Part   `json:"nakshatra"`
	Yoga       Part   `json:"yoga"`
	Karana     Part   `json:"karana"`
	Masa       Part   `json:"masa"`
	Adhik      bool   `json:"adhik"`
	Ritu       string `json:"ritu"`
	Shaka      int    `json:"shaka"`
	Samvatsara Part   `json:"samvatsara"`
}

var weekdays = [...]string{"sun", "mon", "tue", "wed", "thu", "fri", "sat"}

// rahuPart is which eighth of the daylight is Rahu kaal, by weekday
// (Sunday first), counting from 1.
var rahuPart = [...]int{8, 2, 7, 5, 6, 4, 3}

var karanas = [...]string{"bava", "balava", "kaulava", "taitila", "gara", "vanija", "vishti", "shakuni", "chatushpada", "naga", "kimstughna"}

var ritus = [...]string{"vasant", "grishma", "varsha", "sharad", "hemant", "shishir"}

const nakshatraSpan = 360.0 / 27

// Compute works out the panchang for a date (its year, month and day) at a
// place, as it stands at that day's sunrise.
func Compute(date time.Time, p Place) Day {
	midnight := time.Date(date.Year(), date.Month(), date.Day(), 0, 0, 0, 0, IST)
	j0 := julianDay(midnight)
	rise := sunCrossing(j0, j0+0.5, p.Lat, p.Lon)
	set := sunCrossing(j0+0.5, j0+1, p.Lat, p.Lon)

	d := Day{
		Date:    midnight.Format("2006-01-02"),
		Weekday: weekdays[midnight.Weekday()],
		Place:   p.Key,
		Sunrise: clock(rise),
		Sunset:  clock(set),
	}

	eighth := (set - rise) / 8
	part := rahuPart[midnight.Weekday()]
	d.RahuKaal = Span{clock(rise + eighth*float64(part-1)), clock(rise + eighth*float64(part))}

	// Tithi: 0–14 the bright half (14 is purnima), 15–29 the dark half
	// (29 is amavasya).
	elong := elongation(rise)
	t := int(elong / 12)
	d.Tithi = Part{Index: t, Key: tithiKey(t), EndsAt: stamp(nextChange(rise, elongation, 12))}
	d.Paksha = "shukla"
	if t >= 15 {
		d.Paksha = "krishna"
	}

	n := int(siderealMoon(rise) / nakshatraSpan)
	d.Nakshatra = Part{Index: n, Key: fmt.Sprintf("nakshatra.%d", n+1), EndsAt: stamp(nextChange(rise, siderealMoon, nakshatraSpan))}

	y := int(yogaAngle(rise) / nakshatraSpan)
	d.Yoga = Part{Index: y, Key: fmt.Sprintf("yoga.%d", y+1), EndsAt: stamp(nextChange(rise, yogaAngle, nakshatraSpan))}

	k := karanaIndex(int(elong / 6))
	d.Karana = Part{Index: k, Key: "karana." + karanas[k], EndsAt: stamp(nextChange(rise, elongation, 6))}

	// Amanta months, as in Maharashtra: a month runs from one new moon to
	// the next and is named for the sign the sun is in at its start. A month
	// in which the sun enters no new sign is adhik, an extra month.
	prev := newMoonNear(rise - elong*meanSynodicDaysPerDegree)
	next := newMoonNear(rise + (360-elong)*meanSynodicDaysPerDegree)
	r1, r2 := int(siderealSun(prev)/30), int(siderealSun(next)/30)
	m := (r1 + 1) % 12
	d.Masa = Part{Index: m, Key: fmt.Sprintf("masa.%d", m+1)}
	d.Adhik = r1 == r2
	d.Ritu = ritus[m/2]

	// The Shaka year turns at Chaitra; until then, early in the calendar
	// year, it is still the last one.
	d.Shaka = midnight.Year() - 78
	if midnight.Month() <= time.June && m >= 8 {
		d.Shaka--
	}
	s := (d.Shaka + 11) % 60
	d.Samvatsara = Part{Index: s, Key: fmt.Sprintf("samvatsara.%d", s+1)}
	return d
}

func tithiKey(t int) string {
	switch t {
	case 14:
		return "tithi.purnima"
	case 29:
		return "tithi.amavasya"
	}
	return fmt.Sprintf("tithi.%d", t%15+1)
}

// karanaIndex maps the half-tithi (0–59) to its karana: the first half of
// the bright pratipada is Kimstughna, the last three are Shakuni, Chatushpada
// and Naga, and the seven movable karanas cycle through the rest.
func karanaIndex(half int) int {
	switch {
	case half == 0:
		return 10
	case half >= 57:
		return half - 50
	}
	return (half - 1) % 7
}

func clock(jd float64) string {
	return timeOf(jd).Add(30 * time.Second).In(IST).Format("15:04")
}

func stamp(jd float64) string {
	if math.IsNaN(jd) {
		return ""
	}
	// Round to the minute, as panchangs do.
	t := timeOf(jd).Add(30 * time.Second).Truncate(time.Minute)
	return t.In(IST).Format(time.RFC3339)
}
