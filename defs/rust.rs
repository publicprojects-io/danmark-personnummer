// ==== danmark-personnummer
// EXAMPLE: "010180-1234"
/// Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the
/// year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8
/// the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old
/// Modulus-11 check, so only the date is checked.
fn validate_compact(s: &str) -> Result<(), E> {
    // Only digits (else Characters), exactly ten (else Length).
    check_digits(s, &[10])?;
    // Positions 5-6 are the year within the century.
    let yy = field(&s[4..6]);
    // Position 7, the first of the four serial digits, encodes the century.
    let d7 = field(&s[6..7]);
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    let century = match d7 {
        0..=3 => 1900,
        4 | 9 => if yy <= 36 { 2000 } else { 1900 },
        _ => if yy <= 57 { 2000 } else { 1800 },
    };
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    if is_calendar_date(century + yy, field(&s[2..4]), field(&s[0..2])) {
        Ok(())
    } else {
        Err(E::Date)
    }
}
// TESTS
#[test]
fn checks_seventh_digit_century_matrix() {
    assert_eq!(validate("290200-4000"), Ok(()));
    assert_eq!(validate("290200-0000"), Err(E::Date));
    assert_eq!(validate("290258-5000"), Err(E::Date));
    assert_eq!(validate("290240-9000"), Ok(()));
}
