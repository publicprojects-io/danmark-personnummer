// ==== danmark-personnummer
function validateCompact(s: string): ErrorKind | null {
    // Only digits (else Characters), exactly ten (else Length).
    const e = checkDigits(s, [10]);
    if (e) return e;
    // Positions 5-6 are the year within the century.
    const yy = field(s.slice(4, 6));
    // Position 7, the first of the four serial digits, encodes the century.
    const d7 = field(s.slice(6, 7));
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    let century: number;
    if (d7 <= 3) century = 1900;
    else if (d7 === 4 || d7 === 9) century = yy <= 36 ? 2000 : 1900;
    else century = yy <= 57 ? 2000 : 1800;
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    return isCalendarDate(century + yy, field(s.slice(2, 4)), field(s.slice(0, 2))) ? null : "Date";
}
// TESTS
test("checks seventh digit century matrix", () => {
    expect(validate("290200-4000")).toEqual({ valid: true });
    expect(validate("290200-0000")).toEqual({ valid: false, error: "Date" });
    expect(validate("290258-5000")).toEqual({ valid: false, error: "Date" });
    expect(validate("290240-9000")).toEqual({ valid: true });
});
