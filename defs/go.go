// ==== danmark-personnummer
func validateCompact(s string) ErrorKind {
	// Only digits (else Characters), exactly ten (else Length).
	if e := checkDigits(s, 10); e != none {
		return e
	}
	// Positions 5-6 are the year within the century.
	yy := field(s[4:6])
	// Position 7, the first of the four serial digits, encodes the century.
	d7 := field(s[6:7])
	// CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
	// 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
	var century int
	switch {
	case d7 <= 3:
		century = 1900
	case d7 == 4 || d7 == 9:
		if yy <= 36 {
			century = 2000
		} else {
			century = 1900
		}
	default:
		if yy <= 57 {
			century = 2000
		} else {
			century = 1800
		}
	}
	// Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
	// (odd for men, even for women) is not a check digit for numbers issued since 2007, so
	// no checksum is enforced.
	if isCalendarDate(century+yy, field(s[2:4]), field(s[0:2])) {
		return none
	}
	return Date
}
// TESTS
func TestChecksSeventhDigitCenturyMatrix(t *testing.T) {
	expect(t, "290200-4000", none)
	expect(t, "290200-0000", Date)
	expect(t, "290258-5000", Date)
	expect(t, "290240-9000", none)
}
