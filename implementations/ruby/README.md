# danmark-personnummer-with-ruby

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in Ruby.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Ruby twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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
gem install publicprojects-danmark-personnummer
```

Or in a Gemfile:

```ruby
gem "publicprojects-danmark-personnummer"
```

The gem needs Ruby 3.0 or later and has no dependencies. Load it with `require "publicprojects/danmark_personnummer"`; everything lives in the module `PublicProjects::DanmarkPersonnummer`, so gems of this family can be loaded together.

## Quick start

```ruby
require "publicprojects/danmark_personnummer"

# A well-formed value passes.
PublicProjects::DanmarkPersonnummer.validate("010180-1234") # => nil
PublicProjects::DanmarkPersonnummer.valid?("010180-1234") # => true

# A malformed value fails with the rule it broke.
PublicProjects::DanmarkPersonnummer.validate("§10180-1234") # => :characters
```

## Tutorial

### 1. Validate what the user typed

```ruby
require "publicprojects/danmark_personnummer"

typed = "010180-1234"
PublicProjects::DanmarkPersonnummer.validate(typed) # => nil
PublicProjects::DanmarkPersonnummer.valid?(typed) # => true
```

### 2. Tell the user what is wrong

```ruby
require "publicprojects/danmark_personnummer"

messages = {
  characters: "This number contains characters that are not allowed.",
  length: "This number has the wrong number of characters.",
  checksum: "This number looks mistyped: its check digit does not match.",
  date: "The date of birth in this number is not a real date.",
  structure: "This number does not follow the issuing rules."
}

error = PublicProjects::DanmarkPersonnummer.validate("§10180-1234")
error # => :characters
messages.fetch(error) # => "This number contains characters that are not allowed."
```

### 3. Keep the validated value

```ruby
require "publicprojects/danmark_personnummer"

number = PublicProjects::DanmarkPersonnummer::Identifier.parse("010180-1234")
number.value # => "0101801234"
number.to_s # => "0101801234"
"stored #{number.value.length} characters" # => "stored 10 characters"
```

### 4. Normalize before storing

```ruby
require "publicprojects/danmark_personnummer"

PublicProjects::DanmarkPersonnummer.compact("010180-1234") # => "0101801234"
```

### 5. Check many values at once

```ruby
require "publicprojects/danmark_personnummer"

inputs = ["010180-1234", "§10180-1234", ""]
inputs.select { |value| PublicProjects::DanmarkPersonnummer.valid?(value) } # => ["010180-1234"]
inputs.count { |value| PublicProjects::DanmarkPersonnummer.validate(value) } # => 2
```

### 6. Catch an invalid value

```ruby
require "publicprojects/danmark_personnummer"

error =
  begin
    PublicProjects::DanmarkPersonnummer::Identifier.parse("§10180-1234")
  rescue PublicProjects::DanmarkPersonnummer::Error => e
    e
  end
error.kind # => :characters
error.message # => "characters that cannot appear in this identifier"
PublicProjects::DanmarkPersonnummer.describe(:characters) # => "characters that cannot appear in this identifier"

PublicProjects::DanmarkPersonnummer::Identifier.try_parse("§10180-1234") # => nil
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `010180-1234` | `nil` |
| `010105-4234` | `nil` |
| `010160-4234` | `nil` |
| `010105-5234` | `nil` |
| `010160-5234` | `nil` |
| `290200-5234` | `nil` |
| `290259-5234` | `:date` |
| `310280-1234` | `:date` |
| `011380-1234` | `:date` |
| `010180-123` | `:length` |
| `010180-123x` | `:characters` |
| `290200-4000` | `nil` |
| `290200-0000` | `:date` |
| `290258-5000` | `:date` |
| `290240-9000` | `nil` |
| `§10180-1234` | `:characters` |

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `:characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `:length` | too few or too many characters once separators are removed | `010180-123` |
| `:date` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `PublicProjects::DanmarkPersonnummer.validate(value) -> Symbol or nil` | Check a value; on failure, name the rule it broke. |
| `PublicProjects::DanmarkPersonnummer.valid?(value) -> true or false` | Check a value when only yes or no matters. |
| `PublicProjects::DanmarkPersonnummer.compact(value) -> String` | The normalized form that is validated and stored. |
| `PublicProjects::DanmarkPersonnummer.describe(kind) -> String` | A fixed description of an error kind. |
| `PublicProjects::DanmarkPersonnummer::Identifier` | A validated, frozen value: `.parse(value)` or `.new(value)` (raise `Error`), `.try_parse(value)` (returns `nil`), `#value`, `#to_s`; `==`, `eql?`, `hash` and `<=>` use the compact form. |
| `PublicProjects::DanmarkPersonnummer::Error` | Raised by `parse`; `#kind` names the rule (`:characters`, `:length`, `:checksum`, `:date`, `:structure`). Subclass of `ArgumentError`. |
| `PublicProjects::DanmarkPersonnummer::KINDS` | The five error kinds, in order. |

A value that is not a `String` is a programming error, not invalid data: every function raises `TypeError` for it. Input is read as UTF-8: a string in another encoding is converted, and invalid bytes never raise (they are reported as `:characters` like any other character outside the scheme). Full documentation is in the YARD comments (`yard doc`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the YARD documentation comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Warning-free under `ruby -w`; frozen string literals; ASCII-only character tests (explicit ranges such as `[0-9]`, never `[[:digit:]]`, which accepts other scripts), as the Rust crate's byte tests.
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
rake test               # unit tests, worked examples and the README examples
ruby -wc lib/**/*.rb     # syntax and warnings
gem build *.gemspec
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
