---
title: "Format: Personal Identification Number (CPR) (Denmark)"
identifier: danmark-personnummer
version: 0.1.1
status: accepted
---

# Format: Personal Identification Number (CPR) (Denmark)

## Written format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Rules in brief

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules are defined exactly, and in order, in [algorithm.md](algorithm.md).

## Normalization

`compact(value)` returns the form that is validated and stored.

The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.

Precisely: every space (U+0020), full stop `.`, hyphen-minus `-` and solidus `/` is removed, wherever it appears; every other character, including other whitespace, letters of any case and non-ASCII characters, is kept in order. See [`strip_separators`](algorithm.md#strip_separators).

`compact` is total (it returns for every string and never fails) and idempotent
(`compact(compact(x)) == compact(x)`). It decides nothing: whether the value is acceptable is
decided by `validate`, which reads `compact(value)`.

| Example | Input | `compact(input)` |
|---|---|---|
| [CV-1](test-vectors.md#cv-1) | `010180-1234` | `0101801234` |
| [CV-2](test-vectors.md#cv-2) | `010105-4234` | `0101054234` |
| [CV-3](test-vectors.md#cv-3) | `010160-4234` | `0101604234` |
| [CV-4](test-vectors.md#cv-4) | `010105-5234` | `0101055234` |
| [CV-5](test-vectors.md#cv-5) | `010160-5234` | `0101605234` |
| [CV-6](test-vectors.md#cv-6) | `290200-5234` | `2902005234` |
| [CV-7](test-vectors.md#cv-7) | `290259-5234` | `2902595234` |
| [CV-8](test-vectors.md#cv-8) | `310280-1234` | `3102801234` |
| [CV-9](test-vectors.md#cv-9) | `011380-1234` | `0113801234` |
| [CV-10](test-vectors.md#cv-10) | `010180-123` | `010180123` |
| [CV-11](test-vectors.md#cv-11) | `010180-123x` | `010180123x` |
| [CV-12](test-vectors.md#cv-12) | `290200-4000` | `2902004000` |
| [CV-13](test-vectors.md#cv-13) | `290200-0000` | `2902000000` |
| [CV-14](test-vectors.md#cv-14) | `290258-5000` | `2902585000` |
| [CV-15](test-vectors.md#cv-15) | `290240-9000` | `2902409000` |

## Example

`010180-1234` is valid; its compact form is `0101801234`.
