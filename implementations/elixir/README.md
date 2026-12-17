# danmark-personnummer-with-elixir

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in Elixir.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Elixir twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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

Add the package to the dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:danmark_personnummer, "~> 0.1.0"}
  ]
end
```

The package needs Elixir 1.15 or later and has no dependencies. Its module is `PublicProjects.DanmarkPersonnummer`.

## Quick start

```elixir
iex> alias PublicProjects.DanmarkPersonnummer
iex> DanmarkPersonnummer.validate("010180-1234")
:ok
iex> DanmarkPersonnummer.valid?("010180-1234")
true
iex> DanmarkPersonnummer.validate("§10180-1234")
{:error, :characters}
```

## Tutorial

### 1. Validate what the user typed

```elixir
iex> alias PublicProjects.DanmarkPersonnummer
iex> typed = "010180-1234"
iex> DanmarkPersonnummer.validate(typed)
:ok
iex> DanmarkPersonnummer.valid?(typed)
true
```

### 2. Tell the user what is wrong

```elixir
iex> alias PublicProjects.DanmarkPersonnummer
iex> message = fn
...>   :ok -> nil
...>   {:error, :characters} -> "This number contains characters that are not allowed."
...>   {:error, :length} -> "This number has the wrong number of characters."
...>   {:error, :checksum} -> "This number looks mistyped: its check digit does not match."
...>   {:error, :date} -> "The date of birth in this number is not a real date."
...>   {:error, :structure} -> "This number does not follow the issuing rules."
...> end
iex> message.(DanmarkPersonnummer.validate("§10180-1234"))
"This number contains characters that are not allowed."
```

### 3. Keep the validated value

```elixir
iex> alias PublicProjects.DanmarkPersonnummer
iex> {:ok, id} = DanmarkPersonnummer.parse("010180-1234")
iex> to_string(id)
"0101801234"
iex> byte_size(to_string(id))
10
```

### 4. Normalize before storing

```elixir
iex> alias PublicProjects.DanmarkPersonnummer
iex> DanmarkPersonnummer.compact("010180-1234")
"0101801234"
```

### 5. Check many values at once

```elixir
iex> alias PublicProjects.DanmarkPersonnummer
iex> Enum.split_with(["010180-1234", "§10180-1234", ""], &DanmarkPersonnummer.valid?/1)
{["010180-1234"], ["§10180-1234", ""]}
```

### 6. Catch an invalid value

```elixir
iex> alias PublicProjects.DanmarkPersonnummer
iex> DanmarkPersonnummer.parse("§10180-1234")
{:error, :characters}
iex> DanmarkPersonnummer.parse!("§10180-1234")
** (PublicProjects.DanmarkPersonnummer.Error) characters that cannot appear in this identifier
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `010180-1234` | `:ok` |
| `010105-4234` | `:ok` |
| `010160-4234` | `:ok` |
| `010105-5234` | `:ok` |
| `010160-5234` | `:ok` |
| `290200-5234` | `:ok` |
| `290259-5234` | `{:error, :date}` |
| `310280-1234` | `{:error, :date}` |
| `011380-1234` | `{:error, :date}` |
| `010180-123` | `{:error, :length}` |
| `010180-123x` | `{:error, :characters}` |
| `290200-4000` | `:ok` |
| `290200-0000` | `{:error, :date}` |
| `290258-5000` | `{:error, :date}` |
| `290240-9000` | `:ok` |
| `§10180-1234` | `{:error, :characters}` |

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
| `validate(value)` | Check a value: `:ok`, or `{:error, kind}` naming the rule it broke. |
| `valid?(value)` | Check a value when only yes or no matters. |
| `compact(value)` | The normalized form that is validated and stored. |
| `parse(value)` | `{:ok, %PublicProjects.DanmarkPersonnummer{value: compact}}` or `{:error, kind}`. |
| `parse!(value)` | The validated `%PublicProjects.DanmarkPersonnummer{}`, or raises `PublicProjects.DanmarkPersonnummer.Error`. |
| `describe(kind)` | The fixed description of an error kind; it never contains any part of the input. |
| `%PublicProjects.DanmarkPersonnummer{}` | A validated value in its compact form; `to_string/1` gives the compact form; two spellings of one identifier give equal structs. |
| `PublicProjects.DanmarkPersonnummer.Error` | The exception raised by `parse!/1`; its `:kind` field is the rule broken. |
| kinds | `:characters`, `:length`, `:checksum`, `:date`, `:structure`. |

Every public function accepts any binary and never raises for one (except `parse!/1`, on purpose); a non-binary argument is a `FunctionClauseError`. Full documentation is in the module's `@doc` attributes (`h PublicProjects.DanmarkPersonnummer` in IEx).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the `@doc` documentation and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Compiles with `--warnings-as-errors` and is `mix format` clean; byte-level ASCII tests, as the Rust crate's.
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
mix test                          # unit tests, doctests, worked examples and the README examples
mix compile --warnings-as-errors
mix format --check-formatted
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
