// ==== danmark-personnummer
inline std::optional<error_kind> validate_compact(std::string_view s) {
    // Only digits (else Characters), exactly ten (else Length).
    if (auto e = check_digits(s, {10})) {
        return e;
    }
    // Positions 5-6 are the year within the century.
    const long long yy = field(s.substr(4, 2));
    // Position 7, the first of the four serial digits, encodes the century.
    const long long d7 = field(s.substr(6, 1));
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    long long century = 0;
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
    if (is_calendar_date(century + yy, field(s.substr(2, 2)), field(s.substr(0, 2)))) {
        return std::nullopt;
    }
    return error_kind::date;
}
// TESTS
void test_checks_seventh_digit_century_matrix() {
    expect("290200-4000", std::nullopt);
    expect("290200-0000", error_kind::date);
    expect("290258-5000", error_kind::date);
    expect("290240-9000", std::nullopt);
}
