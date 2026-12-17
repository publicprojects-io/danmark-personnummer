// ==== danmark-personnummer
static E validate_compact(const char *s, size_t n) {
    // Only digits (else Characters), exactly ten (else Length).
    E r = check_digits(s, n, (const size_t[]){10}, 1);
    if (r != E_OK) {
        return r;
    }
    // Positions 5-6 are the year within the century.
    uint32_t yy = field(s + 4, 2);
    // Position 7, the first of the four serial digits, encodes the century.
    uint32_t d7 = field(s + 6, 1);
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    uint32_t century;
    if (d7 <= 3) {
        century = 1900;
    } else if (d7 == 4 || d7 == 9) {
        century = yy <= 36 ? 2000 : 1900;
    } else {
        century = yy <= 57 ? 2000 : 1800;
    }
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    if (is_calendar_date(century + yy, field(s + 2, 2), field(s, 2))) {
        return E_OK;
    }
    return E_DATE;
}
// TESTS
static void test_checks_seventh_digit_century_matrix(void) {
    expect("290200-4000", E_OK);
    expect("290200-0000", E_DATE);
    expect("290258-5000", E_DATE);
    expect("290240-9000", E_OK);
}
