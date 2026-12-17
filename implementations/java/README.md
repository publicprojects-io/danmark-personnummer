# danmark-personnummer-with-java

Validate the **Personal Identification Number (CPR)** of **Denmark** — Personnummer (CPR-nummer) (Danmark) — in Java.

- No runtime dependencies.
- One function to check a value, one type to carry a checked value.
- Every error names the rule that failed.
- Rules and worked examples are written down in a [specification](spec/index.md).
- The Java twin of the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust): same rules, same results.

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

Maven:

```xml
<dependency>
  <groupId>io.publicprojects</groupId>
  <artifactId>danmark-personnummer-with-java</artifactId>
  <version>0.1.0</version>
</dependency>
```

Gradle:

```kotlin
implementation("io.publicprojects:danmark-personnummer-with-java:0.1.0")
```

The package needs Java 17 or later. Its Java package is `io.publicprojects.danmark_personnummer` (the JPMS module has the same name), so it can be used alongside the other identifier packages of this family.

## Quick start

```java
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer;

// A well-formed value passes.
DanmarkPersonnummer.validate("010180-1234"); // Optional.empty
DanmarkPersonnummer.isValid("010180-1234"); // true

// A malformed value fails with the rule it broke.
DanmarkPersonnummer.validate("\u00a710180-1234"); // Optional[CHARACTERS]
```

## Tutorial

### 1. Validate what the user typed

```java
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer;
import io.publicprojects.danmark_personnummer.ErrorKind;
import io.publicprojects.danmark_personnummer.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

String typed = "010180-1234";
if (DanmarkPersonnummer.validate(typed).isEmpty()) {
    // Accept the value.
}
assertTrue(DanmarkPersonnummer.isValid(typed));
```

### 2. Tell the user what is wrong

```java
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer;
import io.publicprojects.danmark_personnummer.ErrorKind;
import io.publicprojects.danmark_personnummer.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

java.util.function.Function<ErrorKind, String> message = error -> switch (error) {
        case CHARACTERS -> "This number contains characters that are not allowed.";
        case LENGTH -> "This number has the wrong number of characters.";
        case CHECKSUM -> "This number looks mistyped: its check digit does not match.";
        case DATE -> "The date of birth in this number is not a real date.";
        case STRUCTURE -> "This number does not follow the issuing rules.";
};

Optional<ErrorKind> error = DanmarkPersonnummer.validate("\u00a710180-1234");
assertEquals("This number contains characters that are not allowed.", error.map(message).orElse(""));
```

### 3. Keep the validated value

```java
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer;
import io.publicprojects.danmark_personnummer.ErrorKind;
import io.publicprojects.danmark_personnummer.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

DanmarkPersonnummer id = DanmarkPersonnummer.parse("010180-1234");
assertEquals("0101801234", id.value());
assertEquals("stored 10 characters", "stored " + id.value().length() + " characters");
```

### 4. Normalize before storing

```java
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer;
import io.publicprojects.danmark_personnummer.ErrorKind;
import io.publicprojects.danmark_personnummer.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

assertEquals("0101801234", DanmarkPersonnummer.compact("010180-1234"));
```

### 5. Check many values at once

```java
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer;
import io.publicprojects.danmark_personnummer.ErrorKind;
import io.publicprojects.danmark_personnummer.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

List<String> inputs = List.of("010180-1234", "\u00a710180-1234", "");
List<String> accepted = inputs.stream().filter(DanmarkPersonnummer::isValid).toList();
assertEquals(List.of("010180-1234"), accepted);

long problems = inputs.stream().map(DanmarkPersonnummer::validate).filter(Optional::isPresent).count();
assertEquals(2, problems);
```

### 6. Catch an invalid value

```java
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer;
import io.publicprojects.danmark_personnummer.ErrorKind;
import io.publicprojects.danmark_personnummer.IdentifierException;
import java.util.List;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;

IdentifierException thrown = assertThrows(IdentifierException.class, () -> DanmarkPersonnummer.parse("\u00a710180-1234"));
assertEquals(ErrorKind.CHARACTERS, thrown.kind());
assertTrue(DanmarkPersonnummer.tryParse("\u00a710180-1234").isEmpty());
```

## Examples

Every row below is a test in this package.

| Input | Result |
|---|---|
| `010180-1234` | `Optional.empty()` |
| `010105-4234` | `Optional.empty()` |
| `010160-4234` | `Optional.empty()` |
| `010105-5234` | `Optional.empty()` |
| `010160-5234` | `Optional.empty()` |
| `290200-5234` | `Optional.empty()` |
| `290259-5234` | `Optional.of(ErrorKind.DATE)` |
| `310280-1234` | `Optional.of(ErrorKind.DATE)` |
| `011380-1234` | `Optional.of(ErrorKind.DATE)` |
| `010180-123` | `Optional.of(ErrorKind.LENGTH)` |
| `010180-123x` | `Optional.of(ErrorKind.CHARACTERS)` |
| `290200-4000` | `Optional.empty()` |
| `290200-0000` | `Optional.of(ErrorKind.DATE)` |
| `290258-5000` | `Optional.of(ErrorKind.DATE)` |
| `290240-9000` | `Optional.empty()` |
| `§10180-1234` | `Optional.of(ErrorKind.CHARACTERS)` |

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
| `DanmarkPersonnummer.validate(String) : Optional<ErrorKind>` | Check a value; on failure, name the rule it broke. |
| `DanmarkPersonnummer.isValid(String) : boolean` | Check a value when only yes or no matters. |
| `DanmarkPersonnummer.compact(String) : String` | The normalized form that is validated and stored. |
| `DanmarkPersonnummer` | A validated value: `parse` (throws), `tryParse` (returns `Optional`), `value`, `toString`, `equals`, `hashCode`, `compareTo`. |
| `ErrorKind` | `CHARACTERS`, `LENGTH`, `CHECKSUM`, `DATE`, `STRUCTURE`; `description()` gives a fixed description. |
| `IdentifierException` | Thrown by `parse`; `kind()` names the rule. Extends `IllegalArgumentException`. |

A null string is a programming error, not invalid data: every method throws `NullPointerException` for it. Full documentation is in the Javadoc.

## Design

- **Specification first.** [spec/index.md](spec/index.md) is the contract. A change to a rule
  changes the spec, the code, the Javadoc and the tests together.
- **Report, never repair.** Invalid input is reported, not corrected.
- **Total.** Validation returns for every string, including empty strings and any Unicode. A
  test feeds it multi-byte characters at every position.
- **Standalone.** No runtime dependencies, and no code shared with the other identifier
  packages in its family: it carries its own copy of every helper it uses.
- **Strict.** Compiled with `-Xlint:all -Werror`; the class is final and immutable.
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
mvn verify        # compile with all lint warnings as errors, then run the tests
mvn javadoc:javadoc
```

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- [Specification](spec/index.md)
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator this package follows.

## License

MIT, Apache-2.0, BSD-3-Clause, GPL-2.0-only, GPL-3.0-only, OGL-UK-3.0, CC-BY-SA-4.0; see [LICENSE.md](LICENSE.md).
