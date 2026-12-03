# Spec: Personal Identification Number (CPR) (Denmark) — C++

- **Package**: `danmark-personnummer-with-cpp`
- **Source**: [`include/publicprojects/danmark_personnummer.hpp`](../include/publicprojects/danmark_personnummer.hpp)
- **Status**: implemented
- **Twin**: the Rust crate `danmark-personnummer`, whose spec has the same rules and worked examples
- **Rules source**: Lily Design System `danmark-personnummer` components and validator; [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))

This file is the contract for the package and the source of truth. Where the code, the
Doxygen comments, the README or the tests disagree with it, this file wins: fix the other file, or
change this spec on purpose and bring the others, and the Rust twin, into line in the same change.

## Identifier

| | |
|---|---|
| Country | Denmark (Danmark) |
| ISO 3166 code | `DK` |
| Identifier | Personal Identification Number (CPR) |
| Native name | Personnummer (CPR-nummer) |
| Check digit | none published |

Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next three are a serial number whose final digit encodes sex (odd for men, even for women), and the last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).

Where a person finds it: Danish health insurance card (sundhedskort), national ID, driving licence, passport, and most official correspondence.

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Normalization

### `std::string compact(std::string_view value)`

- The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
- Total over strings; never throws except std::bad_alloc.
- Idempotent: `compact(compact(x)) == compact(x)`.

| Input | `compact` |
|---|---|
| `010180-1234` | `0101801234` |
| `010105-4234` | `0101054234` |
| `010160-4234` | `0101604234` |
| `010105-5234` | `0101055234` |
| `010160-5234` | `0101605234` |
| `290200-5234` | `2902005234` |
| `290259-5234` | `2902595234` |
| `310280-1234` | `3102801234` |
| `011380-1234` | `0113801234` |
| `010180-123` | `010180123` |
| `010180-123x` | `010180123x` |
| `290200-4000` | `2902004000` |
| `290200-0000` | `2902000000` |
| `290258-5000` | `2902585000` |
| `290240-9000` | `2902409000` |

## Contract

### `std::optional<error_kind> validate(std::string_view value)`

- Validates the compact form; therefore validating `x` and validating `compact(x)` agree.
- Rules: Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.
- The rules are tried in this order and the first broken is returned:

1. `error_kind::characters`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
2. `error_kind::length`: too few or too many characters once separators are removed.
3. `error_kind::date`: the embedded date of birth is not a real calendar date.

- Nothing is repaired: no trimming to length, padding, re-casing or guessing.
- `std::nullopt` means well formed, not issued.
- For every string, the result is the same as the Rust crate's `validate`
  (`Ok(())` ↔ `std::nullopt`, `Err(Error::K)` ↔ `error_kind::k`).

- `validate` returns either `std::nullopt` or one `error_kind`.
- `is_valid(x)` is true exactly when `validate(x)` is `std::nullopt`.
- `identifier::parse(x)` throws `identifier_error` with `kind()` `e` exactly when `validate(x)` returns `e`; otherwise it returns an `identifier` holding `compact(x)`. `identifier::try_parse(x)` returns `std::nullopt` instead of throwing.
- `identifier::value()` is the compact form; two values compare equal when their compact forms are equal, and order as their compact forms do.
- `describe(k)` and `identifier_error::what()` give the fixed description of the kind, never any part of the input.

### Error kinds

| Kind | Description | Reachable in this package |
|---|---|---|
| `error_kind::characters` | `characters that cannot appear in this identifier` | yes |
| `error_kind::length` | `the wrong number of characters` | yes |
| `error_kind::checksum` | `the check digit or check letter does not match` | no |
| `error_kind::date` | `an embedded date that is not a real calendar date` | yes |
| `error_kind::structure` | `a structural rule of the scheme is broken` | no |

No error carries any part of the input.

## Worked examples

Each row is asserted by the package's tests, and by the Rust twin's.

| Input | Result |
|---|---|
| `010180-1234` | `std::nullopt` |
| `010105-4234` | `std::nullopt` |
| `010160-4234` | `std::nullopt` |
| `010105-5234` | `std::nullopt` |
| `010160-5234` | `std::nullopt` |
| `290200-5234` | `std::nullopt` |
| `290259-5234` | `error_kind::date` |
| `310280-1234` | `error_kind::date` |
| `011380-1234` | `error_kind::date` |
| `010180-123` | `error_kind::length` |
| `010180-123x` | `error_kind::characters` |
| `290200-4000` | `std::nullopt` |
| `290200-0000` | `error_kind::date` |
| `290258-5000` | `error_kind::date` |
| `290240-9000` | `std::nullopt` |
| `§10180-1234` | `error_kind::characters` |

## Invariants

- Pure: no I/O, no global state, no locale; the same input always gives the same result.
- Total: no string makes validation fail with anything other than an error kind, including empty
  strings, multi-byte characters at any position and strings of any length.
- No runtime dependencies, no code shared with other packages.
- Errors never echo the input.

## Out of scope

- Whether the identifier was issued, is current, or belongs to a particular person.
- Formatting an identifier for display with separators.
- Other identifiers issued by the same authority with a different shape.

## Change workflow

A change to a rule, a signature or an error condition updates, together and in the same change:

1. this file, and the Rust twin's spec;
2. the code in `include/publicprojects/danmark_personnummer.hpp`, and the Rust twin's;
3. the Doxygen comments and the README;
4. the tests, including the worked examples table above.

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` component documentation.
