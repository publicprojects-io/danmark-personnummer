# danmark-personnummer-with-c

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in C.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The C twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

## Introduction

Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next three are a serial number whose final digit encodes sex (odd for men, even for women), and the last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).

**Where to find it:** Danish health insurance card (sundhedskort), national ID, driving licence, passport, and most official correspondence.

| | |
|---|---|
| Country | Denmark (Danmark), ISO 3166 code `DK` |
| Identifier | Personal Identification Number (CPR) |
| Native name | Personnummer (CPR-nummer) |
| Check digit | none published; format rules only |

People mistype identifiers. A check digit, where the scheme has one, catches most single-digit
mistakes and swapped neighbours; format and date rules catch much of the rest. Validating at
the point of entry turns a silent data-quality problem into an immediate, specific message.

Validation is not verification. A valid value is well formed; only the issuing authority can say
whether it was issued, and to whom.

## Installation

Copy `include/danmark_personnummer.h` and `src/danmark_personnummer.c` into your project, or build the static library:

```sh
make            # build/libdanmark_personnummer.a
make test       # unit tests, worked examples, README examples, and a sanitizer run
```

or with CMake:

```sh
cmake -S . -B build/cmake && cmake --build build/cmake && ctest --test-dir build/cmake
```

The library needs a C11 compiler and nothing else: no allocation in the common case, no global state, no locale. Include it as `#include "danmark_personnummer.h"`.

## Quick start

```c
#include "danmark_personnummer.h"

/* A well-formed value passes. */
danmark_personnummer_validate("010180-1234"); /* DANMARK_PERSONNUMMER_OK */
danmark_personnummer_is_valid("010180-1234"); /* true */

/* A malformed value fails with the rule it broke. */
danmark_personnummer_validate("§10180-1234"); /* DANMARK_PERSONNUMMER_CHARACTERS */
```

## Tutorial

### 1. Validate what the user typed

```c
#include <assert.h>
#include "danmark_personnummer.h"

void example_validate(void) {
    const char *typed = "010180-1234";
    if (danmark_personnummer_validate(typed) == DANMARK_PERSONNUMMER_OK) {
        /* Accept the value. */
    }
    assert(danmark_personnummer_is_valid(typed));
}
```

### 2. Tell the user what is wrong

```c
#include <assert.h>
#include <string.h>
#include "danmark_personnummer.h"

static const char *message(danmark_personnummer_result result) {
    switch (result) {
    case DANMARK_PERSONNUMMER_OK:
        return "";
    case DANMARK_PERSONNUMMER_CHARACTERS:
        return "This number contains characters that are not allowed.";
    case DANMARK_PERSONNUMMER_LENGTH:
        return "This number has the wrong number of characters.";
    case DANMARK_PERSONNUMMER_CHECKSUM:
        return "This number looks mistyped: its check digit does not match.";
    case DANMARK_PERSONNUMMER_DATE:
        return "The date of birth in this number is not a real date.";
    case DANMARK_PERSONNUMMER_STRUCTURE:
        return "This number does not follow the issuing rules.";
    }
    return "This number is not valid.";
}

void example_message(void) {
    assert(strcmp(message(danmark_personnummer_validate("§10180-1234")), "This number contains characters that are not allowed.") == 0);
}
```

### 3. Keep the validated value

```c
#include <assert.h>
#include <string.h>
#include "danmark_personnummer.h"

void example_parse(void) {
    danmark_personnummer_value id;
    if (danmark_personnummer_parse("010180-1234", &id) == DANMARK_PERSONNUMMER_OK) {
        /* id.compact holds the compact form, ready to store. */
        assert(strcmp(id.compact, "0101801234") == 0);
    }
}
```

### 4. Normalize before storing

```c
#include <assert.h>
#include <string.h>
#include "danmark_personnummer.h"

void example_compact(void) {
    char out[64];
    /* Returns the length the compact form needs, like snprintf. */
    size_t needed = danmark_personnummer_compact("010180-1234", out, sizeof out);
    assert(needed < sizeof out);
    assert(strcmp(out, "0101801234") == 0);
}
```

### 5. Check many values at once

```c
#include <assert.h>
#include "danmark_personnummer.h"

void example_many(void) {
    const char *inputs[] = {"010180-1234", "§10180-1234", ""};
    size_t accepted = 0;
    size_t problems = 0;
    for (size_t i = 0; i < sizeof inputs / sizeof inputs[0]; i++) {
        if (danmark_personnummer_is_valid(inputs[i])) {
            accepted++;
        } else {
            problems++;
        }
    }
    assert(accepted == 1 && problems == 2);
}
```

### 6. Describe an invalid value

```c
#include <assert.h>
#include <string.h>
#include "danmark_personnummer.h"

void example_describe(void) {
    danmark_personnummer_result result = danmark_personnummer_validate("§10180-1234");
    assert(result == DANMARK_PERSONNUMMER_CHARACTERS);
    /* The description names the rule; it never contains any part of the input. */
    assert(strcmp(danmark_personnummer_describe(result), "characters that cannot appear in this identifier") == 0);
}
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `010180-1234` | `DANMARK_PERSONNUMMER_OK` |
| `010105-4234` | `DANMARK_PERSONNUMMER_OK` |
| `010160-4234` | `DANMARK_PERSONNUMMER_OK` |
| `010105-5234` | `DANMARK_PERSONNUMMER_OK` |
| `010160-5234` | `DANMARK_PERSONNUMMER_OK` |
| `290200-5234` | `DANMARK_PERSONNUMMER_OK` |
| `290259-5234` | `DANMARK_PERSONNUMMER_DATE` |
| `310280-1234` | `DANMARK_PERSONNUMMER_DATE` |
| `011380-1234` | `DANMARK_PERSONNUMMER_DATE` |
| `010180-123` | `DANMARK_PERSONNUMMER_LENGTH` |
| `010180-123x` | `DANMARK_PERSONNUMMER_CHARACTERS` |
| `290200-4000` | `DANMARK_PERSONNUMMER_OK` |
| `290200-0000` | `DANMARK_PERSONNUMMER_DATE` |
| `290258-5000` | `DANMARK_PERSONNUMMER_DATE` |
| `290240-9000` | `DANMARK_PERSONNUMMER_OK` |
| `§10180-1234` | `DANMARK_PERSONNUMMER_CHARACTERS` |

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `DANMARK_PERSONNUMMER_CHARACTERS` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `DANMARK_PERSONNUMMER_LENGTH` | too few or too many characters once separators are removed | `010180-123` |
| `DANMARK_PERSONNUMMER_DATE` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `danmark_personnummer_result danmark_personnummer_validate(const char *value)` | Check a value: `DANMARK_PERSONNUMMER_OK`, or the kind of the first rule it broke. |
| `bool danmark_personnummer_is_valid(const char *value)` | Check a value when only yes or no matters. |
| `size_t danmark_personnummer_compact(const char *value, char *out, size_t out_size)` | Write the normalized form that is validated and stored; returns the length it needs, like `snprintf`. |
| `danmark_personnummer_validate_n`, `danmark_personnummer_is_valid_n`, `danmark_personnummer_compact_n` | The same, for a string given by pointer and length (which may hold NUL bytes). |
| `danmark_personnummer_result danmark_personnummer_parse(const char *value, danmark_personnummer_value *out)` | Validate and keep the compact form in a `danmark_personnummer_value`. |
| `const char *danmark_personnummer_describe(danmark_personnummer_result result)` | A short description of the rule, which never contains any part of the input. |
| `danmark_personnummer_result` | `DANMARK_PERSONNUMMER_OK` (0), `DANMARK_PERSONNUMMER_CHARACTERS`, `DANMARK_PERSONNUMMER_LENGTH`, `DANMARK_PERSONNUMMER_CHECKSUM`, `DANMARK_PERSONNUMMER_DATE`, `DANMARK_PERSONNUMMER_STRUCTURE`. |

Every function is total over NUL-terminated strings, of any length and any bytes, and never reads or writes out of bounds. A `NULL` value is rejected as `DANMARK_PERSONNUMMER_CHARACTERS` (and compacts to the empty string). Every public symbol starts with `danmark_personnummer_` or `DANMARK_PERSONNUMMER_`, so this library links together with the other libraries of its family. Full documentation is in the Doxygen comments of `include/danmark_personnummer.h`.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Doxygen comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Built with `-std=c11 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion`, and tested under AddressSanitizer and UndefinedBehaviorSanitizer; byte-level ASCII tests, as the Rust crate's.
- **No allocation in the common case.** The compact form is built in a 256-byte stack buffer; only a compact form longer than that (far beyond any identifier) is built on the heap, so even a very long string gets exactly the Rust crate's answer.
- **Same as Rust.** Results match the Rust crate `danmark-personnummer` for every input.

## Privacy and security

A national identifier is personal data, and in many countries a sensitive one. Validate it where
it is entered; store it only where it is needed; keep it out of logs, URLs, analytics and error
messages. This package never logs, stores or transmits anything, and its errors carry no part
of the input.

## Limitations

- A valid value is well formed, not necessarily issued, current or belonging to the person who
  presents it. Only the issuing authority can confirm that.
- Only published rules are applied. This scheme publishes no check-digit algorithm, so format rules are all that can be checked.
- Rules follow the scheme as documented in the references below; issuing practice can change.

## Development

```sh
make test    # unit tests, worked examples, README examples, sanitizer run
make clean
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
