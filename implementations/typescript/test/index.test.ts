import { describe, expect, test } from "vitest";

import { compact, ERROR_MESSAGES, IdentifierError, isValid, validate, DanmarkPersonnummer, type ValidationResult } from "../src/index.js";

/** Every worked example in spec/index.md, with its documented result. */
const WORKED: ReadonlyArray<readonly [string, ValidationResult]> = [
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

describe("@publicprojects/danmark-personnummer-with-typescript", () => {
    test("the documented example is valid, and every constructor agrees with validate", () => {
        expect(validate("010180-1234")).toEqual({ valid: true });
        expect(isValid("010180-1234")).toBe(true);
        const id = DanmarkPersonnummer.parse("010180-1234");
        expect(id.value).toBe(compact("010180-1234"));
        expect(id.value).toBe("0101801234");
        expect(String(id)).toBe(id.value);
        expect(JSON.parse(JSON.stringify(id))).toBe(id.value);
        expect(DanmarkPersonnummer.tryParse("010180-1234")?.equals(id)).toBe(true);
        expect(id.equals(id)).toBe(true);
        expect(id.equals(DanmarkPersonnummer.parse(compact("010180-1234")))).toBe(true);
        expect(id.equals(null)).toBe(false);
        expect(id.equals(undefined)).toBe(false);
        expect(id.equals(id.value)).toBe(false);
        expect(id.equals({})).toBe(false);
    });

    test.each(WORKED)("worked example %j", (value, expected) => {
        expect(validate(value)).toEqual(expected);
        expect(isValid(value)).toBe(expected.valid);
        if (expected.valid) {
            expect(DanmarkPersonnummer.parse(value).value).toBe(compact(value));
        } else {
            expect(() => DanmarkPersonnummer.parse(value)).toThrow(IdentifierError);
            try {
                DanmarkPersonnummer.parse(value);
            } catch (error) {
                expect((error as IdentifierError).kind).toBe(expected.error);
            }
            expect(DanmarkPersonnummer.tryParse(value)).toBeUndefined();
        }
    });

    test("compact is idempotent, and validating a value or its compact form agrees", () => {
        for (const [value] of WORKED) {
            const once = compact(value);
            expect(compact(once)).toBe(once);
            expect(validate(once)).toEqual(validate(value));
        }
    });

    test("validation is total: no string throws", () => {
        const example = [..."010180-1234"];
        for (let i = 0; i < example.length; i++) {
            for (const replacement of ["é", "€", "𝟘", "\u0000", "a", "Z", "-", " "]) {
                const chars = [...example];
                chars[i] = replacement;
                expect(() => validate(chars.join(""))).not.toThrow();
                expect(() => compact(chars.join(""))).not.toThrow();
            }
        }
        for (let i = 0; i + 1 < example.length; i++) {
            for (const replacement of ["é", "ß", "Ñ"]) {
                const chars = [...example];
                chars.splice(i, 2, replacement);
                expect(() => validate(chars.join(""))).not.toThrow();
            }
        }
        for (let n = 0; n < 40; n++) {
            for (const c of ["0", "9", "A", "é", "€", "§"]) {
                expect(() => validate(c.repeat(n))).not.toThrow();
            }
        }
        expect(() => validate("\ud800" + "010180-1234")).not.toThrow();
    });

    test("errors name the rule and never echo the input", () => {
        const result = validate("§10180-1234");
        expect(result).toEqual({ valid: false, error: "Characters" });
        expect(() => DanmarkPersonnummer.parse("§10180-1234")).toThrow(IdentifierError);
        try {
            DanmarkPersonnummer.parse("§10180-1234");
        } catch (error) {
            expect(error).toBeInstanceOf(IdentifierError);
            expect((error as IdentifierError).kind).toBe("Characters");
            expect((error as IdentifierError).message).toBe(ERROR_MESSAGES.Characters);
            expect((error as IdentifierError).message).not.toContain("§");
        }
        expect(DanmarkPersonnummer.tryParse("§10180-1234")).toBeUndefined();
        expect(ERROR_MESSAGES.Checksum).toBe("the check digit or check letter does not match");
        expect(Object.isFrozen(ERROR_MESSAGES)).toBe(true);
    });

    test("a value that is not a string is a programming error", () => {
        expect(() => validate(42 as unknown as string)).toThrow(/^validate:/);
        expect(() => isValid(42 as unknown as string)).toThrow(/^isValid:/);
        expect(() => compact(null as unknown as string)).toThrow(/^compact:/);
        expect(() => DanmarkPersonnummer.parse(undefined as unknown as string)).toThrow(/^DanmarkPersonnummer\.parse:/);
        expect(() => DanmarkPersonnummer.tryParse(undefined as unknown as string)).toThrow(/^DanmarkPersonnummer\.tryParse:/);
    });
});

describe("@publicprojects/danmark-personnummer-with-typescript: scheme-specific cases", () => {
    test("checks seventh digit century matrix", () => {
        expect(validate("290200-4000")).toEqual({ valid: true });
        expect(validate("290200-0000")).toEqual({ valid: false, error: "Date" });
        expect(validate("290258-5000")).toEqual({ valid: false, error: "Date" });
        expect(validate("290240-9000")).toEqual({ valid: true });
    });
});
