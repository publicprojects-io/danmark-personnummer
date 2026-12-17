// ==== danmark-personnummer
private static function validateCompact(string $s): ?ErrorKind
{
    // Only digits (else Characters), exactly ten (else Length).
    $e = self::checkDigits($s, [10]);
    if ($e !== null) {
        return $e;
    }
    // Positions 5-6 are the year within the century.
    $yy = self::field(substr($s, 4, 2));
    // Position 7, the first of the four serial digits, encodes the century.
    $d7 = self::field(substr($s, 6, 1));
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    if ($d7 <= 3) {
        $century = 1900;
    } elseif ($d7 === 4 || $d7 === 9) {
        $century = $yy <= 36 ? 2000 : 1900;
    } else {
        $century = $yy <= 57 ? 2000 : 1800;
    }
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    if (self::isCalendarDate($century + $yy, self::field(substr($s, 2, 2)), self::field(substr($s, 0, 2)))) {
        return null;
    }
    return ErrorKind::Date;
}
// TESTS
public function testChecksSeventhDigitCenturyMatrix(): void
{
    $this->expect('290200-4000', null);
    $this->expect('290200-0000', ErrorKind::Date);
    $this->expect('290258-5000', ErrorKind::Date);
    $this->expect('290240-9000', null);
}
