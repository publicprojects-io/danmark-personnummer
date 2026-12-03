//! # Personal Identification Number (CPR) — Denmark
//!
//! Validate the Personal Identification Number (CPR) of Denmark (Personnummer (CPR-nummer)).
//!
//! Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next
//! three are a serial number whose final digit encodes sex (odd for men, even for women), and the
//! last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).
//!
//! **Where to find it:** Danish health insurance card (sundhedskort), national ID, driving licence,
//! passport, and most official correspondence.
//!
//! |  |  |
//! |---|---|
//! | Country | Denmark (Danmark), ISO 3166 code `DK` |
//! | Identifier | Personal Identification Number (CPR) |
//! | Native name | Personnummer (CPR-nummer) |
//! | Check digit | none published; format rules only |
//! | Errors this crate can report | [`Error::Characters`], [`Error::Length`], [`Error::Date`] |
//!
//! ## Format
//!
//! 10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).
//!
//! ## Validation rules
//!
//! Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year
//! gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the
//! 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11
//! check, so only the date is checked.
//!
//! The rules are tried in order and the first one broken is reported:
//!
//! - [`Error::Characters`]: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
//! - [`Error::Length`]: too few or too many characters once separators are removed.
//! - [`Error::Date`]: the embedded date of birth is not a real calendar date.
//!
//! A string that breaks a rule is invalid data, so it is reported, never repaired: nothing is
//! trimmed to length, padded, re-cased or guessed. A value that passes is well formed; it does not
//! prove that the identifier was issued, or that it belongs to the person presenting it.
//!
//! ## Normalization
//!
//! The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
//! See [`compact`].
//!
//! ## Quick start
//!
//! ```
//! use danmark_personnummer::{is_valid, validate, Error};
//!
//! assert_eq!(validate("010180-1234"), Ok(()));
//! assert!(is_valid("010180-1234"));
//! assert_eq!(validate("§10180-1234"), Err(Error::Characters));
//! ```
//!
//! ## Handling errors
//!
//! Every [`Error`] variant names the rule that failed, so a form can say exactly what is wrong.
//!
//! ```
//! use danmark_personnummer::{validate, Error};
//!
//! match validate("010180-1234") {
//!     Ok(()) => println!("valid"),
//!     Err(Error::Characters) => println!("characters: {error_text}", error_text = Error::Characters),
//!     Err(Error::Length) => println!("length: {error_text}", error_text = Error::Length),
//!     Err(Error::Date) => println!("date: {error_text}", error_text = Error::Date),
//!     Err(other) => println!("invalid: {other}"),
//! }
//! ```
//!
//! ## Keeping a validated value
//!
//! [`DanmarkPersonnummer`] holds an identifier that has passed [`validate`], in its [`compact`]
//! form, so code that
//! receives one never needs to validate it again.
//!
//! ```
//! use danmark_personnummer::DanmarkPersonnummer;
//!
//! let id: DanmarkPersonnummer = "010180-1234".parse()?;
//! assert_eq!(id.as_str(), "0101801234");
//! # Ok::<(), danmark_personnummer::Error>(())
//! ```
//!
//! ## Worked examples
//!
//! ```
//! use danmark_personnummer::{validate, Error};
//!
//! assert_eq!(validate("010180-1234"), Ok(()));
//! assert_eq!(validate("010105-4234"), Ok(()));
//! assert_eq!(validate("010160-4234"), Ok(()));
//! assert_eq!(validate("010105-5234"), Ok(()));
//! assert_eq!(validate("010160-5234"), Ok(()));
//! assert_eq!(validate("290200-5234"), Ok(()));
//! assert_eq!(validate("290259-5234"), Err(Error::Date));
//! assert_eq!(validate("310280-1234"), Err(Error::Date));
//! assert_eq!(validate("011380-1234"), Err(Error::Date));
//! assert_eq!(validate("010180-123"), Err(Error::Length));
//! assert_eq!(validate("010180-123x"), Err(Error::Characters));
//! assert_eq!(validate("290200-4000"), Ok(()));
//! assert_eq!(validate("290200-0000"), Err(Error::Date));
//! assert_eq!(validate("290258-5000"), Err(Error::Date));
//! assert_eq!(validate("290240-9000"), Ok(()));
//! assert_eq!(validate("§10180-1234"), Err(Error::Characters));
//! ```
//!
//! ## Privacy
//!
//! A national identifier is personal data. Validate it where it is entered, store it only where
//! it is needed, and keep it out of logs, URLs and error messages. This crate never logs, stores or
//! transmits anything; [`Error`] values carry no part of the input.
//!
//! ## Specification
//!
//! The contract this crate implements, with every rule and worked example, is in `spec/index.md`
//! in the crate's source. The spec is the source of truth: a change to a rule changes the spec,
//! the code, this documentation and the tests together.
//!
//! ## References
//!
//! - [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
//! - Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
//!   and validator this crate follows.
//!
#![forbid(unsafe_code)]
#![deny(missing_docs)]
#![deny(clippy::pedantic)]

use core::fmt;
use core::str::FromStr;

/// Why an identifier failed validation: which rule it broke.
///
/// [`validate`] reports the first rule broken. The variants are the same in every identifier
/// crate of this family, so code that handles several identifiers can treat their errors alike.
/// An `Error` carries no part of the rejected input, so it is safe to log.
///
/// # Examples
///
/// ```
/// use danmark_personnummer::{validate, Error};
///
/// let error = validate("§10180-1234").unwrap_err();
/// assert_eq!(error, Error::Characters);
/// assert_eq!(error.to_string(), "characters that cannot appear in this identifier");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    /// Characters that cannot appear in this identifier. This crate reports it for a character
    /// outside the identifier's alphabet, such as a letter where only digits belong, a lower-case
    /// letter, or a symbol.
    ///
    /// ```
    /// assert_eq!(danmark_personnummer::validate("010180-123x"), Err(danmark_personnummer::Error::Characters));
    /// ```
    Characters,

    /// The wrong number of characters. This crate reports it for too few or too many characters
    /// once separators are removed.
    ///
    /// ```
    /// assert_eq!(danmark_personnummer::validate("010180-123"), Err(danmark_personnummer::Error::Length));
    /// ```
    Length,

    /// The check digit or check letter does not match. This identifier's rules never report this
    /// variant; it exists so that every identifier crate has the same error type.
    Checksum,

    /// An embedded date of birth that is not a real calendar date. This crate reports it for the
    /// embedded date of birth is not a real calendar date.
    ///
    /// ```
    /// assert_eq!(danmark_personnummer::validate("290259-5234"), Err(danmark_personnummer::Error::Date));
    /// ```
    Date,

    /// Another structural rule of the scheme (an unassigned prefix, a reserved block, an impossible
    /// serial). This identifier's rules never report this variant; it exists so that every
    /// identifier crate has the same error type.
    Structure,
}

/// Writes a short lower-case description of the rule that failed, suitable for a log line or
/// as the basis of a user-facing message.
impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::Characters => "characters that cannot appear in this identifier",
            Self::Length => "the wrong number of characters",
            Self::Checksum => "the check digit or check letter does not match",
            Self::Date => "an embedded date that is not a real calendar date",
            Self::Structure => "a structural rule of the scheme is broken",
        })
    }
}

/// `Error` is a standard error, so it works with `?`, `Box<dyn std::error::Error>` and error
/// reporting crates.
impl std::error::Error for Error {}

/// Short alias used by the validator below, so that each rule reads `Err(E::Checksum)`.
type E = Error;

/// Validates a Personal Identification Number (CPR) (Denmark).
///
/// Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year
/// gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the
/// 2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11
/// check, so only the date is checked.
///
/// The value is first reduced to its [`compact`] form; the rules then run in order and the
/// first one broken is returned.
///
/// # Arguments
///
/// * `value` — the identifier as typed or stored, with or without separators.
///
/// # Returns
///
/// `Ok(())` when every rule passes. A passing value is well formed; it is not proof that the
/// identifier was issued.
///
/// # Errors
///
/// - [`Error::Characters`]: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
/// - [`Error::Length`]: too few or too many characters once separators are removed.
/// - [`Error::Date`]: the embedded date of birth is not a real calendar date.
///
/// # Examples
///
/// ```
/// use danmark_personnummer::{validate, Error};
///
/// assert_eq!(validate("010180-1234"), Ok(()));
/// assert_eq!(validate("§10180-1234"), Err(Error::Characters));
/// ```
pub fn validate(value: &str) -> Result<(), Error> {
    // Separators are removed first, then the identifier's own rules run on what remains.
    validate_compact(&compact(value))
}

/// True when [`validate`] accepts the identifier.
///
/// Use it where only a yes or no is needed, such as filtering a list; use [`validate`] when the
/// reason for a rejection matters.
///
/// # Examples
///
/// ```
/// use danmark_personnummer::is_valid;
///
/// assert!(is_valid("010180-1234"));
/// assert!(!is_valid(""));
/// ```
#[must_use]
pub fn is_valid(value: &str) -> bool {
    validate(value).is_ok()
}

/// A Personal Identification Number (CPR) (Denmark) that has passed [`validate`], held in its
/// [`compact`] form.
///
/// The only ways to make one are [`DanmarkPersonnummer::parse`], [`str::parse`] and [`TryFrom<&str>`], and each
/// validates first, so holding a `DanmarkPersonnummer` proves the value is well formed. Equality, ordering
/// and hashing use the compact form, so two spellings of the same identifier compare equal.
///
/// # Examples
///
/// ```
/// use danmark_personnummer::DanmarkPersonnummer;
///
/// let id: DanmarkPersonnummer = "010180-1234".parse()?;
/// assert_eq!(id.as_str(), "0101801234");
/// assert_eq!(id.to_string(), "0101801234");
/// # Ok::<(), danmark_personnummer::Error>(())
/// ```
#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DanmarkPersonnummer(String);

impl DanmarkPersonnummer {
    /// Validates the identifier and keeps its [`compact`] form.
    ///
    /// # Errors
    ///
    /// The first rule the identifier breaks, as an [`Error`]; see [`validate`].
    ///
    /// # Examples
    ///
    /// ```
    /// use danmark_personnummer::{DanmarkPersonnummer, Error};
    ///
    /// assert!(DanmarkPersonnummer::parse("010180-1234").is_ok());
    /// assert_eq!(DanmarkPersonnummer::parse("§10180-1234"), Err(Error::Characters));
    /// ```
    pub fn parse(value: &str) -> Result<Self, Error> {
        let normalized = compact(value);
        validate_compact(&normalized)?;
        Ok(Self(normalized))
    }

    /// The identifier in its [`compact`] form.
    ///
    /// # Examples
    ///
    /// ```
    /// let id = danmark_personnummer::DanmarkPersonnummer::parse("010180-1234").unwrap();
    /// assert_eq!(id.as_str(), "0101801234");
    /// ```
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }

    /// The identifier in its [`compact`] form, as an owned string.
    ///
    /// # Examples
    ///
    /// ```
    /// let id = danmark_personnummer::DanmarkPersonnummer::parse("010180-1234").unwrap();
    /// assert_eq!(id.into_string(), "0101801234");
    /// ```
    #[must_use]
    pub fn into_string(self) -> String {
        self.0
    }
}

/// Parses with [`DanmarkPersonnummer::parse`], so `"...".parse::<DanmarkPersonnummer>()` validates.
impl FromStr for DanmarkPersonnummer {
    type Err = Error;

    fn from_str(value: &str) -> Result<Self, Error> {
        Self::parse(value)
    }
}

/// Converts with [`DanmarkPersonnummer::parse`], so `DanmarkPersonnummer::try_from("...")` validates.
impl TryFrom<&str> for DanmarkPersonnummer {
    type Error = Error;

    fn try_from(value: &str) -> Result<Self, Error> {
        Self::parse(value)
    }
}

/// Writes the [`compact`] form, without separators.
impl fmt::Display for DanmarkPersonnummer {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

/// Borrows the [`compact`] form.
impl AsRef<str> for DanmarkPersonnummer {
    fn as_ref(&self) -> &str {
        &self.0
    }
}

/// The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
///
/// [`validate`] calls this first, and [`DanmarkPersonnummer`] stores its result. It never fails and never
/// panics: validation, not normalization, decides whether the value is acceptable. Applying it
/// twice gives the same result as applying it once.
///
/// # Examples
///
/// ```
/// assert_eq!(danmark_personnummer::compact("010180-1234"), "0101801234");
/// ```
#[must_use]
pub fn compact(value: &str) -> String {
    strip_separators(value)
}

// ---------------------------------------------------------------------------------------------
// The validator. It receives the compact form and applies the scheme's rules in order,
// returning the first rule broken. Every slice it takes is preceded by a character or
// length check, so slicing never splits a multi-byte character and never panics.

fn validate_compact(s: &str) -> Result<(), E> {
    // Only digits (else Characters), exactly ten (else Length).
    check_digits(s, &[10])?;
    // Positions 5-6 are the year within the century.
    let yy = field(&s[4..6]);
    // Position 7, the first of the four serial digits, encodes the century.
    let d7 = field(&s[6..7]);
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    let century = match d7 {
        0..=3 => 1900,
        4 | 9 => {
            if yy <= 36 {
                2000
            } else {
                1900
            }
        }
        _ => {
            if yy <= 57 {
                2000
            } else {
                1800
            }
        }
    };
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    if is_calendar_date(century + yy, field(&s[2..4]), field(&s[0..2])) {
        Ok(())
    } else {
        Err(E::Date)
    }
}

// ---------------------------------------------------------------------------------------------
// Private helpers. Each identifier crate carries its own copy of the helpers it uses, so the
// crates share no code and have no dependencies.

/// The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
fn strip_separators(value: &str) -> String {
    value
        .chars()
        .filter(|c| !matches!(c, ' ' | '.' | '-' | '/'))
        .collect()
}

/// True when `s` is non-empty and every character is an ASCII digit.
fn is_digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

/// Every character a digit (else `Characters`), and one of the allowed lengths (else `Length`).
fn check_digits(s: &str, lengths: &[usize]) -> Result<(), Error> {
    if !is_digits(s) {
        return Err(Error::Characters);
    }
    if !lengths.contains(&s.len()) {
        return Err(Error::Length);
    }
    Ok(())
}

/// The decimal value of an all-digit string; long input saturates.
fn number(s: &str) -> u64 {
    s.bytes().fold(0u64, |n, b| {
        n.saturating_mul(10)
            .saturating_add(u64::from(b.wrapping_sub(b'0')))
    })
}

/// The decimal value of a short all-digit field (a day, a month, a year).
fn field(s: &str) -> u32 {
    u32::try_from(number(s)).unwrap_or(u32::MAX)
}

/// True when year, month (1 to 12) and day name a real calendar day; the year is a full year.
fn is_calendar_date(year: u32, month: u32, day: u32) -> bool {
    let leap = (year.is_multiple_of(4) && !year.is_multiple_of(100)) || year.is_multiple_of(400);
    let last = match month {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 if leap => 29,
        2 => 28,
        _ => return false,
    };
    (1..=last).contains(&day)
}

/// The README's code examples, compiled and run as doctests so that the README cannot drift
/// from the code.
#[cfg(doctest)]
#[doc = include_str!("../README.md")]
pub struct ReadmeDoctests;

#[cfg(test)]
mod tests {
    use super::*;

    /// The documented example is valid, and every constructor agrees with `validate`.
    #[test]
    fn example_is_valid() {
        assert_eq!(validate("010180-1234"), Ok(()));
        assert!(is_valid("010180-1234"));
        let id = DanmarkPersonnummer::parse("010180-1234").unwrap();
        assert_eq!(id.as_str(), compact("010180-1234"));
        assert_eq!(id.as_str(), "0101801234");
        assert_eq!(id.to_string(), id.as_ref());
        assert_eq!(DanmarkPersonnummer::try_from("010180-1234"), Ok(id.clone()));
        assert_eq!("010180-1234".parse::<DanmarkPersonnummer>(), Ok(id.clone()));
        assert_eq!(id.into_string(), compact("010180-1234"));
    }

    /// Every worked example in the spec gives the documented result.
    #[test]
    fn worked_examples() {
        assert_eq!(validate("010180-1234"), Ok(()));
        assert_eq!(validate("010105-4234"), Ok(()));
        assert_eq!(validate("010160-4234"), Ok(()));
        assert_eq!(validate("010105-5234"), Ok(()));
        assert_eq!(validate("010160-5234"), Ok(()));
        assert_eq!(validate("290200-5234"), Ok(()));
        assert_eq!(validate("290259-5234"), Err(E::Date));
        assert_eq!(validate("310280-1234"), Err(E::Date));
        assert_eq!(validate("011380-1234"), Err(E::Date));
        assert_eq!(validate("010180-123"), Err(E::Length));
        assert_eq!(validate("010180-123x"), Err(E::Characters));
        assert_eq!(validate("290200-4000"), Ok(()));
        assert_eq!(validate("290200-0000"), Err(E::Date));
        assert_eq!(validate("290258-5000"), Err(E::Date));
        assert_eq!(validate("290240-9000"), Ok(()));
        assert_eq!(validate("§10180-1234"), Err(E::Characters));
    }

    /// Invariant: `compact` is idempotent, and validating a value or its compact form agrees.
    #[test]
    fn compact_is_idempotent() {
        for (value, _) in WORKED {
            let once = compact(value);
            assert_eq!(compact(&once), once);
            assert_eq!(validate(value), validate(&once));
        }
    }

    /// Invariant: validation is total. No input panics, including multi-byte characters at
    /// every position and strings of every length up to well past the identifier's.
    #[test]
    fn never_panics() {
        let example: Vec<char> = "010180-1234".chars().collect();
        for i in 0..example.len() {
            for replacement in ['é', '€', '𝟘', '\u{0}', 'a', 'Z', '-', ' '] {
                let mut chars = example.clone();
                chars[i] = replacement;
                let value: String = chars.iter().collect();
                let _ = validate(&value);
                let _ = compact(&value);
            }
        }
        // A two-byte character in place of two one-byte characters keeps the byte length the
        // same, which catches a validator that checks the length in bytes and then slices.
        for i in 0..example.len().saturating_sub(1) {
            for replacement in ['é', 'ß', 'Ñ'] {
                let mut chars = example.clone();
                chars[i] = replacement;
                chars.remove(i + 1);
                let _ = validate(&chars.iter().collect::<String>());
            }
        }
        for n in 0..40 {
            for c in ['0', '9', 'A', 'é', '€', '§'] {
                let _ = validate(&c.to_string().repeat(n));
            }
        }
    }

    /// Invariant: an `Error` displays as a fixed description and never echoes the input.
    #[test]
    fn errors_do_not_echo_input() {
        let error = validate("§10180-1234").unwrap_err();
        assert_eq!(error, E::Characters);
        assert!(!error.to_string().contains('§'));
        assert_eq!(
            E::Checksum.to_string(),
            "the check digit or check letter does not match"
        );
    }

    /// The worked examples, shared by the tests above.
    const WORKED: &[(&str, Result<(), Error>)] = &[
        ("010180-1234", Ok(())),
        ("010105-4234", Ok(())),
        ("010160-4234", Ok(())),
        ("010105-5234", Ok(())),
        ("010160-5234", Ok(())),
        ("290200-5234", Ok(())),
        ("290259-5234", Err(Error::Date)),
        ("310280-1234", Err(Error::Date)),
        ("011380-1234", Err(Error::Date)),
        ("010180-123", Err(Error::Length)),
        ("010180-123x", Err(Error::Characters)),
        ("290200-4000", Ok(())),
        ("290200-0000", Err(Error::Date)),
        ("290258-5000", Err(Error::Date)),
        ("290240-9000", Ok(())),
        ("§10180-1234", Err(Error::Characters)),
    ];

    /// The `WORKED` table and the assertions in `worked_examples` agree.
    #[test]
    fn worked_table() {
        for (value, expected) in WORKED {
            assert_eq!(validate(value), *expected, "{value}");
        }
    }

    #[test]
    fn checks_seventh_digit_century_matrix() {
        assert_eq!(validate("290200-4000"), Ok(()));
        assert_eq!(validate("290200-0000"), Err(E::Date));
        assert_eq!(validate("290258-5000"), Err(E::Date));
        assert_eq!(validate("290240-9000"), Ok(()));
    }
}
