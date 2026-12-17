# ==== danmark-personnummer
def _validate_compact(s: str) -> ErrorKind | None:
    # Only digits (else Characters), exactly ten (else Length).
    shape = _check_digits(s, 10)
    if shape is not None:
        return shape
    # Positions 5-6 are the year within the century.
    yy = _field(s[4:6])
    # Position 7, the first of the four serial digits, encodes the century.
    d7 = _field(s[6:7])
    # CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    # 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    if d7 <= 3:
        century = 1900
    elif d7 in (4, 9):
        century = 2000 if yy <= 36 else 1900
    else:
        century = 2000 if yy <= 57 else 1800
    # Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    # (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    # no checksum is enforced.
    if _is_calendar_date(century + yy, _field(s[2:4]), _field(s[0:2])):
        return None
    return ErrorKind.DATE
# TESTS
def test_checks_seventh_digit_century_matrix() -> None:
    expect("290200-4000", None)
    expect("290200-0000", ErrorKind.DATE)
    expect("290258-5000", ErrorKind.DATE)
    expect("290240-9000", None)
