## Steps

The input `s` is the compact form of the value (see [Normalization](format.md#normalization)).

1. **Characters and length.** Every character of `s` must be an ASCII digit, else report
   `Characters`; `len(s)` must be 10, else report `Length`. This is `check_digits(s, [10])`.
2. **Century.** `yy = field(s[4..6])`, `d7 = field(s[6..7])` (the seventh digit). `d7` 0 to 3:
   1900. `d7` 4 or 9: 2000 if `yy <= 36`, else 1900. `d7` 5 to 8: 2000 if `yy <= 57`, else
   1800.
3. **Date.** `is_calendar_date(century + yy, field(s[2..4]), field(s[0..2]))` (DDMMYY) must
   hold, else report `Date`.
4. Accept. There is no checksum: numbers issued since 2007 need not satisfy the old
   Modulus-11 rule.

## Pseudocode

```text
function validate_compact(s):
    check_digits(s, [10])                                      # Characters, Length
    yy = field(s[4..6])
    d7 = field(s[6..7])
    if d7 <= 3: century = 1900
    else if d7 == 4 or d7 == 9: century = 2000 if yy <= 36 else 1900
    else: century = 2000 if yy <= 57 else 1800
    if not is_calendar_date(century + yy, field(s[2..4]), field(s[0..2])):
        report Date                                            # Date
    accept
```

## Notes

- Non-ASCII input fails step 1, so it is always `Characters`; so is the empty string.
- The last digit (odd men, even women) is not checked.
