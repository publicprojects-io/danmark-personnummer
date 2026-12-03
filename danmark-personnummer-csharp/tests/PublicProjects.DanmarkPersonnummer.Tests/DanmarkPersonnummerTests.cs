using System;
using System.Linq;
using Xunit;
using E = PublicProjects.DanmarkPersonnummerError;
using Id = PublicProjects.DanmarkPersonnummer;

namespace PublicProjects.Tests;

public class DanmarkPersonnummerTests
{
    /// <summary>Every worked example in spec/index.md, with its documented result.</summary>
    public static readonly TheoryData<string, E?> Worked = new()
    {
        { "010180-1234", null },
        { "010105-4234", null },
        { "010160-4234", null },
        { "010105-5234", null },
        { "010160-5234", null },
        { "290200-5234", null },
        { "290259-5234", E.Date },
        { "310280-1234", E.Date },
        { "011380-1234", E.Date },
        { "010180-123", E.Length },
        { "010180-123x", E.Characters },
        { "290200-4000", null },
        { "290200-0000", E.Date },
        { "290258-5000", E.Date },
        { "290240-9000", null },
        { "\u00a710180-1234", E.Characters },
    };

    /// <summary>The documented example is valid, and every constructor agrees with Validate.</summary>
    [Fact]
    public void ExampleIsValid()
    {
        Assert.Null(Id.Validate("010180-1234"));
        Assert.True(Id.IsValid("010180-1234"));
        var id = Id.Parse("010180-1234");
        Assert.Equal(Id.Compact("010180-1234"), id.Value);
        Assert.Equal("0101801234", id.Value);
        Assert.Equal(id.Value, id.ToString());
        Assert.True(Id.TryParse("010180-1234", out var parsed));
        Assert.Equal(id, parsed);
        Assert.True(id == parsed);
        Assert.Equal(id.GetHashCode(), parsed.GetHashCode());
    }

    /// <summary>Every worked example in the spec gives the documented result.</summary>
    [Theory]
    [MemberData(nameof(Worked))]
    public void WorkedExamples(string value, E? expected)
    {
        Assert.Equal(expected, Id.Validate(value));
        Assert.Equal(expected is null, Id.IsValid(value));
        if (expected is { } error)
        {
            var thrown = Assert.Throws<DanmarkPersonnummerException>(() => Id.Parse(value));
            Assert.Equal(error, thrown.Error);
            Assert.False(Id.TryParse(value, out _));
        }
        else
        {
            Assert.Equal(Id.Compact(value), Id.Parse(value).Value);
        }
    }

    /// <summary>Compact is idempotent, and validating a value or its compact form agrees.</summary>
    [Theory]
    [MemberData(nameof(Worked))]
    public void CompactIsIdempotent(string value, E? expected)
    {
        var once = Id.Compact(value);
        Assert.Equal(once, Id.Compact(once));
        Assert.Equal(expected, Id.Validate(once));
    }

    /// <summary>Validation is total: no string throws, and null is rejected clearly.</summary>
    [Fact]
    public void NeverThrows()
    {
        var example = "010180-1234";
        var chars = example.EnumerateRunes().Select(r => r.ToString()).ToArray();
        for (var i = 0; i < chars.Length; i++)
        {
            foreach (var replacement in new[] { "\u00e9", "\u20ac", "\ud835\udfd8", "\u0000", "a", "Z", "-", " " })
            {
                var copy = (string[])chars.Clone();
                copy[i] = replacement;
                var value = string.Concat(copy);
                _ = Id.Validate(value);
                _ = Id.Compact(value);
            }
        }
        for (var i = 0; i + 1 < chars.Length; i++)
        {
            foreach (var replacement in new[] { "\u00e9", "\u00df", "\u00d1", "\ud835\udfd8" })
            {
                var value = string.Concat(chars[..i]) + replacement + string.Concat(chars[(i + 2)..]);
                _ = Id.Validate(value);
            }
        }
        for (var n = 0; n < 40; n++)
        {
            foreach (var c in new[] { "0", "9", "A", "\u00e9", "\u20ac", "\u00a7" })
            {
                _ = Id.Validate(string.Concat(Enumerable.Repeat(c, n)));
            }
        }
        Assert.Throws<ArgumentNullException>(() => Id.Validate(null!));
        Assert.Throws<ArgumentNullException>(() => Id.Compact(null!));
        Assert.Throws<ArgumentNullException>(() => Id.Parse(null!));
        Assert.False(Id.IsValid(null));
        Assert.False(Id.TryParse(null, out _));
    }

    /// <summary>Errors name the rule and never echo the input.</summary>
    [Fact]
    public void ErrorsDoNotEchoInput()
    {
        Assert.Equal(E.Characters, Id.Validate("\u00a710180-1234"));
        var thrown = Assert.Throws<DanmarkPersonnummerException>(() => Id.Parse("\u00a710180-1234"));
        Assert.Equal(E.Characters, thrown.Error);
        Assert.Equal(Id.Describe(E.Characters), thrown.Message);
        Assert.DoesNotContain("\u00a7", thrown.Message, StringComparison.Ordinal);
        Assert.Equal("the check digit or check letter does not match", Id.Describe(E.Checksum));
        Assert.Equal(new[] { E.Characters, E.Length, E.Checksum, E.Date, E.Structure }, Enum.GetValues<E>());
    }

    // Scheme-specific cases, ported from the Rust crate's tests.

    /// <summary>Checks seventh digit century matrix.</summary>
    [Fact]
    public void ChecksSeventhDigitCenturyMatrix()
    {
        Assert.Null(Id.Validate("290200-4000"));
        Assert.Equal(E.Date, Id.Validate("290200-0000"));
        Assert.Equal(E.Date, Id.Validate("290258-5000"));
        Assert.Null(Id.Validate("290240-9000"));
    }
}
