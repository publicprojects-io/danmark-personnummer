---
title: "Test vectors: Personal Identification Number (CPR) (Denmark)"
identifier: danmark-personnummer
version: 0.1.1
status: accepted
---

# Test vectors: Personal Identification Number (CPR) (Denmark)

Every row is a test that an implementation MUST pass ([REQ-30](requirements.md#req-30),
[REQ-31](requirements.md#req-31)). The same vectors are in
[test-vectors.json](../test-vectors.json). Each comes from the reference implementation's
documentation and tests and is checked against it. Inputs are shown in backticks;
"(empty string)" is the empty string, and `\|` stands for a vertical bar.

## Worked examples

`Expected` is `Ok` (valid) or the error kind `validate(input)` reports. `Compact form` is
`compact(input)`.

| ID | Input | Expected | Compact form |
|---|---|---|---|
| <a id="tv-1"></a>TV-1 | `010180-1234` | `Ok` | `0101801234` |
| <a id="tv-2"></a>TV-2 | `010105-4234` | `Ok` | `0101054234` |
| <a id="tv-3"></a>TV-3 | `010160-4234` | `Ok` | `0101604234` |
| <a id="tv-4"></a>TV-4 | `010105-5234` | `Ok` | `0101055234` |
| <a id="tv-5"></a>TV-5 | `010160-5234` | `Ok` | `0101605234` |
| <a id="tv-6"></a>TV-6 | `290200-5234` | `Ok` | `2902005234` |
| <a id="tv-7"></a>TV-7 | `290259-5234` | `Date` | `2902595234` |
| <a id="tv-8"></a>TV-8 | `310280-1234` | `Date` | `3102801234` |
| <a id="tv-9"></a>TV-9 | `011380-1234` | `Date` | `0113801234` |
| <a id="tv-10"></a>TV-10 | `010180-123` | `Length` | `010180123` |
| <a id="tv-11"></a>TV-11 | `010180-123x` | `Characters` | `010180123x` |
| <a id="tv-12"></a>TV-12 | `290200-4000` | `Ok` | `2902004000` |
| <a id="tv-13"></a>TV-13 | `290200-0000` | `Date` | `2902000000` |
| <a id="tv-14"></a>TV-14 | `290258-5000` | `Date` | `2902585000` |
| <a id="tv-15"></a>TV-15 | `290240-9000` | `Ok` | `2902409000` |
| <a id="tv-16"></a>TV-16 | `§10180-1234` | `Characters` | `§101801234` |

## Compact examples

| ID | Input | `compact(input)` |
|---|---|---|
| <a id="cv-1"></a>CV-1 | `010180-1234` | `0101801234` |
| <a id="cv-2"></a>CV-2 | `010105-4234` | `0101054234` |
| <a id="cv-3"></a>CV-3 | `010160-4234` | `0101604234` |
| <a id="cv-4"></a>CV-4 | `010105-5234` | `0101055234` |
| <a id="cv-5"></a>CV-5 | `010160-5234` | `0101605234` |
| <a id="cv-6"></a>CV-6 | `290200-5234` | `2902005234` |
| <a id="cv-7"></a>CV-7 | `290259-5234` | `2902595234` |
| <a id="cv-8"></a>CV-8 | `310280-1234` | `3102801234` |
| <a id="cv-9"></a>CV-9 | `011380-1234` | `0113801234` |
| <a id="cv-10"></a>CV-10 | `010180-123` | `010180123` |
| <a id="cv-11"></a>CV-11 | `010180-123x` | `010180123x` |
| <a id="cv-12"></a>CV-12 | `290200-4000` | `2902004000` |
| <a id="cv-13"></a>CV-13 | `290200-0000` | `2902000000` |
| <a id="cv-14"></a>CV-14 | `290258-5000` | `2902585000` |
| <a id="cv-15"></a>CV-15 | `290240-9000` | `2902409000` |
