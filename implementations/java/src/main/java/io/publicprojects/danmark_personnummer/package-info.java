/**
 * Validate the Personal Identification Number (CPR) of Denmark (Personnummer (CPR-nummer)).
 *
 * <p>Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next
 * three are a serial number whose final digit encodes sex (odd for men, even for women), and the
 * last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).
 *
 * <p>Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year
 * gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s
 * up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check,
 * so only the date is checked.
 *
 * <p>The rules are tried in order and the first one broken is reported:
 *
 * <ul>
 *   <li>{@link ErrorKind#CHARACTERS}: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.</li>
 *   <li>{@link ErrorKind#LENGTH}: too few or too many characters once separators are removed.</li>
 *   <li>{@link ErrorKind#DATE}: the embedded date of birth is not a real calendar date.</li>
 * </ul>
 *
 * <p>Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A
 * value that passes is well formed; it does not prove that the identifier was issued.
 *
 * <p>This package is the Java twin of the Rust crate {@code danmark-personnummer}: same rules, same error
 * kinds, same worked examples. The contract is in {@code spec/index.md}.
 */
package io.publicprojects.danmark_personnummer;
