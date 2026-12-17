# danmark-personnummer-with-cpp

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in C++.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The C++ twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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

The library is a single header, `include/publicprojects/danmark_personnummer.hpp`: copy it into your
project, or let CMake fetch it and link the target `publicprojects::danmark_personnummer`:

```cmake
include(FetchContent)
FetchContent_Declare(danmark_personnummer
  GIT_REPOSITORY https://github.com/publicprojects-io/danmark-personnummer.git
  GIT_TAG implementations/cpp/v0.1.1
  SOURCE_SUBDIR implementations/cpp)
FetchContent_MakeAvailable(danmark_personnummer)
target_link_libraries(your_target PRIVATE publicprojects::danmark_personnummer)
```

After `cmake --install`, `find_package(danmark_personnummer CONFIG REQUIRED)` provides the same target.

The library needs C++17 or later and only the standard library. Include it as `#include <publicprojects/danmark_personnummer.hpp>`; everything is in the namespace `publicprojects::danmark_personnummer`, so it can be used alongside the other identifier libraries of this family.

## Quick start

```cpp
#include <publicprojects/danmark_personnummer.hpp>

namespace id = publicprojects::danmark_personnummer;

// A well-formed value passes.
id::validate("010180-1234"); // std::nullopt
id::is_valid("010180-1234"); // true

// A malformed value fails with the rule it broke.
id::validate("§10180-1234"); // id::error_kind::characters
```

## Tutorial

### 1. Validate what the user typed

```cpp
#include <publicprojects/danmark_personnummer.hpp>

#include <cassert>
#include <string>
#include <string_view>
#include <vector>

namespace id = publicprojects::danmark_personnummer;

int main() {
    const std::string typed = "010180-1234";
    if (const auto error = id::validate(typed); !error) {
        // No rule is broken: accept the value.
    }
    assert(id::is_valid(typed));
}
```

### 2. Tell the user what is wrong

```cpp
#include <publicprojects/danmark_personnummer.hpp>

#include <cassert>
#include <string>
#include <string_view>
#include <vector>

namespace id = publicprojects::danmark_personnummer;

int main() {
    const auto message = [](id::error_kind error) -> std::string_view {
        switch (error) {
        case id::error_kind::characters:
            return "This number contains characters that are not allowed.";
        case id::error_kind::length:
            return "This number has the wrong number of characters.";
        case id::error_kind::checksum:
            return "This number looks mistyped: its check digit does not match.";
        case id::error_kind::date:
            return "The date of birth in this number is not a real date.";
        case id::error_kind::structure:
            return "This number does not follow the issuing rules.";
        }
        return "This number is not valid.";
    };

    const auto error = id::validate("§10180-1234");
    assert(error && message(*error) == "This number contains characters that are not allowed.");
}
```

### 3. Keep the validated value

```cpp
#include <publicprojects/danmark_personnummer.hpp>

#include <cassert>
#include <string>
#include <string_view>
#include <vector>

namespace id = publicprojects::danmark_personnummer;

int main() {
    const id::identifier parsed = id::identifier::parse("010180-1234");
    assert(parsed.value() == "0101801234");
    assert(parsed.value().size() == 10);
}
```

### 4. Normalize before storing

```cpp
#include <publicprojects/danmark_personnummer.hpp>

#include <cassert>
#include <string>
#include <string_view>
#include <vector>

namespace id = publicprojects::danmark_personnummer;

int main() {
    assert(id::compact("010180-1234") == "0101801234");
}
```

### 5. Check many values at once

```cpp
#include <publicprojects/danmark_personnummer.hpp>

#include <cassert>
#include <string>
#include <string_view>
#include <vector>

namespace id = publicprojects::danmark_personnummer;

int main() {
    const std::vector<std::string> inputs = {"010180-1234", "§10180-1234", ""};
    std::vector<std::string> accepted;
    int problems = 0;
    for (const std::string& value : inputs) {
        if (id::is_valid(value)) {
            accepted.push_back(value);
        } else {
            ++problems;
        }
    }
    assert(accepted.size() == 1 && accepted[0] == "010180-1234");
    assert(problems == 2);
}
```

### 6. Catch an invalid value

```cpp
#include <publicprojects/danmark_personnummer.hpp>

#include <cassert>
#include <string>
#include <string_view>
#include <vector>

namespace id = publicprojects::danmark_personnummer;

int main() {
    try {
        static_cast<void>(id::identifier::parse("§10180-1234"));
        assert(false && "parse accepted an invalid value");
    } catch (const id::identifier_error& e) {
        assert(e.kind() == id::error_kind::characters);
        assert(std::string_view(e.what()) == "characters that cannot appear in this identifier");
    }
    assert(!id::identifier::try_parse("§10180-1234"));
}
```

## Examples

Every row below is a test in this package.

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

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `error_kind::characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `error_kind::length` | too few or too many characters once separators are removed | `010180-123` |
| `error_kind::date` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `validate(std::string_view) -> std::optional<error_kind>` | Check a value; on failure, name the rule it broke. |
| `is_valid(std::string_view) -> bool` | Check a value when only yes or no matters. |
| `compact(std::string_view) -> std::string` | The normalized form that is validated and stored. |
| `identifier` | A validated value: `parse` (throws), `try_parse` (returns `std::optional`), `value`, `==`, `!=`, `<`, `<=`, `>`, `>=`, `std::hash`. |
| `error_kind` | `characters`, `length`, `checksum`, `date`, `structure`; `describe(error_kind)` gives a fixed description. |
| `identifier_error` | Thrown by `identifier::parse`; derives from `std::invalid_argument`; `kind()` names the rule broken. |

Every function is total over strings: only `identifier::parse` throws, and only `identifier_error` (or `std::bad_alloc`). The input is read as bytes, as Rust reads a `&str`; UTF-8 is expected but never required. Full documentation is in the header's Doxygen comments.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Doxygen comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Header-only.** One header, no dependencies beyond the C++17 standard library, no macros, no global state; private helpers live in the namespace `detail`.
- **Strict.** Built and tested with `-Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow`, and again under AddressSanitizer and UndefinedBehaviorSanitizer; byte-level ASCII tests that never consult the locale, as the Rust crate's.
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
make test   # strict warnings, then AddressSanitizer and UBSan; unit tests, worked examples and the README examples
cmake -S . -B build/cmake && cmake --build build/cmake && ctest --test-dir build/cmake
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
