// ==== danmark-personnummer
private static E? ValidateCompact(string s)
{
    // Only digits (else Characters), exactly ten (else Length).
    if (CheckDigits(s, 10) is { } shape)
    {
        return shape;
    }
    // Positions 5-6 are the year within the century.
    var yy = Field(s[4..6]);
    // Position 7, the first of the four serial digits, encodes the century.
    var d7 = Field(s[6..7]);
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    var century = d7 switch
    {
        <= 3 => 1900,
        4 or 9 => yy <= 36 ? 2000 : 1900,
        _ => yy <= 57 ? 2000 : 1800,
    };
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    return IsCalendarDate(century + yy, Field(s[2..4]), Field(s[0..2])) ? null : E.Date;
}
// TESTS
/// <summary>Checks seventh digit century matrix.</summary>
[Fact]
public void ChecksSeventhDigitCenturyMatrix()
{
    Assert.Null(Id.Validate("290200-4000"));
    Assert.Equal(E.Date, Id.Validate("290200-0000"));
    Assert.Equal(E.Date, Id.Validate("290258-5000"));
    Assert.Null(Id.Validate("290240-9000"));
}
