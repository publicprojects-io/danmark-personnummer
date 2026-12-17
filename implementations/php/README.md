# danmark-personnummer-with-php

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in PHP.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The PHP twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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
composer require publicprojects/danmark-personnummer-with-php
```

The package needs PHP 8.1 or later and no extension beyond the core. Its namespace is `PublicProjects\DanmarkPersonnummer`, so it can be used alongside the other identifier packages of this family.

## Quick start

```php
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;

// A well-formed value passes.
DanmarkPersonnummer::validate('010180-1234'); // null
DanmarkPersonnummer::isValid('010180-1234'); // true

// A malformed value fails with the rule it broke.
DanmarkPersonnummer::validate('§10180-1234'); // ErrorKind::Characters
```

## Tutorial

### 1. Validate what the user typed

```php
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;

$typed = '010180-1234';
if (DanmarkPersonnummer::validate($typed) === null) {
    // Accept the value.
    echo "accepted\n";
}

// Prints:
// accepted
```

### 2. Tell the user what is wrong

```php
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;
use PublicProjects\DanmarkPersonnummer\ErrorKind;

$message = fn (ErrorKind $error): string => match ($error) {
    ErrorKind::Characters => 'This number contains characters that are not allowed.',
    ErrorKind::Length => 'This number has the wrong number of characters.',
    ErrorKind::Checksum => 'This number looks mistyped: its check digit does not match.',
    ErrorKind::Date => 'The date of birth in this number is not a real date.',
    ErrorKind::Structure => 'This number does not follow the issuing rules.',
};

$error = DanmarkPersonnummer::validate('§10180-1234');
if ($error !== null) {
    echo $message($error), "\n";
}

// Prints:
// This number contains characters that are not allowed.
```

### 3. Keep the validated value

```php
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;

$id = DanmarkPersonnummer::parse('010180-1234');
echo $id, "\n";
echo 'stored ', strlen($id->value()), " characters\n";

// Prints:
// 0101801234
// stored 10 characters
```

### 4. Normalize before storing

```php
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;

echo DanmarkPersonnummer::compact('010180-1234'), "\n";

// Prints:
// 0101801234
```

### 5. Check many values at once

```php
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;

$inputs = ['010180-1234', '§10180-1234', ''];
$accepted = array_values(array_filter($inputs, DanmarkPersonnummer::isValid(...)));
$problems = count($inputs) - count($accepted);
echo count($accepted), ' ', $problems, "\n";

// Prints:
// 1 2
```

### 6. Catch an invalid value

```php
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;
use PublicProjects\DanmarkPersonnummer\IdentifierException;

try {
    DanmarkPersonnummer::parse('§10180-1234');
} catch (IdentifierException $e) {
    echo $e->kind()->name, "\n";
    echo $e->getMessage(), "\n";
}
echo DanmarkPersonnummer::tryParse('§10180-1234') === null ? 'null' : 'parsed', "\n";

// Prints:
// Characters
// characters that cannot appear in this identifier
// null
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
| `290259-5234` | `ErrorKind::Date` |
| `310280-1234` | `ErrorKind::Date` |
| `011380-1234` | `ErrorKind::Date` |
| `010180-123` | `ErrorKind::Length` |
| `010180-123x` | `ErrorKind::Characters` |
| `290200-4000` | `null` |
| `290200-0000` | `ErrorKind::Date` |
| `290258-5000` | `ErrorKind::Date` |
| `290240-9000` | `null` |
| `§10180-1234` | `ErrorKind::Characters` |

## Format

10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).

## Validation rules

Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check, so only the date is checked.

The rules run in order, and the first one broken is reported:

| Kind | Meaning for this identifier | Example input |
|---|---|---|
| `ErrorKind::Characters` | a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol | `010180-123x` |
| `ErrorKind::Length` | too few or too many characters once separators are removed | `010180-123` |
| `ErrorKind::Date` | the embedded date of birth is not a real calendar date | `290259-5234` |

Nothing is repaired: a value is never trimmed, padded, re-cased or guessed. A value that breaks a
rule is reported, so the person who typed it can correct it.

## API

| Item | Purpose |
|---|---|
| `DanmarkPersonnummer::validate(string $value): ?ErrorKind` | Check a value; on failure, name the rule it broke. |
| `DanmarkPersonnummer::isValid(string $value): bool` | Check a value when only yes or no matters. |
| `DanmarkPersonnummer::compact(string $value): string` | The normalized form that is validated and stored. |
| `DanmarkPersonnummer` | A validated value: `parse` (throws), `tryParse` (returns `null`), `value`, `__toString`, `equals`, `jsonSerialize`. |
| `ErrorKind` | A string-backed enum: `Characters`, `Length`, `Checksum`, `Date`, `Structure`; `description()` gives a fixed description. |
| `IdentifierException` | Thrown by `parse`; `kind()` names the rule. Extends `InvalidArgumentException`. |

Every method takes a `string` under `declare(strict_types=1)`; a non-string is a `TypeError`, not invalid data. Full documentation is in the PHPDoc comments.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the PHPDoc and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** `declare(strict_types=1)` in every file; checked by PHPStan at its highest level; the class is final and immutable.
- **Bytes, like Rust.** PHP strings are bytes, as Rust's are, so the validator reads them byte by byte with ASCII-only tests; no `mbstring` needed.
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
composer install
vendor/bin/phpunit   # unit tests, worked examples and the README examples
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
