// ==== danmark-personnummer
/// The longest compact form a valid value can have.
const max_compact_length: usize = 10;

fn validateCompact(s: []const u8) ?ErrorKind {
    // Only digits (else Characters), exactly ten (else Length).
    if (checkDigits(s, &.{10})) |e| return e;
    // Positions 5-6 are the year within the century.
    const yy = field(s[4..6]);
    // Position 7, the first of the four serial digits, encodes the century.
    const d7 = field(s[6..7]);
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    const century: i64 = switch (d7) {
        0...3 => 1900,
        4, 9 => if (yy <= 36) 2000 else 1900,
        else => if (yy <= 57) 2000 else 1800,
    };
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    if (isCalendarDate(century + yy, field(s[2..4]), field(s[0..2]))) return null;
    return .date;
}
// TESTS
test "checks_seventh_digit_century_matrix" {
    try expect("290200-4000", null);
    try expect("290200-0000", .date);
    try expect("290258-5000", .date);
    try expect("290240-9000", null);
}
