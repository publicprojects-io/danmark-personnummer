// The README's code examples, run as tests so that the README cannot drift from the code.
// Generated from the same snippets as the README.
package io.publicprojects.danmark_personnummer

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull
import kotlin.test.assertTrue

class ReadmeTest {
    /** README: 1. Validate what the user typed */
    @Test
    fun tutorial1() {
        val typed = "010180-1234"
        if (DanmarkPersonnummer.validate(typed) == null) {
            // Accept the value.
        }
        assertTrue(DanmarkPersonnummer.isValid(typed))
    }

    /** README: 2. Tell the user what is wrong */
    @Test
    fun tutorial2() {
        fun message(error: ErrorKind): String = when (error) {
            ErrorKind.CHARACTERS -> "This number contains characters that are not allowed."
            ErrorKind.LENGTH -> "This number has the wrong number of characters."
            ErrorKind.CHECKSUM -> "This number looks mistyped: its check digit does not match."
            ErrorKind.DATE -> "The date of birth in this number is not a real date."
            ErrorKind.STRUCTURE -> "This number does not follow the issuing rules."
        }

        val error = DanmarkPersonnummer.validate("\u00a710180-1234")
        assertEquals("This number contains characters that are not allowed.", error?.let { message(it) })
    }

    /** README: 3. Keep the validated value */
    @Test
    fun tutorial3() {
        val id = DanmarkPersonnummer.parse("010180-1234")
        assertEquals("0101801234", id.value)
        assertEquals("stored 10 characters", "stored ${id.value.length} characters")
    }

    /** README: 4. Normalize before storing */
    @Test
    fun tutorial4() {
        assertEquals("0101801234", DanmarkPersonnummer.compact("010180-1234"))
    }

    /** README: 5. Check many values at once */
    @Test
    fun tutorial5() {
        val inputs = listOf("010180-1234", "\u00a710180-1234", "")
        val accepted = inputs.filter { DanmarkPersonnummer.isValid(it) }
        assertEquals(listOf("010180-1234"), accepted)

        val problems = inputs.mapNotNull { DanmarkPersonnummer.validate(it) }
        assertEquals(2, problems.size)
    }

    /** README: 6. Catch an invalid value */
    @Test
    fun tutorial6() {
        val thrown = assertFailsWith<IdentifierException> { DanmarkPersonnummer.parse("\u00a710180-1234") }
        assertEquals(ErrorKind.CHARACTERS, thrown.kind)
        assertNull(DanmarkPersonnummer.parseOrNull("\u00a710180-1234"))
    }
}
