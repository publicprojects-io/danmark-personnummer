/**
 * @file danmark_personnummer.h
 * @brief Validate the Personal Identification Number (CPR) of Denmark (Personnummer (CPR-nummer)).
 *
 * Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next
 * three are a serial number whose final digit encodes sex (odd for men, even for women), and the
 * last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).
 *
 * Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year
 * gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s
 * up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check,
 * so only the date is checked.
 *
 * The rules are tried in order and the first one broken is reported:
 *
 * - DANMARK_PERSONNUMMER_CHARACTERS: a character outside the identifier's alphabet, such as a
 *   letter where only digits belong, a lower-case letter, or a symbol.
 * - DANMARK_PERSONNUMMER_LENGTH: too few or too many characters once separators are removed.
 * - DANMARK_PERSONNUMMER_DATE: the embedded date of birth is not a real calendar date.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * Strings are NUL-terminated and read as bytes (UTF-8), exactly as the Rust crate reads its
 * &str. Every function is total: it returns for any string of any length and any bytes, never
 * reads or writes out of bounds, and keeps no state, so it is safe to call from any thread.
 *
 * This library is the C twin of the Rust crate danmark-personnummer: same rules, same error kinds,
 * same worked examples. The contract is in spec/index.md.
 */
#ifndef DANMARK_PERSONNUMMER_H
#define DANMARK_PERSONNUMMER_H

#include <stdbool.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * The result of validation: DANMARK_PERSONNUMMER_OK, or why the identifier failed (which rule it
 * broke).
 *
 * The error kinds are the same in every identifier library of this family, and match the Rust
 * crates' Error variants. Describe one with danmark_personnummer_describe(); the description never
 * contains any part of the input, so it is safe to log.
 */
typedef enum danmark_personnummer_result {
    /** Every rule passes: the value is well formed. */
    DANMARK_PERSONNUMMER_OK = 0,
    /**
     * Characters: Characters that cannot appear in this identifier. For this identifier: a
     * character outside the identifier's alphabet, such as a letter where only digits belong, a
     * lower-case letter, or a symbol.
     */
    DANMARK_PERSONNUMMER_CHARACTERS = 1,
    /**
     * Length: The wrong number of characters. For this identifier: too few or too many characters
     * once separators are removed.
     */
    DANMARK_PERSONNUMMER_LENGTH = 2,
    /**
     * Checksum: The check digit or check letter does not match. Never reported by this identifier;
     * it exists so that every identifier package has the same error kinds.
     */
    DANMARK_PERSONNUMMER_CHECKSUM = 3,
    /**
     * Date: An embedded date of birth that is not a real calendar date. For this identifier: the
     * embedded date of birth is not a real calendar date.
     */
    DANMARK_PERSONNUMMER_DATE = 4,
    /**
     * Structure: Another structural rule of the scheme (an unassigned prefix, a reserved block, an
     * impossible serial). Never reported by this identifier; it exists so that every identifier
     * package has the same error kinds.
     */
    DANMARK_PERSONNUMMER_STRUCTURE = 5,
} danmark_personnummer_result;

/**
 * The size of danmark_personnummer_value::compact: longer than the compact form of any valid value.
 */
#define DANMARK_PERSONNUMMER_VALUE_CAPACITY 64

/**
 * A Personal Identification Number (CPR) (Denmark) that has passed danmark_personnummer_validate(),
 * held in its compact form. Make one with danmark_personnummer_parse(); two spellings of one
 * identifier give equal compact strings (compare them with strcmp).
 */
typedef struct danmark_personnummer_value {
    /** The compact form, NUL-terminated. */
    char compact[DANMARK_PERSONNUMMER_VALUE_CAPACITY];
} danmark_personnummer_value;

/**
 * Validates a Personal Identification Number (CPR) (Denmark). The value is first reduced to its
 * compact form (see danmark_personnummer_compact()); the rules then run in order and the first one
 * broken is returned. A passing value is well formed; it is not proof that the identifier was
 * issued.
 *
 * @param value A NUL-terminated string, read as UTF-8 bytes. NULL is rejected as
 *              DANMARK_PERSONNUMMER_CHARACTERS.
 * @return DANMARK_PERSONNUMMER_OK when every rule passes, otherwise the kind of the first rule
 *     broken.
 */
danmark_personnummer_result danmark_personnummer_validate(const char *value);

/**
 * True when danmark_personnummer_validate() returns DANMARK_PERSONNUMMER_OK.
 *
 * @param value A NUL-terminated string, or NULL (which is not valid).
 */
bool danmark_personnummer_is_valid(const char *value);

/**
 * As danmark_personnummer_validate(), for a string given by its bytes and length rather than
 * NUL-terminated, so
 * it may contain NUL bytes (which no identifier allows).
 *
 * @param value  The bytes of the string; NULL is rejected as DANMARK_PERSONNUMMER_CHARACTERS.
 * @param length The number of bytes.
 */
danmark_personnummer_result danmark_personnummer_validate_n(const char *value, size_t length);

/**
 * True when danmark_personnummer_validate_n() returns DANMARK_PERSONNUMMER_OK.
 *
 * @param value  The bytes of the string, or NULL (which is not valid).
 * @param length The number of bytes.
 */
bool danmark_personnummer_is_valid_n(const char *value, size_t length);

/**
 * Writes the form that is validated and stored. The identifier with its separators (space, dot,
 * dash, slash) removed; nothing else is touched. It never fails: validation, not normalization,
 * decides whether a value is acceptable. Applying it twice gives the same result as applying it
 * once.
 *
 * It behaves like snprintf: it returns the length of the whole compact form (without the NUL)
 * and, when out_size is not zero, writes as much of it as fits in out_size - 1 bytes followed by
 * a NUL. The result was cut short exactly when the return value is out_size or more; a cut may
 * fall inside a multi-byte character. Nothing is written when out_size is zero.
 *
 * @param value    A NUL-terminated string; NULL compacts to the empty string.
 * @param out      The buffer to write to; may be NULL (nothing is written).
 * @param out_size The size of out in bytes.
 * @return The length of the compact form, which may be more than out_size - 1.
 */
size_t danmark_personnummer_compact(const char *value, char *out, size_t out_size);

/**
 * As danmark_personnummer_compact(), for a string given by its bytes and length rather than
 * NUL-terminated. A NUL
 * byte in the value is kept in the compact form like any other non-separator byte, so use the
 * returned length rather than strlen on the result.
 *
 * @param value    The bytes of the string; NULL compacts to the empty string.
 * @param length   The number of bytes.
 * @param out      The buffer to write to; may be NULL (nothing is written).
 * @param out_size The size of out in bytes.
 * @return The length of the compact form, which may be more than out_size - 1.
 */
size_t danmark_personnummer_compact_n(const char *value, size_t length, char *out, size_t out_size);

/**
 * Validates the value as danmark_personnummer_validate() does and, when it is valid, keeps its
 * compact form.
 *
 * @param value A NUL-terminated string, or NULL (rejected as DANMARK_PERSONNUMMER_CHARACTERS).
 * @param out   Receives the compact form when the result is DANMARK_PERSONNUMMER_OK, and the empty
 *              string
 *              otherwise; NULL is rejected as DANMARK_PERSONNUMMER_CHARACTERS.
 * @return The same result as danmark_personnummer_validate().
 */
danmark_personnummer_result danmark_personnummer_parse(const char *value, danmark_personnummer_value *out);

/**
 * A short lower-case description of a result, the same text as the Rust crate's Display for
 * the matching Error (and "valid" for DANMARK_PERSONNUMMER_OK). It never contains any part of the
 * input.
 *
 * @param result A danmark_personnummer_result value.
 * @return A static string; "unknown result" for a value outside the enum.
 */
const char *danmark_personnummer_describe(danmark_personnummer_result result);

#ifdef __cplusplus
}
#endif

#endif /* DANMARK_PERSONNUMMER_H */
