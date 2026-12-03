// The README's code examples, run as tests so that the README cannot drift from the code.
// Generated from the same snippets as the README.
package io.publicprojects.danmark_personnummer;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class DanmarkPersonnummerReadmeTest {
    /** README: 1. Validate what the user typed */
    @Test
    void tutorial1() {
        String typed = "010180-1234";
        if (DanmarkPersonnummer.validate(typed).isEmpty()) {
            // Accept the value.
        }
        assertTrue(DanmarkPersonnummer.isValid(typed));
    }

    /** README: 2. Tell the user what is wrong */
    @Test
    void tutorial2() {
        java.util.function.Function<ErrorKind, String> message = error -> switch (error) {
                case CHARACTERS -> "This number contains characters that are not allowed.";
                case LENGTH -> "This number has the wrong number of characters.";
                case CHECKSUM -> "This number looks mistyped: its check digit does not match.";
                case DATE -> "The date of birth in this number is not a real date.";
                case STRUCTURE -> "This number does not follow the issuing rules.";
        };

        Optional<ErrorKind> error = DanmarkPersonnummer.validate("\u00a710180-1234");
        assertEquals("This number contains characters that are not allowed.", error.map(message).orElse(""));
    }

    /** README: 3. Keep the validated value */
    @Test
    void tutorial3() {
        DanmarkPersonnummer id = DanmarkPersonnummer.parse("010180-1234");
        assertEquals("0101801234", id.value());
        assertEquals("stored 10 characters", "stored " + id.value().length() + " characters");
    }

    /** README: 4. Normalize before storing */
    @Test
    void tutorial4() {
        assertEquals("0101801234", DanmarkPersonnummer.compact("010180-1234"));
    }

    /** README: 5. Check many values at once */
    @Test
    void tutorial5() {
        List<String> inputs = List.of("010180-1234", "\u00a710180-1234", "");
        List<String> accepted = inputs.stream().filter(DanmarkPersonnummer::isValid).toList();
        assertEquals(List.of("010180-1234"), accepted);

        long problems = inputs.stream().map(DanmarkPersonnummer::validate).filter(Optional::isPresent).count();
        assertEquals(2, problems);
    }

    /** README: 6. Catch an invalid value */
    @Test
    void tutorial6() {
        IdentifierException thrown = assertThrows(IdentifierException.class, () -> DanmarkPersonnummer.parse("\u00a710180-1234"));
        assertEquals(ErrorKind.CHARACTERS, thrown.kind());
        assertTrue(DanmarkPersonnummer.tryParse("\u00a710180-1234").isEmpty());
    }
}
