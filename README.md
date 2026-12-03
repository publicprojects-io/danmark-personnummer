# Personal Identification Number (CPR) (Denmark)

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) across
15 programming languages, backed by a single language-neutral specification.

## At a glance

| | |
|---|---|
| Country | Denmark (Danmark), ISO 3166 code `DK` |
| Identifier | Personal Identification Number (CPR) |
| Native name | Personnummer (CPR-nummer) |
| Example | `010180-1234` (compact form `0101801234`) |
| Check digit | none published; format rules only |
| Error kinds reported | `Characters`, `Length`, `Date` |

Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next three are a serial number whose final digit encodes sex (odd for men, even for women), and the last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).

**Where to find it:** Danish health insurance card (sundhedskort), national ID, driving licence, passport, and most official correspondence.

## Format and validation rules

**Format:** 10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

**Rules:** Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

Validation is not verification: a valid value is well formed, not proof that the identifier was
issued or belongs to a particular person.

## Specification

- [Language-neutral specification](../specifications/danmark-personnummer-with-specifications/spec/index.md)
- [Algorithm (pseudocode)](../specifications/danmark-personnummer-with-specifications/spec/algorithm.md)
- [Test vectors (JSON)](../specifications/danmark-personnummer-with-specifications/test-vectors.json)
- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))

## Implementations

Every package is standalone, has zero runtime dependencies, and agrees with the Rust reference
crate on every input:

| Language | Package | Documentation | Package spec |
|---|---|---|---|
| C | [`danmark-personnummer-c`](danmark-personnummer-c/) | [README](danmark-personnummer-c/README.md) | [spec](danmark-personnummer-c/spec/index.md) |
| C++ | [`danmark-personnummer-cpp`](danmark-personnummer-cpp/) | [README](danmark-personnummer-cpp/README.md) | [spec](danmark-personnummer-cpp/spec/index.md) |
| C# | [`danmark-personnummer-csharp`](danmark-personnummer-csharp/) | [README](danmark-personnummer-csharp/README.md) | [spec](danmark-personnummer-csharp/spec/index.md) |
| Elixir | [`danmark-personnummer-elixir`](danmark-personnummer-elixir/) | [README](danmark-personnummer-elixir/README.md) | [spec](danmark-personnummer-elixir/spec/index.md) |
| Go | [`danmark-personnummer-go`](danmark-personnummer-go/) | [README](danmark-personnummer-go/README.md) | [spec](danmark-personnummer-go/spec/index.md) |
| Java | [`danmark-personnummer-java`](danmark-personnummer-java/) | [README](danmark-personnummer-java/README.md) | [spec](danmark-personnummer-java/spec/index.md) |
| JavaScript | [`danmark-personnummer-javascript`](danmark-personnummer-javascript/) | [README](danmark-personnummer-javascript/README.md) | [spec](danmark-personnummer-javascript/spec/index.md) |
| Kotlin | [`danmark-personnummer-kotlin`](danmark-personnummer-kotlin/) | [README](danmark-personnummer-kotlin/README.md) | [spec](danmark-personnummer-kotlin/spec/index.md) |
| PHP | [`danmark-personnummer-php`](danmark-personnummer-php/) | [README](danmark-personnummer-php/README.md) | [spec](danmark-personnummer-php/spec/index.md) |
| Python | [`danmark-personnummer-python`](danmark-personnummer-python/) | [README](danmark-personnummer-python/README.md) | [spec](danmark-personnummer-python/spec/index.md) |
| Ruby | [`danmark-personnummer-ruby`](danmark-personnummer-ruby/) | [README](danmark-personnummer-ruby/README.md) | [spec](danmark-personnummer-ruby/spec/index.md) |
| Rust | [`danmark-personnummer-rust`](danmark-personnummer-rust/) | [README](danmark-personnummer-rust/README.md) | [spec](danmark-personnummer-rust/spec/index.md) |
| Swift | [`danmark-personnummer-swift`](danmark-personnummer-swift/) | [README](danmark-personnummer-swift/README.md) | [spec](danmark-personnummer-swift/spec/index.md) |
| TypeScript | [`danmark-personnummer-typescript`](danmark-personnummer-typescript/) | [README](danmark-personnummer-typescript/README.md) | [spec](danmark-personnummer-typescript/spec/index.md) |
| Zig | [`danmark-personnummer-zig`](danmark-personnummer-zig/) | [README](danmark-personnummer-zig/README.md) | [spec](danmark-personnummer-zig/spec/index.md) |

## Privacy and security

A national identifier is personal data. Validate it at the point of entry, store it only where
needed, and keep it out of logs, URLs, analytics, and error messages. None of these packages log,
store, or transmit input, and their errors carry no part of the rejected value.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](../LICENSE.md).
