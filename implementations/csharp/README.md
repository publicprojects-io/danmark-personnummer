# PublicProjects.DanmarkPersonnummer

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in C#.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The C# twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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
dotnet add package PublicProjects.DanmarkPersonnummer
```

The package targets .NET 8 or later. Everything is in the `PublicProjects` namespace, under names unique to this identifier, so it can be used alongside the other identifier packages of this family.

## Quick start

```csharp
using PublicProjects;

// A well-formed value passes.
DanmarkPersonnummer.Validate("010180-1234"); // null
DanmarkPersonnummer.IsValid("010180-1234"); // true

// A malformed value fails with the rule it broke.
DanmarkPersonnummer.Validate("\u00a710180-1234"); // DanmarkPersonnummerError.Characters
```

## Tutorial

### 1. Validate what the user typed

```csharp
using PublicProjects;
using Xunit;

var typed = "010180-1234";
if (DanmarkPersonnummer.Validate(typed) is null)
{
    // Accept the value.
}
Assert.True(DanmarkPersonnummer.IsValid(typed));
```

### 2. Tell the user what is wrong

```csharp
using PublicProjects;
using Xunit;

static string Message(DanmarkPersonnummerError error) => error switch
{
        DanmarkPersonnummerError.Characters => "This number contains characters that are not allowed.",
        DanmarkPersonnummerError.Length => "This number has the wrong number of characters.",
        DanmarkPersonnummerError.Checksum => "This number looks mistyped: its check digit does not match.",
        DanmarkPersonnummerError.Date => "The date of birth in this number is not a real date.",
        DanmarkPersonnummerError.Structure => "This number does not follow the issuing rules.",
    _ => "This number is not valid.",
};

var error = DanmarkPersonnummer.Validate("\u00a710180-1234");
Assert.Equal("This number contains characters that are not allowed.", error is { } e ? Message(e) : "");
```

### 3. Keep the validated value

```csharp
using PublicProjects;
using Xunit;

static string Record(DanmarkPersonnummer id) => $"stored {id.Value.Length} characters";

var id = DanmarkPersonnummer.Parse("010180-1234");
Assert.Equal("0101801234", id.Value);
Assert.Equal("stored 10 characters", Record(id));
```

### 4. Normalize before storing

```csharp
using PublicProjects;
using Xunit;

Assert.Equal("0101801234", DanmarkPersonnummer.Compact("010180-1234"));
```

### 5. Check many values at once

```csharp
using PublicProjects;
using Xunit;

string[] inputs = ["010180-1234", "\u00a710180-1234", ""];
var accepted = inputs.Where(DanmarkPersonnummer.IsValid).ToArray();
Assert.Equal(new[] { "010180-1234" }, accepted);

var problems = inputs.Select(DanmarkPersonnummer.Validate).Where(error => error is not null).ToArray();
Assert.Equal(2, problems.Length);
```

### 6. Catch an invalid value

```csharp
using PublicProjects;
using Xunit;

var thrown = Assert.Throws<DanmarkPersonnummerException>(() => DanmarkPersonnummer.Parse("\u00a710180-1234"));
Assert.Equal(DanmarkPersonnummerError.Characters, thrown.Error);
Assert.False(DanmarkPersonnummer.TryParse("\u00a710180-1234", out _));
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `010180-1234` | `null` |
| `010105-4234` | `null` |
| `010160-4234` | `null` |
| `010105-5234` | `null` |
| `010160-5234` | `null` |
| `290200-5234` | `null` |
| `290259-5234` | `DanmarkPersonnummerError.Date` |
| `310280-1234` | `DanmarkPersonnummerError.Date` |
| `011380-1234` | `DanmarkPersonnummerError.Date` |
| `010180-123` | `DanmarkPersonnummerError.Length` |
| `010180-123x` | `DanmarkPersonnummerError.Characters` |
| `290200-4000` | `null` |
| `290200-0000` | `DanmarkPersonnummerError.Date` |
| `290258-5000` | `DanmarkPersonnummerError.Date` |
| `290240-9000` | `null` |
| `§10180-1234` | `DanmarkPersonnummerError.Characters` |

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `DanmarkPersonnummerError.Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `DanmarkPersonnummerError.Length` | too few or too many characters once separators are removed | `010180-123` |
| `DanmarkPersonnummerError.Date` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `DanmarkPersonnummer.Validate(string) : DanmarkPersonnummerError?` | Check a value; on failure, name the rule it broke. |
| `DanmarkPersonnummer.IsValid(string?) : bool` | Check a value when only yes or no matters. |
| `DanmarkPersonnummer.Compact(string) : string` | The normalized form that is validated and stored. |
| `DanmarkPersonnummer` | A validated value: `Parse` (throws), `TryParse`, `Value`, `ToString`, equality; implements `IParsable`. |
| `DanmarkPersonnummerError` | `Characters`, `Length`, `Checksum`, `Date`, `Structure`. |
| `DanmarkPersonnummer.Describe(DanmarkPersonnummerError) : string` | A fixed description of each error kind. |
| `DanmarkPersonnummerException` | Thrown by `Parse`; `Error` names the rule. Extends `FormatException`. |

A null string is a programming error, not invalid data: `Validate`, `Compact` and `Parse` throw `ArgumentNullException`, while `IsValid` and `TryParse` return false. Full documentation is in the XML documentation comments.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the XML documentation and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Nullable reference types, warnings as errors, and the recommended .NET analyzers; trimming- and AOT-compatible.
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
dotnet test     # unit tests, worked examples and the README examples
dotnet pack -c Release
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
