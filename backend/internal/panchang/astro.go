package panchang

import (
	"math"
	"time"
)

// The sun and moon positions a panchang needs, after Meeus, "Astronomical
// Algorithms" (2nd ed.): the sun to about 0.01° (ch. 25) and the moon from
// the larger terms of ch. 47, to well under 0.01°. That puts tithi and
// nakshatra end times within a minute or two of published panchangs, which
// round to the minute anyway.

const (
	j2000 = 2451545.0
	rad   = math.Pi / 180
)

// deltaT is TT − UT in seconds, about 69 s through the 2020s.
const deltaT = 69.0

func julianDay(t time.Time) float64 {
	return float64(t.UnixNano())/86400e9 + 2440587.5
}

func timeOf(jd float64) time.Time {
	ns := (jd - 2440587.5) * 86400e9
	return time.Unix(0, int64(ns)).UTC()
}

// centuries since J2000 in terrestrial time.
func centuries(jd float64) float64 {
	return (jd + deltaT/86400 - j2000) / 36525
}

func norm360(x float64) float64 {
	x = math.Mod(x, 360)
	if x < 0 {
		x += 360
	}
	return x
}

func norm180(x float64) float64 {
	x = norm360(x)
	if x >= 180 {
		x -= 360
	}
	return x
}

func sind(x float64) float64 { return math.Sin(x * rad) }
func cosd(x float64) float64 { return math.Cos(x * rad) }

// sunLongitude is the sun's apparent tropical longitude in degrees.
func sunLongitude(jd float64) float64 {
	T := centuries(jd)
	L0 := 280.46646 + 36000.76983*T + 0.0003032*T*T
	M := 357.52911 + 35999.05029*T - 0.0001537*T*T
	C := (1.914602-0.004817*T-0.000014*T*T)*sind(M) +
		(0.019993-0.000101*T)*sind(2*M) + 0.000289*sind(3*M)
	omega := 125.04 - 1934.136*T
	return norm360(L0 + C - 0.00569 - 0.00478*sind(omega))
}

// moonTerms are Meeus table 47.A: multiples of D, M, M', F and the sine
// coefficient for longitude in 1e-6 degrees.
var moonTerms = [...][5]float64{
	{0, 0, 1, 0, 6288774}, {2, 0, -1, 0, 1274027}, {2, 0, 0, 0, 658314},
	{0, 0, 2, 0, 213618}, {0, 1, 0, 0, -185116}, {0, 0, 0, 2, -114332},
	{2, 0, -2, 0, 58793}, {2, -1, -1, 0, 57066}, {2, 0, 1, 0, 53322},
	{2, -1, 0, 0, 45758}, {0, 1, -1, 0, -40923}, {1, 0, 0, 0, -34720},
	{0, 1, 1, 0, -30383}, {2, 0, 0, -2, 15327}, {0, 0, 1, 2, -12528},
	{0, 0, 1, -2, 10980}, {4, 0, -1, 0, 10675}, {0, 0, 3, 0, 10034},
	{4, 0, -2, 0, 8548}, {2, 1, -1, 0, -7888}, {2, 1, 0, 0, -6766},
	{1, 0, -1, 0, -5163}, {1, 1, 0, 0, 4987}, {2, -1, 1, 0, 4036},
	{2, 0, 2, 0, 3994}, {4, 0, 0, 0, 3861}, {2, 0, -3, 0, 3665},
	{0, 1, -2, 0, -2689}, {2, 0, -1, 2, -2602}, {2, -1, -2, 0, 2390},
	{1, 0, 1, 0, -2348}, {2, -2, 0, 0, 2236}, {0, 1, 2, 0, -2120},
	{0, 2, 0, 0, -2069}, {2, -2, -1, 0, 2048}, {2, 0, 1, -2, -1773},
	{2, 0, 0, 2, -1595}, {4, -1, -1, 0, 1215}, {0, 0, 2, 2, -1110},
	{3, 0, -1, 0, -892}, {2, 1, 1, 0, -810}, {4, -1, -2, 0, 759},
	{0, 2, -1, 0, -713}, {2, 2, -1, 0, -700}, {2, 1, -2, 0, 691},
	{2, -1, 0, -2, 596}, {4, 0, 1, 0, 549}, {0, 0, 4, 0, 537},
	{4, -1, 0, 0, 520}, {1, 0, -2, 0, -487}, {2, 1, 0, -2, -399},
	{0, 0, 2, -2, -381}, {1, 1, 1, 0, 351}, {3, 0, -2, 0, -340},
	{4, 0, -3, 0, 330}, {2, -1, 2, 0, 327}, {0, 2, 1, 0, -323},
	{1, 1, -1, 0, 299}, {2, 0, 3, 0, 294},
}

// moonLongitude is the moon's tropical longitude in degrees, without
// nutation, which cancels in the sun–moon angle and is far below a
// nakshatra's width.
func moonLongitude(jd float64) float64 {
	T := centuries(jd)
	Lp := 218.3164477 + 481267.88123421*T - 0.0015786*T*T
	D := 297.8501921 + 445267.1114034*T - 0.0018819*T*T
	M := 357.5291092 + 35999.0502909*T - 0.0001536*T*T
	Mp := 134.9633964 + 477198.8675055*T + 0.0087414*T*T
	F := 93.2720950 + 483202.0175233*T - 0.0036539*T*T
	A1 := 119.75 + 131.849*T
	A2 := 53.09 + 479264.290*T
	E := 1 - 0.002516*T - 0.0000074*T*T
	sum := 0.0
	for _, t := range moonTerms {
		c := t[4]
		switch math.Abs(t[1]) {
		case 1:
			c *= E
		case 2:
			c *= E * E
		}
		sum += c * sind(t[0]*D+t[1]*M+t[2]*Mp+t[3]*F)
	}
	sum += 3958*sind(A1) + 1962*sind(Lp-F) + 318*sind(A2)
	return norm360(Lp + sum/1e6)
}

// ayanamsa is the Lahiri (Chitrapaksha) ayanamsa in degrees, the one
// Indian panchangs use for nakshatras and rashis.
func ayanamsa(jd float64) float64 {
	years := (jd - j2000) / 365.25
	return 23.857 + years*50.2788/3600
}

// elongation is how far the moon is ahead of the sun; each 12° is a tithi.
func elongation(jd float64) float64 { return norm360(moonLongitude(jd) - sunLongitude(jd)) }

func siderealMoon(jd float64) float64 { return norm360(moonLongitude(jd) - ayanamsa(jd)) }
func siderealSun(jd float64) float64  { return norm360(sunLongitude(jd) - ayanamsa(jd)) }

// yogaAngle is the sum of the sidereal sun and moon; each 360/27° is a yoga.
func yogaAngle(jd float64) float64 { return norm360(siderealMoon(jd) + siderealSun(jd)) }

// sunAltitude is the sun's altitude in degrees at a place, east longitude.
func sunAltitude(jd, lat, lon float64) float64 {
	T := centuries(jd)
	lambda := sunLongitude(jd)
	eps := 23.439291 - 0.0130042*T
	ra := math.Atan2(cosd(eps)*sind(lambda), cosd(lambda)) / rad
	dec := math.Asin(sind(eps)*sind(lambda)) / rad
	d := jd - j2000
	gmst := 280.46061837 + 360.98564736629*d
	H := gmst + lon - ra
	return math.Asin(sind(lat)*sind(dec)+cosd(lat)*cosd(dec)*cosd(H)) / rad
}

// The sun's upper limb on the horizon, with standard refraction.
const horizon = -0.8333

// sunCrossing finds when the sun crosses the horizon between a and b (Julian
// days), rising if the altitude goes up across it.
func sunCrossing(a, b, lat, lon float64) float64 {
	fa := sunAltitude(a, lat, lon) - horizon
	for range 50 {
		m := (a + b) / 2
		fm := sunAltitude(m, lat, lon) - horizon
		if (fm < 0) == (fa < 0) {
			a, fa = m, fm
		} else {
			b = m
		}
	}
	return (a + b) / 2
}

// nextChange finds when angle(jd)/span next moves to a new whole number
// after start, searching up to two days ahead.
func nextChange(start float64, angle func(float64) float64, span float64) float64 {
	idx := math.Floor(angle(start) / span)
	target := norm360((idx + 1) * span)
	g := func(jd float64) float64 { return norm180(angle(jd) - target) }
	a := start
	for b := start + 1.0/24; b <= start+2.5; b += 1.0 / 24 {
		if gb := g(b); gb >= 0 && gb < span {
			for range 40 {
				m := (a + b) / 2
				if g(m) < 0 {
					a = m
				} else {
					b = m
				}
			}
			return (a + b) / 2
		}
		a = b
	}
	return math.NaN()
}

// newMoonNear finds the new moon closest to jd's estimate, within days.
func newMoonNear(guess float64) float64 {
	a, b := guess-4, guess+4
	// Narrow to the stretch where the elongation runs up through 0.
	for {
		m := (a + b) / 2
		if b-a < 1e-6 {
			return m
		}
		if norm180(elongation(m)) < 0 {
			a = m
		} else {
			b = m
		}
	}
}

// meanSynodicDaysPerDegree is how many days the elongation takes to grow 1°.
const meanSynodicDaysPerDegree = 29.530588853 / 360
