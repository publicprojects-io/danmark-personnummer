package io.publicprojects.danmark_personnummer

import io.publicprojects.danmark_personnummer.DanmarkPersonnummer.Companion.compact
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer.Companion.isValid
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer.Companion.parse
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer.Companion.parseOrNull
import io.publicprojects.danmark_personnummer.DanmarkPersonnummer.Companion.validate
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class DanmarkPersonnummerTest {
    /** Every worked example in spec/index.md, with its documented result (null when valid). */
    private val worked: List<Pair<String, ErrorKind?>> = listOf(
            "010180-1234" to null,
            "010105-4234" to null,
            "010160-4234" to null,
            "010105-5234" to null,
            "010160-5234" to null,
            "290200-5234" to null,
            "290259-5234" to ErrorKind.DATE,
            "310280-1234" to ErrorKind.DATE,
            "011380-1234" to ErrorKind.DATE,
            "010180-123" to ErrorKind.LENGTH,
            "010180-123x" to ErrorKind.CHARACTERS,
            "290200-4000" to null,
            "290200-0000" to ErrorKind.DATE,
            "290258-5000" to ErrorKind.DATE,
            "290240-9000" to null,
            "\u00a710180-1234" to ErrorKind.CHARACTERS,
    )

    /** Asserts the result of validate for one value; a null expected kind means valid. */
    private fun expect(value: String, expected: ErrorKind?) {
        assertEquals(expected, validate(value), value)
    }

    @Test
    fun exampleIsValidAndEveryConstructorAgrees() {
        expect("010180-1234", null)
        assertTrue(isValid("010180-1234"))
        val id = parse("010180-1234")
        assertEquals(compact("010180-1234"), id.value)
        assertEquals("0101801234", id.value)
        assertEquals(id.value, id.toString())
        assertEquals(id, parseOrNull("010180-1234"))
        assertEquals(id.hashCode(), assertNotNull(parseOrNull("010180-1234")).hashCode())
        assertEquals(0, id.compareTo(parse("010180-1234")))
    }

    @Test
    fun workedExamples() {
        for ((value, expected) in worked) {
            expect(value, expected)
            assertEquals(expected == null, isValid(value), value)
            if (expected == null) {
                assertEquals(compact(value), parse(value).value, value)
            } else {
                val thrown = assertFailsWith<IdentifierException>(value) { parse(value) }
                assertEquals(expected, thrown.kind, value)
                assertNull(parseOrNull(value), value)
            }
        }
    }

    @Test
    fun compactIsIdempotent() {
        for ((value, expected) in worked) {
            val once = compact(value)
            assertEquals(once, compact(once), value)
            expect(once, expected)
        }
    }

    @Test
    fun validationIsTotal() {
        val chars = "010180-1234".codePoints().toArray().map { String(Character.toChars(it)) }
        for (i in chars.indices) {
            for (replacement in listOf("\u00e9", "\u20ac", "\ud835\udfd8", "\u0000", "a", "Z", "-", " ")) {
                val value = chars.toMutableList().also { it[i] = replacement }.joinToString("")
                validate(value)
                compact(value)
            }
        }
        for (i in 0 until chars.size - 1) {
            for (replacement in listOf("\u00e9", "\u00df", "\u00d1", "\ud835\udfd8")) {
                val value = chars.subList(0, i).joinToString("") + replacement +
                    chars.subList(i + 2, chars.size).joinToString("")
                validate(value)
            }
        }
        for (n in 0 until 40) {
            for (c in listOf("0", "9", "A", "\u00e9", "\u20ac", "\u00a7")) {
                validate(c.repeat(n))
            }
        }
    }

    @Test
    fun errorsNameTheRuleAndNeverEchoTheInput() {
        expect("\u00a710180-1234", ErrorKind.CHARACTERS)
        val thrown = assertFailsWith<IdentifierException> { parse("\u00a710180-1234") }
        assertEquals(ErrorKind.CHARACTERS, thrown.kind)
        assertEquals(ErrorKind.CHARACTERS.description, thrown.message)
        assertFalse(assertNotNull(thrown.message).contains("\u00a7"))
        assertEquals("the check digit or check letter does not match", ErrorKind.CHECKSUM.description)
        assertEquals(
            listOf(ErrorKind.CHARACTERS, ErrorKind.LENGTH, ErrorKind.CHECKSUM, ErrorKind.DATE, ErrorKind.STRUCTURE),
            ErrorKind.entries.toList(),
        )
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    @Test
    fun checksSeventhDigitCenturyMatrix() {
        expect("290200-4000", null)
        expect("290200-0000", ErrorKind.DATE)
        expect("290258-5000", ErrorKind.DATE)
        expect("290240-9000", null)
    }
}
