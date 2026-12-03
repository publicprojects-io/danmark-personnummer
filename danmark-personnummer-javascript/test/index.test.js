import assert from "node:assert/strict";
import { describe, test } from "node:test";

import { compact, DanmarkPersonnummer, ERROR_MESSAGES, IdentifierError, isValid, validate } from "../src/index.js";

/** @typedef {import("../src/index.js").ValidationResult} ValidationResult */

/**
 * Every worked example in spec/index.md, with its documented result.
 *
 * @type {ReadonlyArray<readonly [string, ValidationResult]>}
 */
const WORKED = [
    ["010180-1234", { valid: true }],
    ["010105-4234", { valid: true }],
    ["010160-4234", { valid: true }],
    ["010105-5234", { valid: true }],
    ["010160-5234", { valid: true }],
    ["290200-5234", { valid: true }],
    ["290259-5234", { valid: false, error: "Date" }],
    ["310280-1234", { valid: false, error: "Date" }],
    ["011380-1234", { valid: false, error: "Date" }],
    ["010180-123", { valid: false, error: "Length" }],
    ["010180-123x", { valid: false, error: "Characters" }],
    ["290200-4000", { valid: true }],
    ["290200-0000", { valid: false, error: "Date" }],
    ["290258-5000", { valid: false, error: "Date" }],
    ["290240-9000", { valid: true }],
    ["§10180-1234", { valid: false, error: "Characters" }],
];

describe("@publicprojects/danmark-personnummer-with-javascript", () => {
    test("the documented example is valid, and every constructor agrees with validate", () => {
        assert.deepEqual(validate("010180-1234"), { valid: true });
        assert.equal(isValid("010180-1234"), true);
        const id = DanmarkPersonnummer.parse("010180-1234");
        assert.equal(id.value, compact("010180-1234"));
        assert.equal(id.value, "0101801234");
        assert.equal(String(id), id.value);
        assert.equal(JSON.parse(JSON.stringify(id)), id.value);
        assert.equal(DanmarkPersonnummer.tryParse("010180-1234")?.equals(id), true);
        assert.equal(DanmarkPersonnummer.parse(compact("010180-1234")).equals(id), true);
        assert.equal(id.equals(null), false);
        assert.equal(id.equals(undefined), false);
        assert.equal(id.equals(id.value), false);
        assert.equal(id.equals({}), false);
    });

    for (const [value, expected] of WORKED) {
        test(`worked example ${JSON.stringify(value)}`, () => {
            assert.deepEqual(validate(value), expected);
            assert.equal(isValid(value), expected.valid);
            if (expected.valid) {
                assert.equal(DanmarkPersonnummer.parse(value).value, compact(value));
            } else {
                assert.throws(() => DanmarkPersonnummer.parse(value), { name: "IdentifierError", kind: expected.error });
                assert.equal(DanmarkPersonnummer.tryParse(value), undefined);
            }
        });
    }

    test("compact is idempotent, and validating a value or its compact form agrees", () => {
        for (const [value] of WORKED) {
            const once = compact(value);
            assert.equal(compact(once), once);
            assert.deepEqual(validate(once), validate(value));
        }
    });

    test("validation is total: no string throws", () => {
        const example = [..."010180-1234"];
        for (let i = 0; i < example.length; i++) {
            for (const replacement of ["é", "€", "𝟘", "\u0000", "a", "Z", "-", " "]) {
                const chars = [...example];
                chars[i] = replacement;
                assert.doesNotThrow(() => validate(chars.join("")));
                assert.doesNotThrow(() => compact(chars.join("")));
            }
        }
        for (let i = 0; i + 1 < example.length; i++) {
            for (const replacement of ["é", "ß", "Ñ", "𝟘"]) {
                const chars = [...example];
                chars.splice(i, 2, replacement);
                assert.doesNotThrow(() => validate(chars.join("")));
            }
        }
        for (let n = 0; n < 40; n++) {
            for (const c of ["0", "9", "A", "é", "€", "§"]) {
                assert.doesNotThrow(() => validate(c.repeat(n)));
            }
        }
        // A lone surrogate is a JavaScript string too.
        assert.doesNotThrow(() => validate("\ud800" + "010180-1234"));
    });

    test("errors name the rule and never echo the input", () => {
        assert.deepEqual(validate("§10180-1234"), { valid: false, error: "Characters" });
        assert.throws(() => DanmarkPersonnummer.parse("§10180-1234"), IdentifierError);
        try {
            DanmarkPersonnummer.parse("§10180-1234");
            assert.fail("expected an IdentifierError");
        } catch (error) {
            assert.ok(error instanceof IdentifierError);
            assert.equal(error.kind, "Characters");
            assert.equal(error.message, ERROR_MESSAGES.Characters);
            assert.equal(error.message.includes("§"), false);
        }
        assert.equal(DanmarkPersonnummer.tryParse("§10180-1234"), undefined);
        assert.equal(ERROR_MESSAGES.Checksum, "the check digit or check letter does not match");
        assert.equal(Object.isFrozen(ERROR_MESSAGES), true);
    });

    test("a value that is not a string is a programming error", () => {
        // @ts-expect-error: a number is not a string.
        assert.throws(() => validate(42), { name: "TypeError", message: /^validate:/ });
        // @ts-expect-error: a number is not a string.
        assert.throws(() => isValid(42), { name: "TypeError", message: /^isValid:/ });
        // @ts-expect-error: null is not a string.
        assert.throws(() => compact(null), { name: "TypeError", message: /^compact:/ });
        // @ts-expect-error: undefined is not a string.
        assert.throws(() => DanmarkPersonnummer.parse(undefined), { name: "TypeError", message: /^DanmarkPersonnummer\.parse:/ });
        // @ts-expect-error: undefined is not a string.
        assert.throws(() => DanmarkPersonnummer.tryParse(undefined), { name: "TypeError", message: /^DanmarkPersonnummer\.tryParse:/ });
    });

    test("the constructor is private", () => {
        // @ts-expect-error: the constructor is private.
        assert.throws(() => new DanmarkPersonnummer(Symbol("DanmarkPersonnummer"), "010180-1234"), TypeError);
    });
});

describe("@publicprojects/danmark-personnummer-with-javascript: scheme-specific cases", () => {
    test("checks seventh digit century matrix", () => {
        assert.deepEqual(validate("290200-4000"), { valid: true });
        assert.deepEqual(validate("290200-0000"), { valid: false, error: "Date" });
        assert.deepEqual(validate("290258-5000"), { valid: false, error: "Date" });
        assert.deepEqual(validate("290240-9000"), { valid: true });
    });
});
