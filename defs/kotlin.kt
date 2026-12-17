// ==== danmark-personnummer
private fun validateCompact(s: String): ErrorKind? {
    // Only digits (else CHARACTERS), exactly ten (else LENGTH).
    checkDigits(s, 10)?.let { return it }
    // Positions 5-6 are the year within the century.
    val yy = field(s.substring(4, 6))
    // Position 7, the first of the four serial digits, encodes the century.
    val d7 = field(s.substring(6, 7))
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    val century = if (d7 <= 3) {
        1900
    } else if (d7 == 4 || d7 == 9) {
        if (yy <= 36) 2000 else 1900
    } else {
        if (yy <= 57) 2000 else 1800
    }
    // Positions 3-4 month and 1-2 day; the full date must exist (else DATE). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    return if (isCalendarDate(century + yy, field(s.substring(2, 4)), field(s.substring(0, 2)))) {
        null
    } else {
        ErrorKind.DATE
    }
}
// TESTS
@Test
fun checksSeventhDigitCenturyMatrix() {
    expect("290200-4000", null)
    expect("290200-0000", ErrorKind.DATE)
    expect("290258-5000", ErrorKind.DATE)
    expect("290240-9000", null)
}
