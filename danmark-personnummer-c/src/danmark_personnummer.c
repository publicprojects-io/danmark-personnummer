/*
 * danmark_personnummer.c: the Personal Identification Number (CPR) (Denmark) validator.
 *
 * The C twin of the Rust crate danmark-personnummer; the public API is documented in
 * include/danmark_personnummer.h and
 * the contract in spec/index.md. Every helper here is static: the only visible symbols are the
 * danmark_personnummer_ functions declared in the header.
 */
#include "danmark_personnummer.h"

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* The size of the stack buffer validation compacts into. A longer compact form (far longer
 * than any identifier) is built on the heap, so that the answer is the Rust crate's for every
 * input, however long. */
#define COMPACT_STACK_BUFFER 256

/* ---------------------------------------------------------------------------------------------
 * Private helpers. Each identifier library carries its own copy of the helpers it uses, so the
 * libraries share no code and have no dependencies. */

/* Writes byte c at position at of a compact form being built in out (out_size bytes), when it
 * fits with room left for the terminating NUL; otherwise does nothing. Every compact function
 * writes through emit, so a short buffer is never overrun, and returns the full length. */
static void emit(char *out, size_t out_size, size_t at, char c) {
    if (out != NULL && at + 1 < out_size) {
        out[at] = c;
    }
}

/* The identifier (length bytes) with its separators (space, dot, dash, slash) removed; nothing
 * else is touched. Writes what fits into out (see emit) and returns the full length. */
static size_t strip_separators(const char *value, size_t length, char *out, size_t out_size) {
    size_t len = 0;
    for (size_t i = 0; i < length; i++) {
        char c = value[i];
        if (c != ' ' && c != '.' && c != '-' && c != '/') {
            emit(out, out_size, len++, c);
        }
    }
    return len;
}

/* True when byte c is an ASCII digit. */
static bool is_digit(char c) {
    return c >= '0' && c <= '9';
}

/* True when s (n bytes) is non-empty and every byte is an ASCII digit. */
static bool is_digits(const char *s, size_t n) {
    if (n == 0) {
        return false;
    }
    for (size_t i = 0; i < n; i++) {
        if (!is_digit(s[i])) {
            return false;
        }
    }
    return true;
}

/* Every byte a digit (else Characters), and the length one of the count allowed lengths (else
 * Length); DANMARK_PERSONNUMMER_OK when both hold. */
static danmark_personnummer_result check_digits(const char *s, size_t n, const size_t *lengths, size_t count) {
    if (!is_digits(s, n)) {
        return DANMARK_PERSONNUMMER_CHARACTERS;
    }
    for (size_t i = 0; i < count; i++) {
        if (lengths[i] == n) {
            return DANMARK_PERSONNUMMER_OK;
        }
    }
    return DANMARK_PERSONNUMMER_LENGTH;
}

/* The decimal value of an all-digit string s (n bytes); long input saturates. */
static uint64_t number(const char *s, size_t n) {
    uint64_t value = 0;
    for (size_t i = 0; i < n; i++) {
        uint64_t d = (uint64_t)(unsigned char)((unsigned char)s[i] - '0');
        if (value > (UINT64_MAX - d) / 10) {
            value = UINT64_MAX;
        } else {
            value = value * 10 + d;
        }
    }
    return value;
}

/* The decimal value of a short all-digit field (a day, a month, a year); saturates at
 * UINT32_MAX. */
static uint32_t field(const char *s, size_t n) {
    uint64_t value = number(s, n);
    return value > UINT32_MAX ? UINT32_MAX : (uint32_t)value;
}

/* True when year, month (1 to 12) and day name a real calendar day; the year is a full year. */
static bool is_calendar_date(uint32_t year, uint32_t month, uint32_t day) {
    bool leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
    uint32_t last;
    switch (month) {
    case 1: case 3: case 5: case 7: case 8: case 10: case 12:
        last = 31;
        break;
    case 4: case 6: case 9: case 11:
        last = 30;
        break;
    case 2:
        last = leap ? 29 : 28;
        break;
    default:
        return false;
    }
    return day >= 1 && day <= last;
}

/* ---------------------------------------------------------------------------------------------
 * The compact form, built into a caller's buffer. */

static size_t compact_unchecked(const char *value, size_t length, char *out, size_t out_size);

/* The compact form of value (length bytes) as a NUL-terminated string of *len bytes: in buf
 * (buf_size bytes) when it fits, otherwise in a new heap block that the caller frees. NULL only
 * when that heap allocation fails. */
static char *compact_view(const char *value, size_t length, char *buf, size_t buf_size, size_t *len) {
    size_t n = compact_unchecked(value, length, buf, buf_size);
    *len = n;
    if (n < buf_size) {
        buf[n] = '\0';
        return buf;
    }
    char *heap = malloc(n + 1);
    if (heap == NULL) {
        return NULL;
    }
    (void)compact_unchecked(value, length, heap, n + 1);
    heap[n] = '\0';
    return heap;
}

/* ---------------------------------------------------------------------------------------------
 * The validator. It receives the compact form (s, n bytes; s[n] is NUL) and applies the
 * scheme's rules in order, returning the first rule broken, or DANMARK_PERSONNUMMER_OK when every
 * rule passes. It
 * returns exactly what the Rust crate's validator returns for the same input. */

static danmark_personnummer_result validate_compact(const char *s, size_t n) {
    // Only digits (else Characters), exactly ten (else Length).
    danmark_personnummer_result r = check_digits(s, n, (const size_t[]){10}, 1);
    if (r != DANMARK_PERSONNUMMER_OK) {
        return r;
    }
    // Positions 5-6 are the year within the century.
    uint32_t yy = field(s + 4, 2);
    // Position 7, the first of the four serial digits, encodes the century.
    uint32_t d7 = field(s + 6, 1);
    // CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
    // 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
    uint32_t century;
    if (d7 <= 3) {
        century = 1900;
    } else if (d7 == 4 || d7 == 9) {
        century = yy <= 36 ? 2000 : 1900;
    } else {
        century = yy <= 57 ? 2000 : 1800;
    }
    // Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
    // (odd for men, even for women) is not a check digit for numbers issued since 2007, so
    // no checksum is enforced.
    if (is_calendar_date(century + yy, field(s + 2, 2), field(s, 2))) {
        return DANMARK_PERSONNUMMER_OK;
    }
    return DANMARK_PERSONNUMMER_DATE;
}

/* Removes separators; see the public compact function. */
static size_t compact_unchecked(const char *value, size_t length, char *out, size_t out_size) {
    return strip_separators(value, length, out, out_size);
}

/* ---------------------------------------------------------------------------------------------
 * The public API. */

danmark_personnummer_result danmark_personnummer_validate(const char *value) {
    if (value == NULL) {
        return DANMARK_PERSONNUMMER_CHARACTERS;
    }
    return danmark_personnummer_validate_n(value, strlen(value));
}

danmark_personnummer_result danmark_personnummer_validate_n(const char *value, size_t length) {
    if (value == NULL) {
        return DANMARK_PERSONNUMMER_CHARACTERS;
    }
    /* Separators are removed first, then the identifier's own rules run on what remains. */
    char buf[COMPACT_STACK_BUFFER];
    size_t n;
    char *s = compact_view(value, length, buf, sizeof buf, &n);
    if (s == NULL) {
        /* Only a compact form of COMPACT_STACK_BUFFER bytes or more reaches the heap, and no
         * identifier is that long. */
        return DANMARK_PERSONNUMMER_LENGTH;
    }
    danmark_personnummer_result result = validate_compact(s, n);
    if (s != buf) {
        free(s);
    }
    return result;
}

bool danmark_personnummer_is_valid(const char *value) {
    return danmark_personnummer_validate(value) == DANMARK_PERSONNUMMER_OK;
}

bool danmark_personnummer_is_valid_n(const char *value, size_t length) {
    return danmark_personnummer_validate_n(value, length) == DANMARK_PERSONNUMMER_OK;
}

size_t danmark_personnummer_compact(const char *value, char *out, size_t out_size) {
    return danmark_personnummer_compact_n(value, value == NULL ? 0 : strlen(value), out, out_size);
}

size_t danmark_personnummer_compact_n(const char *value, size_t length, char *out, size_t out_size) {
    if (out == NULL) {
        out_size = 0;
    }
    size_t n = value == NULL ? 0 : compact_unchecked(value, length, out, out_size);
    if (out_size > 0) {
        out[n < out_size ? n : out_size - 1] = '\0';
    }
    return n;
}

danmark_personnummer_result danmark_personnummer_parse(const char *value, danmark_personnummer_value *out) {
    if (out == NULL) {
        return DANMARK_PERSONNUMMER_CHARACTERS;
    }
    out->compact[0] = '\0';
    danmark_personnummer_result result = danmark_personnummer_validate(value);
    if (result != DANMARK_PERSONNUMMER_OK) {
        return result;
    }
    if (danmark_personnummer_compact(value, out->compact, sizeof out->compact) >= sizeof out->compact) {
        /* Unreachable: no valid compact form is that long. */
        out->compact[0] = '\0';
        return DANMARK_PERSONNUMMER_LENGTH;
    }
    return DANMARK_PERSONNUMMER_OK;
}

const char *danmark_personnummer_describe(danmark_personnummer_result result) {
    switch (result) {
    case DANMARK_PERSONNUMMER_OK:
        return "valid";
    case DANMARK_PERSONNUMMER_CHARACTERS:
        return "characters that cannot appear in this identifier";
    case DANMARK_PERSONNUMMER_LENGTH:
        return "the wrong number of characters";
    case DANMARK_PERSONNUMMER_CHECKSUM:
        return "the check digit or check letter does not match";
    case DANMARK_PERSONNUMMER_DATE:
        return "an embedded date that is not a real calendar date";
    case DANMARK_PERSONNUMMER_STRUCTURE:
        return "a structural rule of the scheme is broken";
    }
    return "unknown result";
}
