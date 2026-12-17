# danmark-personnummer-with-go

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in Go.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Go twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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
go get github.com/publicprojects-io/danmark-personnummer/implementations/go
```

The module needs Go 1.22 or later. Import it as `danmark_personnummer "github.com/publicprojects-io/danmark-personnummer/implementations/go"`.

## Quick start

```go
// A well-formed value passes.
danmark_personnummer.Validate("010180-1234") // nil
danmark_personnummer.IsValid("010180-1234") // true

// A malformed value fails with the rule it broke.
errors.Is(danmark_personnummer.Validate("§10180-1234"), danmark_personnummer.Characters) // true
```

## Tutorial

### 1. Validate what the user typed

```go
package main

import (
	"fmt"

	danmark_personnummer "github.com/publicprojects-io/danmark-personnummer/implementations/go"
)

func main() {
	typed := "010180-1234"
	if err := danmark_personnummer.Validate(typed); err == nil {
		// Accept the value.
		fmt.Println("accepted")
	}
	// Output:
	// accepted
}
```

### 2. Tell the user what is wrong

```go
package main

import (
	"errors"
	"fmt"

	danmark_personnummer "github.com/publicprojects-io/danmark-personnummer/implementations/go"
)

func main() {
	message := func(err error) string {
		switch {
		case errors.Is(err, danmark_personnummer.Characters):
			return "This number contains characters that are not allowed."
		case errors.Is(err, danmark_personnummer.Length):
			return "This number has the wrong number of characters."
		case errors.Is(err, danmark_personnummer.Checksum):
			return "This number looks mistyped: its check digit does not match."
		case errors.Is(err, danmark_personnummer.Date):
			return "The date of birth in this number is not a real date."
		case errors.Is(err, danmark_personnummer.Structure):
			return "This number does not follow the issuing rules."
		}
		return "This number is not valid."
	}

	fmt.Println(message(danmark_personnummer.Validate("§10180-1234")))
	// Output:
	// This number contains characters that are not allowed.
}
```

### 3. Keep the validated value

```go
package main

import (
	"fmt"

	danmark_personnummer "github.com/publicprojects-io/danmark-personnummer/implementations/go"
)

func main() {
	id, err := danmark_personnummer.Parse("010180-1234")
	if err != nil {
		panic(err)
	}
	fmt.Println(id)
	fmt.Printf("stored %d characters\n", len(id.String()))
	// Output:
	// 0101801234
	// stored 10 characters
}
```

### 4. Normalize before storing

```go
package main

import (
	"fmt"

	danmark_personnummer "github.com/publicprojects-io/danmark-personnummer/implementations/go"
)

func main() {
	fmt.Println(danmark_personnummer.Compact("010180-1234"))
	// Output:
	// 0101801234
}
```

### 5. Check many values at once

```go
package main

import (
	"fmt"

	danmark_personnummer "github.com/publicprojects-io/danmark-personnummer/implementations/go"
)

func main() {
	inputs := []string{"010180-1234", "§10180-1234", ""}
	var accepted []string
	problems := 0
	for _, value := range inputs {
		if danmark_personnummer.IsValid(value) {
			accepted = append(accepted, value)
		} else {
			problems++
		}
	}
	fmt.Println(len(accepted), problems)
	// Output:
	// 1 2
}
```

### 6. Catch an invalid value

```go
package main

import (
	"errors"
	"fmt"

	danmark_personnummer "github.com/publicprojects-io/danmark-personnummer/implementations/go"
)

func main() {
	_, err := danmark_personnummer.Parse("§10180-1234")
	var kind danmark_personnummer.ErrorKind
	fmt.Println(errors.As(err, &kind), kind == danmark_personnummer.Characters)
	fmt.Println(err)
	// Output:
	// true true
	// characters that cannot appear in this identifier
}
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
| `290259-5234` | `danmark_personnummer.Date` |
| `310280-1234` | `danmark_personnummer.Date` |
| `011380-1234` | `danmark_personnummer.Date` |
| `010180-123` | `danmark_personnummer.Length` |
| `010180-123x` | `danmark_personnummer.Characters` |
| `290200-4000` | `nil` |
| `290200-0000` | `danmark_personnummer.Date` |
| `290258-5000` | `danmark_personnummer.Date` |
| `290240-9000` | `nil` |
| `§10180-1234` | `danmark_personnummer.Characters` |

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `Length` | too few or too many characters once separators are removed | `010180-123` |
| `Date` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `Validate(value string) error` | Check a value; on failure, return the `ErrorKind` of the rule it broke. |
| `IsValid(value string) bool` | Check a value when only yes or no matters. |
| `Compact(value string) string` | The normalized form that is validated and stored. |
| `DanmarkPersonnummer` | A validated value: `Parse` (returns an error), `String`, `MarshalText`, `UnmarshalText`; comparable with `==`. |
| `ErrorKind` | `Characters`, `Length`, `Checksum`, `Date`, `Structure`; implements `error`, so `errors.Is` and `errors.As` work. |

Every exported function is total over strings: none panics. Full documentation is in the Go doc comments (`go doc`).

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Go doc comments and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** `go vet` clean; byte-level ASCII tests, as the Rust crate's.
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
go test ./...   # unit tests, worked examples and the README examples
go vet ./...
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
