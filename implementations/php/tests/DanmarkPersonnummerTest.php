<?php

declare(strict_types=1);

namespace PublicProjects\DanmarkPersonnummer\Tests;

use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;
use PublicProjects\DanmarkPersonnummer\ErrorKind;
use PublicProjects\DanmarkPersonnummer\IdentifierException;
use PublicProjects\DanmarkPersonnummer\DanmarkPersonnummer;

final class DanmarkPersonnummerTest extends TestCase
{
    /**
     * Every worked example in spec/index.md, with its documented result (null when valid).
     *
     * @return list<array{string, ?ErrorKind}>
     */
    public static function worked(): array
    {
        return [
            ['010180-1234', null],
            ['010105-4234', null],
            ['010160-4234', null],
            ['010105-5234', null],
            ['010160-5234', null],
            ['290200-5234', null],
            ['290259-5234', ErrorKind::Date],
            ['310280-1234', ErrorKind::Date],
            ['011380-1234', ErrorKind::Date],
            ['010180-123', ErrorKind::Length],
            ['010180-123x', ErrorKind::Characters],
            ['290200-4000', null],
            ['290200-0000', ErrorKind::Date],
            ['290258-5000', ErrorKind::Date],
            ['290240-9000', null],
            ['§10180-1234', ErrorKind::Characters],
        ];
    }

    /**
     * Asserts the result of validate for one value; a null expected kind means valid.
     */
    private function expect(string $value, ?ErrorKind $expected): void
    {
        self::assertSame($expected, DanmarkPersonnummer::validate($value), $value);
    }

    public function testExampleIsValidAndEveryConstructorAgrees(): void
    {
        $this->expect('010180-1234', null);
        self::assertTrue(DanmarkPersonnummer::isValid('010180-1234'));
        $id = DanmarkPersonnummer::parse('010180-1234');
        self::assertSame(DanmarkPersonnummer::compact('010180-1234'), $id->value());
        self::assertSame('0101801234', $id->value());
        self::assertSame($id->value(), (string) $id);
        $again = DanmarkPersonnummer::tryParse('010180-1234');
        self::assertNotNull($again);
        self::assertTrue($id->equals($again));
        self::assertTrue($id->equals(DanmarkPersonnummer::parse(DanmarkPersonnummer::compact('010180-1234'))));
        self::assertFalse($id->equals($id->value()));
        self::assertSame('"0101801234"', json_encode($id, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }

    #[DataProvider('worked')]
    public function testWorkedExamples(string $value, ?ErrorKind $expected): void
    {
        $this->expect($value, $expected);
        self::assertSame($expected === null, DanmarkPersonnummer::isValid($value));
        if ($expected === null) {
            self::assertSame(DanmarkPersonnummer::compact($value), DanmarkPersonnummer::parse($value)->value());
        } else {
            try {
                DanmarkPersonnummer::parse($value);
                self::fail('parse accepted an invalid value');
            } catch (IdentifierException $e) {
                self::assertSame($expected, $e->kind());
            }
            self::assertNull(DanmarkPersonnummer::tryParse($value));
        }
    }

    #[DataProvider('worked')]
    public function testCompactIsIdempotent(string $value, ?ErrorKind $expected): void
    {
        $once = DanmarkPersonnummer::compact($value);
        self::assertSame($once, DanmarkPersonnummer::compact($once));
        $this->expect($once, $expected);
    }

    public function testValidationIsTotal(): void
    {
        $chars = preg_split('//u', '010180-1234', -1, PREG_SPLIT_NO_EMPTY);
        self::assertIsArray($chars);
        $n = count($chars);
        $values = [];
        for ($i = 0; $i < $n; $i++) {
            foreach (['é', '€', '𝟘', "\0", 'a', 'Z', '-', ' '] as $replacement) {
                $copy = $chars;
                $copy[$i] = $replacement;
                $values[] = implode('', $copy);
            }
        }
        for ($i = 0; $i + 1 < $n; $i++) {
            foreach (['é', 'ß', 'Ñ', '𝟘'] as $replacement) {
                $values[] = implode('', array_slice($chars, 0, $i)) . $replacement . implode('', array_slice($chars, $i + 2));
            }
        }
        for ($k = 0; $k < 40; $k++) {
            foreach (['0', '9', 'A', 'é', '€', '§'] as $c) {
                $values[] = str_repeat($c, $k);
            }
        }
        // Invalid UTF-8 is a PHP string too.
        $values[] = "\xff\xfe";
        foreach ($values as $value) {
            $result = DanmarkPersonnummer::validate($value);
            self::assertSame($result === null, DanmarkPersonnummer::isValid($value));
            $once = DanmarkPersonnummer::compact($value);
            self::assertSame($once, DanmarkPersonnummer::compact($once));
            self::assertSame($result, DanmarkPersonnummer::validate($once));
        }
    }

    public function testErrorsNameTheRuleAndNeverEchoTheInput(): void
    {
        $this->expect('§10180-1234', ErrorKind::Characters);
        try {
            DanmarkPersonnummer::parse('§10180-1234');
            self::fail('parse accepted an invalid value');
        } catch (IdentifierException $e) {
            self::assertSame(ErrorKind::Characters, $e->kind());
            self::assertSame(ErrorKind::Characters->description(), $e->getMessage());
            self::assertStringNotContainsString('§', $e->getMessage());
        }
        self::assertSame('the check digit or check letter does not match', ErrorKind::Checksum->description());
        self::assertSame(
            [ErrorKind::Characters, ErrorKind::Length, ErrorKind::Checksum, ErrorKind::Date, ErrorKind::Structure],
            ErrorKind::cases(),
        );
        foreach (ErrorKind::cases() as $kind) {
            self::assertSame($kind->name, $kind->value);
        }
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    public function testChecksSeventhDigitCenturyMatrix(): void
    {
        $this->expect('290200-4000', null);
        $this->expect('290200-0000', ErrorKind::Date);
        $this->expect('290258-5000', ErrorKind::Date);
        $this->expect('290240-9000', null);
    }
}
