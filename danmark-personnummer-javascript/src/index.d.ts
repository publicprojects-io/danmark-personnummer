/**
 * # Personal Identification Number (CPR) — Denmark
 *
 * Validate the Personal Identification Number (CPR) of Denmark (Personnummer (CPR-nummer)).
 *
 * Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next
 * three are a serial number whose final digit encodes sex (odd for men, even for women), and the
 * last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).
 *
 * **Where to find it:** Danish health insurance card (sundhedskort), national ID, driving licence,
 * passport, and most official correspondence.
 *
 * | | |
 * |---|---|
 * | Country | Denmark (Danmark), ISO 3166 code `DK` |
 * | Identifier | Personal Identification Number (CPR) |
 * | Native name | Personnummer (CPR-nummer) |
 * | Check digit | none published; format rules only |
 *
 * ## Format
 *
 * 10 digits in the format DDMMYYXXXX where the first 6 are the date of birth (DDMMYY).
 *
 * ## Validation rules
 *
 * Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year
 * gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the 2000s
 * up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11 check,
 * so only the date is checked.
 *
 * The rules are tried in order and the first one broken is reported:
 *
 * - `"Characters"`: a character outside the identifier's alphabet, such as a letter where only digits belong, a lower-case letter, or a symbol.
 * - `"Length"`: too few or too many characters once separators are removed.
 * - `"Date"`: the embedded date of birth is not a real calendar date.
 *
 * Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
 * that passes is well formed; it does not prove that the identifier was issued.
 *
 * ## Example
 *
 * ```js
 * import { validate, DanmarkPersonnummer } from "@publicprojects/danmark-personnummer-with-javascript";
 *
 * validate("010180-1234"); // { valid: true }
 * DanmarkPersonnummer.parse("010180-1234").value; // "0101801234"
 * ```
 *
 * This package is the JavaScript twin of the Rust crate `danmark-personnummer`: same rules, same
 * error
 * kinds, same worked examples. The contract is in `spec/index.md`.
 *
 * @packageDocumentation
 */

/**
 * The rule an identifier broke. The kinds are the same in every identifier package of this
 * family, and match the Rust crates' `Error` variants.
 */
export type ErrorKind = "Characters" | "Length" | "Checksum" | "Date" | "Structure";

/** The result of {@link validate}: valid, or invalid with the first rule broken. */
export type ValidationResult =
    | { readonly valid: true }
    | { readonly valid: false; readonly error: ErrorKind };

/**
 * A short lower-case description of each {@link ErrorKind}, the same text as the Rust crate's
 * `Display`. It never contains any part of the input.
 */
export declare const ERROR_MESSAGES: {
    readonly Characters: "characters that cannot appear in this identifier";
    readonly Length: "the wrong number of characters";
    readonly Checksum: "the check digit or check letter does not match";
    readonly Date: "an embedded date that is not a real calendar date";
    readonly Structure: "a structural rule of the scheme is broken";
};

/**
 * Thrown by {@link DanmarkPersonnummer.parse} for a value that {@link validate} rejects. Its `kind` names
 * the rule broken and its `message` is {@link ERROR_MESSAGES}`[kind]`; neither contains any
 * part of the input, so it is safe to log.
 */
export declare class IdentifierError extends Error {
    /** The rule the value broke. */
    readonly kind: ErrorKind;
    /** @param kind - The rule the value broke. */
    constructor(kind: ErrorKind);
}

/**
 * Validates a Personal Identification Number (CPR) (Denmark): `{ valid: true }`, or
 * `{ valid: false, error }` naming the first rule broken.
 *
 * @param value - The identifier as typed or stored, with or without separators.
 * @throws TypeError when `value` is not a string.
 *
 * @example
 * ```ts
 * validate("010180-1234"); // { valid: true }
 * validate("§10180-1234"); // { valid: false, error: "Characters" }
 * ```
 */
export declare function validate(value: string): ValidationResult;

/**
 * True when {@link validate} accepts the identifier.
 *
 * @param value - The identifier as typed or stored.
 * @throws TypeError when `value` is not a string.
 */
export declare function isValid(value: string): boolean;

/**
 * The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
 *
 * @param value - The identifier as typed or stored.
 * @throws TypeError when `value` is not a string.
 *
 * @example
 * ```ts
 * compact("010180-1234"); // "0101801234"
 * ```
 */
export declare function compact(value: string): string;

/**
 * A Personal Identification Number (CPR) (Denmark) that has passed {@link validate}, held in its
 * {@link compact} form. Make one with {@link DanmarkPersonnummer.parse} or {@link DanmarkPersonnummer.tryParse}.
 */
export declare class DanmarkPersonnummer {
    #private;
    private constructor();
    /**
     * Validates the identifier and keeps its {@link compact} form.
     *
     * @throws {@link IdentifierError} naming the first rule broken.
     * @throws TypeError when `value` is not a string.
     */
    static parse(value: string): DanmarkPersonnummer;
    /**
     * Like {@link DanmarkPersonnummer.parse}, but returns `undefined` instead of throwing for an
     * invalid value.
     *
     * @throws TypeError when `value` is not a string.
     */
    static tryParse(value: string): DanmarkPersonnummer | undefined;
    /** The identifier in its {@link compact} form. */
    get value(): string;
    /** True when both hold the same identifier (compared in {@link compact} form). */
    equals(other: unknown): boolean;
    /** The {@link compact} form, without separators. */
    toString(): string;
    /** The {@link compact} form, so `JSON.stringify` writes the identifier as a string. */
    toJSON(): string;
}
