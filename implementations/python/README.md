# danmark-personnummer-with-python

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in Python.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Python twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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

```sh
pip install publicprojects-danmark-personnummer
```

The package needs Python 3.10 or later and has no dependencies. Import it as `publicprojects_danmark_personnummer`; it ships type information (`py.typed`), so mypy and other type checkers see its full API.

## Quick start

```python
from publicprojects_danmark_personnummer import ErrorKind, is_valid, validate

# A well-formed value passes.
validate("010180-1234")  # None
is_valid("010180-1234")  # True

# A malformed value fails with the rule it broke.
validate("§10180-1234") is ErrorKind.CHARACTERS  # True
```

## Tutorial

### 1. Validate what the user typed

```python
from publicprojects_danmark_personnummer import is_valid, validate

typed = "010180-1234"
if validate(typed) is None:
    # Accept the value.
    pass
assert is_valid(typed)
```

### 2. Tell the user what is wrong

```python
from publicprojects_danmark_personnummer import ErrorKind, validate

messages = {
    ErrorKind.CHARACTERS: "This number contains characters that are not allowed.",
    ErrorKind.LENGTH: "This number has the wrong number of characters.",
    ErrorKind.CHECKSUM: "This number looks mistyped: its check digit does not match.",
    ErrorKind.DATE: "The date of birth in this number is not a real date.",
    ErrorKind.STRUCTURE: "This number does not follow the issuing rules.",
}

error = validate("§10180-1234")
assert error is not None
assert messages[error] == "This number contains characters that are not allowed."
```

### 3. Keep the validated value

```python
from publicprojects_danmark_personnummer import DanmarkPersonnummer

number = DanmarkPersonnummer.parse("010180-1234")
assert number.value == "0101801234"
assert str(number) == "0101801234"
assert f"stored {len(number.value)} characters" == "stored 10 characters"
```

### 4. Normalize before storing

```python
from publicprojects_danmark_personnummer import compact

assert compact("010180-1234") == "0101801234"
```

### 5. Check many values at once

```python
from publicprojects_danmark_personnummer import is_valid, validate

inputs = ["010180-1234", "§10180-1234", ""]
accepted = [value for value in inputs if is_valid(value)]
assert accepted == ["010180-1234"]

problems = sum(1 for value in inputs if validate(value) is not None)
assert problems == 2
```

### 6. Catch an invalid value

```python
from publicprojects_danmark_personnummer import DanmarkPersonnummer, ErrorKind, IdentifierError

try:
    DanmarkPersonnummer.parse("§10180-1234")
except IdentifierError as error:
    assert error.kind is ErrorKind.CHARACTERS
    assert str(error) == ErrorKind.CHARACTERS.description
else:
    raise AssertionError("expected IdentifierError")

assert DanmarkPersonnummer.try_parse("§10180-1234") is None
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `010180-1234` | `None` |
| `010105-4234` | `None` |
| `010160-4234` | `None` |
| `010105-5234` | `None` |
| `010160-5234` | `None` |
| `290200-5234` | `None` |
| `290259-5234` | `ErrorKind.DATE` |
| `310280-1234` | `ErrorKind.DATE` |
| `011380-1234` | `ErrorKind.DATE` |
| `010180-123` | `ErrorKind.LENGTH` |
| `010180-123x` | `ErrorKind.CHARACTERS` |
| `290200-4000` | `None` |
| `290200-0000` | `ErrorKind.DATE` |
| `290258-5000` | `ErrorKind.DATE` |
| `290240-9000` | `None` |
| `§10180-1234` | `ErrorKind.CHARACTERS` |

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `ErrorKind.CHARACTERS` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `ErrorKind.LENGTH` | too few or too many characters once separators are removed | `010180-123` |
| `ErrorKind.DATE` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `validate(value: str) -> ErrorKind | None` | Check a value; on failure, name the rule it broke. |
| `is_valid(value: str) -> bool` | Check a value when only yes or no matters. |
| `compact(value: str) -> str` | The normalized form that is validated and stored. |
| `DanmarkPersonnummer` | A validated, immutable value: `DanmarkPersonnummer(value)` or `DanmarkPersonnummer.parse(value)` (raise `IdentifierError`), `DanmarkPersonnummer.try_parse(value)` (returns `None`), `.value`, `str()`; equality, hashing and ordering use the compact form. |
| `ErrorKind` | Enum `CHARACTERS`, `LENGTH`, `CHECKSUM`, `DATE`, `STRUCTURE`; `.description` gives a fixed description. |
| `IdentifierError` | Raised by `parse`; `.kind` names the rule. Subclass of `ValueError`. |

A value that is not a `str` is a programming error, not invalid data: every function raises `TypeError` for it. Full documentation is in the docstrings (`help(publicprojects_danmark_personnummer)`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the docstrings and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Fully typed (`mypy --strict`), `ruff` clean; ASCII-only character tests (never `str.isdigit`, which accepts other scripts), as the Rust crate's byte tests.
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
pytest                  # unit tests, worked examples and the README examples
mypy                    # strict type check of src and tests
ruff check && ruff format --check
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
