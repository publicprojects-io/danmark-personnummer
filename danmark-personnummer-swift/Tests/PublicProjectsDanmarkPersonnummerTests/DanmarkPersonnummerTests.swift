import Foundation
import XCTest
import PublicProjectsDanmarkPersonnummer

final class DanmarkPersonnummerTests: XCTestCase {
    /// Every worked example in spec/index.md, with its documented result (nil when valid).
    let worked: [(String, ErrorKind?)] = [
        ("010180-1234", nil),
        ("010105-4234", nil),
        ("010160-4234", nil),
        ("010105-5234", nil),
        ("010160-5234", nil),
        ("290200-5234", nil),
        ("290259-5234", .date),
        ("310280-1234", .date),
        ("011380-1234", .date),
        ("010180-123", .length),
        ("010180-123x", .characters),
        ("290200-4000", nil),
        ("290200-0000", .date),
        ("290258-5000", .date),
        ("290240-9000", nil),
        ("§10180-1234", .characters),
    ]

    /// Asserts the result of `validate` for one value; nil means valid.
    func expect(_ value: String, _ want: ErrorKind?, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(DanmarkPersonnummer.validate(value), want, "validate(\(value.debugDescription))", file: file, line: line)
    }

    /// Asserts that two strings have the same UTF-8 bytes (String == would allow canonical
    /// equivalents).
    func sameBytes(_ a: String, _ b: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(Array(a.utf8), Array(b.utf8), "\(a.debugDescription) != \(b.debugDescription)", file: file, line: line)
    }

    func testExampleIsValidAndEveryConstructorAgrees() throws {
        expect("010180-1234", nil)
        XCTAssertTrue(DanmarkPersonnummer.isValid("010180-1234"))
        let id = try DanmarkPersonnummer.parse("010180-1234")
        sameBytes(id.value, DanmarkPersonnummer.compact("010180-1234"))
        sameBytes(id.value, "0101801234")
        sameBytes(id.description, id.value)
        XCTAssertEqual(DanmarkPersonnummer("010180-1234"), id)
        XCTAssertEqual(DanmarkPersonnummer(id.description), id)
        XCTAssertEqual(try DanmarkPersonnummer.parse(DanmarkPersonnummer.compact("010180-1234")), id, "two spellings of one identifier differ")
        XCTAssertEqual(Set([id, try DanmarkPersonnummer.parse(DanmarkPersonnummer.compact("010180-1234"))]).count, 1)
        XCTAssertFalse(id < id)
        let data = try JSONEncoder().encode([id])
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        XCTAssertEqual(String(decoding: try encoder.encode([id]), as: UTF8.self), "[\"0101801234\"]")
        XCTAssertEqual(try JSONDecoder().decode([DanmarkPersonnummer].self, from: data), [id])
        XCTAssertThrowsError(try JSONDecoder().decode([DanmarkPersonnummer].self, from: Data("[\"§10180-1234\"]".utf8)))
    }

    func testWorkedExamples() {
        for (value, want) in worked {
            expect(value, want)
            XCTAssertEqual(DanmarkPersonnummer.isValid(value), want == nil, "isValid(\(value.debugDescription)) disagrees with validate")
            XCTAssertEqual(DanmarkPersonnummer(value) == nil, want != nil)
            do {
                let id = try DanmarkPersonnummer.parse(value)
                XCTAssertNil(want, "parse(\(value.debugDescription)) accepted")
                sameBytes(id.value, DanmarkPersonnummer.compact(value))
            } catch {
                XCTAssertEqual(error as? ErrorKind, want, "parse(\(value.debugDescription)) threw \(error)")
            }
        }
    }

    func testCompactIsIdempotent() {
        for (value, want) in worked {
            let once = DanmarkPersonnummer.compact(value)
            sameBytes(DanmarkPersonnummer.compact(once), once)
            expect(once, want)
        }
    }

    func testValidationIsTotal() {
        let scalars = Array("010180-1234".unicodeScalars)
        let replacements: [Unicode.Scalar] = ["é", "€", "𝟘", "\u{0}", "a", "Z", "-", " ", "\u{301}"]
        for i in scalars.indices {
            for r in replacements {
                var copied = scalars
                copied[i] = r
                let value = String(String.UnicodeScalarView(copied))
                _ = DanmarkPersonnummer.validate(value)
                _ = DanmarkPersonnummer.compact(value)
                _ = DanmarkPersonnummer(value)
            }
        }
        for i in 0..<max(scalars.count - 1, 0) {
            for r in ["é", "ß", "Ñ", "𝟘", "e\u{301}", "🇬🇧"] {
                let value = String(String.UnicodeScalarView(scalars[..<i])) + r + String(String.UnicodeScalarView(scalars[(i + 2)...]))
                _ = DanmarkPersonnummer.validate(value)
            }
        }
        for n in 0..<40 {
            for c in ["0", "9", "A", "é", "€", "§"] {
                _ = DanmarkPersonnummer.validate(String(repeating: c, count: n))
            }
        }
        // Swift strings are always valid Unicode; decoding invalid UTF-8 gives U+FFFD.
        _ = DanmarkPersonnummer.validate(String(decoding: [0xFF, 0xFE], as: UTF8.self))
    }

    func testErrorsNameTheRuleAndNeverEchoTheInput() {
        let error = DanmarkPersonnummer.validate("§10180-1234")
        XCTAssertEqual(error, .characters)
        XCTAssertEqual(error?.description, "characters that cannot appear in this identifier")
        XCTAssertFalse(String(describing: error).contains("§"))
        XCTAssertEqual(ErrorKind.checksum.description, "the check digit or check letter does not match")
        XCTAssertEqual(ErrorKind.allCases.map(\.rawValue), ["Characters", "Length", "Checksum", "Date", "Structure"])
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    func testChecksSeventhDigitCenturyMatrix() {
        expect("290200-4000", nil)
        expect("290200-0000", .date)
        expect("290258-5000", .date)
        expect("290240-9000", nil)
    }
}
