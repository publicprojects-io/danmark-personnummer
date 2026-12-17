// ==== danmark-personnummer
private func validateCompact(_ s: [UInt8]) -> ErrorKind? {
    // Only digits (else Characters), exactly ten (else Length).
    if let e = checkDigits(s, 10) {
        return e
    }
    // Positions 5-6 are the year within the century.
    let yy = field(s[4..<6])
    // Position 7, the first of the four serial digits, encodes the century.
    let d7 = field(s[6..<7])
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    let century: Int
    switch d7 {
    case 0...3:
        century = 1900
    case 4, 9:
        century = yy <= 36 ? 2000 : 1900
    default:
        century = yy <= 57 ? 2000 : 1800
    }
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    return isCalendarDate(century + yy, field(s[2..<4]), field(s[0..<2])) ? nil : .date
}
// TESTS
func testChecksSeventhDigitCenturyMatrix() {
    expect("290200-4000", nil)
    expect("290200-0000", .date)
    expect("290258-5000", .date)
    expect("290240-9000", nil)
}
