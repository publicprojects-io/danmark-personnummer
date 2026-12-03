# danmark-personnummer

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in Rust.

- No dependencies, no `unsafe`, no panics, no allocation beyond the compact string.
- One function to check a value, one newtype to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).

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

```toml
[dependencies]
danmark-personnummer = "0.1.0"
```

The minimum supported Rust version is 1.100.

## Quick start

```rust
use danmark_personnummer::{is_valid, validate, Error};

// A well-formed value passes.
assert_eq!(validate("010180-1234"), Ok(()));
assert!(is_valid("010180-1234"));

// A malformed value fails with the rule it broke.
assert_eq!(validate("§10180-1234"), Err(Error::Characters));
```

## Tutorial

### 1. Validate what the user typed

`validate` accepts the value as typed and checks its `compact` form: the identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.

```rust
use danmark_personnummer::validate;

let typed = "010180-1234";
if validate(typed).is_ok() {
    // Accept the value.
}
```

### 2. Tell the user what is wrong

Each `Error` variant names one rule, so a form can show a specific message. Match on it to
write messages in your own words and language.

```rust
use danmark_personnummer::{validate, Error};

fn message(error: Error) -> &'static str {
    match error {
        Error::Characters => "This number contains characters that are not allowed.",
        Error::Length => "This number has the wrong number of characters.",
        Error::Checksum => "This number looks mistyped: its check digit does not match.",
        Error::Date => "The date of birth in this number is not a real date.",
        Error::Structure => "This number does not follow the issuing rules.",
    }
}

let error = validate("§10180-1234").unwrap_err();
assert_eq!(message(error), "This number contains characters that are not allowed.");
```

`Error` also implements `Display` and `std::error::Error`, so it works with `?` and with error
reporting crates. It never contains any part of the input, so it is safe to log.

### 3. Keep the validated value

`DanmarkPersonnummer` holds a value that has passed `validate`, in compact form. Pass it around instead
of a `String`, and the type system remembers that the value was checked.

```rust
use danmark_personnummer::DanmarkPersonnummer;

fn record(id: &DanmarkPersonnummer) -> String {
    format!("stored {} characters", id.as_str().len())
}

let id: DanmarkPersonnummer = "010180-1234".parse().unwrap();
assert_eq!(id.as_str(), "0101801234");
println!("{}", record(&id));
```

`DanmarkPersonnummer` implements `FromStr`, `TryFrom<&str>`, `Display`, `AsRef<str>`, `Clone`, `Eq`,
`Ord` and `Hash`. Equality uses the compact form, so different spellings of one identifier
compare equal.

### 4. Normalize before storing

`compact` gives the form to store and compare: the identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.

```rust
use danmark_personnummer::compact;

assert_eq!(compact("010180-1234"), "0101801234");
```

### 5. Check many values at once

```rust
use danmark_personnummer::{is_valid, validate};

let inputs = ["010180-1234", "§10180-1234", ""];
let accepted: Vec<&str> = inputs.into_iter().filter(|value| is_valid(value)).collect();
assert_eq!(accepted, ["010180-1234"]);

let problems: Vec<String> = inputs
    .into_iter()
    .filter_map(|value| validate(value).err())
    .map(|error| error.to_string())
    .collect();
assert_eq!(problems.len(), 2);
```

## Examples

Every row below is a test in this crate.

| Input | Result |
|---|---|
| `010180-1234` | `Ok(())` |
| `010105-4234` | `Ok(())` |
| `010160-4234` | `Ok(())` |
| `010105-5234` | `Ok(())` |
| `010160-5234` | `Ok(())` |
| `290200-5234` | `Ok(())` |
| `290259-5234` | `Err(Error::Date)` |
| `310280-1234` | `Err(Error::Date)` |
| `011380-1234` | `Err(Error::Date)` |
| `010180-123` | `Err(Error::Length)` |
| `010180-123x` | `Err(Error::Characters)` |
| `290200-4000` | `Ok(())` |
| `290200-0000` | `Err(Error::Date)` |
| `290258-5000` | `Err(Error::Date)` |
| `290240-9000` | `Ok(())` |
| `§10180-1234` | `Err(Error::Characters)` |

```rust
use danmark_personnummer::{validate, Error};

assert_eq!(validate("010180-1234"), Ok(()));
assert_eq!(validate("010105-4234"), Ok(()));
assert_eq!(validate("010160-4234"), Ok(()));
assert_eq!(validate("010105-5234"), Ok(()));
assert_eq!(validate("010160-5234"), Ok(()));
assert_eq!(validate("290200-5234"), Ok(()));
assert_eq!(validate("290259-5234"), Err(Error::Date));
assert_eq!(validate("310280-1234"), Err(Error::Date));
assert_eq!(validate("011380-1234"), Err(Error::Date));
assert_eq!(validate("010180-123"), Err(Error::Length));
assert_eq!(validate("010180-123x"), Err(Error::Characters));
assert_eq!(validate("290200-4000"), Ok(()));
assert_eq!(validate("290200-0000"), Err(Error::Date));
assert_eq!(validate("290258-5000"), Err(Error::Date));
assert_eq!(validate("290240-9000"), Ok(()));
assert_eq!(validate("§10180-1234"), Err(Error::Characters));
```

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Variant | Meaning for this identifier | Example input |
|---|---|---|
| `Error::Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `Error::Length` | too few or too many characters once separators are removed | `010180-123` |
| `Error::Date` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `validate(&str) -> Result<(), Error>` | Check a value; on failure, name the rule it broke. |
| `is_valid(&str) -> bool` | Check a value when only yes or no matters. |
| `compact(&str) -> String` | The normalized form that is validated and stored. |
| `DanmarkPersonnummer` | A validated value: `parse`, `as_str`, `into_string`, `FromStr`, `TryFrom<&str>`, `Display`, `AsRef<str>`. |
| `Error` | `Characters`, `Length`, `Checksum`, `Date`, `Structure`; `Display` and `std::error::Error`. |

Full documentation is in the rustdoc: `cargo doc --open`.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the rustdoc and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** `validate` returns for every `&str`, including empty strings and any Unicode; it
  never panics. A test feeds it multi-byte characters at every position.
- **Standalone.** The crate has no dependencies and shares no code with the other identifier
  crates in its family: it carries its own copy of every helper it uses.
- **Strict lints.** `unsafe` is forbidden; missing documentation and every Clippy pedantic lint
  are errors.

## Privacy and security

A national identifier is personal data, and in many countries a sensitive one. Validate it where
it is entered; store it only where it is needed; keep it out of logs, URLs, analytics and error
messages. This crate never logs, stores or transmits anything, and its errors carry no part of
the input.

## Limitations

- A valid value is well formed, not necessarily issued, current or belonging to the person who
  presents it. Only the issuing authority can confirm that.
- Only published rules are applied. This scheme publishes no check-digit algorithm, so format rules are all that can be checked.
- Rules follow the scheme as documented in the references below; issuing practice can change.

## Development

```sh
cargo test                        # unit tests, doctests and the README examples
cargo clippy --all-targets        # pedantic lints are denied
cargo doc --no-deps --open
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this crate follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
