// The README's code examples, run as tests so that the README cannot drift from the code.
// Generated from the same snippets as the README.
using System.Linq;
using Xunit;

namespace PublicProjects.Tests;

public class DanmarkPersonnummerReadmeTests
{
    /// <summary>README: 1. Validate what the user typed</summary>
    [Fact]
    public void Tutorial1()
    {
        var typed = "010180-1234";
        if (DanmarkPersonnummer.Validate(typed) is null)
        {
            // Accept the value.
        }
        Assert.True(DanmarkPersonnummer.IsValid(typed));
    }

    /// <summary>README: 2. Tell the user what is wrong</summary>
    [Fact]
    public void Tutorial2()
    {
        static string Message(DanmarkPersonnummerError error) => error switch
        {
                DanmarkPersonnummerError.Characters => "This number contains characters that are not allowed.",
                DanmarkPersonnummerError.Length => "This number has the wrong number of characters.",
                DanmarkPersonnummerError.Checksum => "This number looks mistyped: its check digit does not match.",
                DanmarkPersonnummerError.Date => "The date of birth in this number is not a real date.",
                DanmarkPersonnummerError.Structure => "This number does not follow the issuing rules.",
            _ => "This number is not valid.",
        };

        var error = DanmarkPersonnummer.Validate("\u00a710180-1234");
        Assert.Equal("This number contains characters that are not allowed.", error is { } e ? Message(e) : "");
    }

    /// <summary>README: 3. Keep the validated value</summary>
    [Fact]
    public void Tutorial3()
    {
        static string Record(DanmarkPersonnummer id) => $"stored {id.Value.Length} characters";

        var id = DanmarkPersonnummer.Parse("010180-1234");
        Assert.Equal("0101801234", id.Value);
        Assert.Equal("stored 10 characters", Record(id));
    }

    /// <summary>README: 4. Normalize before storing</summary>
    [Fact]
    public void Tutorial4()
    {
        Assert.Equal("0101801234", DanmarkPersonnummer.Compact("010180-1234"));
    }

    /// <summary>README: 5. Check many values at once</summary>
    [Fact]
    public void Tutorial5()
    {
        string[] inputs = ["010180-1234", "\u00a710180-1234", ""];
        var accepted = inputs.Where(DanmarkPersonnummer.IsValid).ToArray();
        Assert.Equal(new[] { "010180-1234" }, accepted);

        var problems = inputs.Select(DanmarkPersonnummer.Validate).Where(error => error is not null).ToArray();
        Assert.Equal(2, problems.Length);
    }

    /// <summary>README: 6. Catch an invalid value</summary>
    [Fact]
    public void Tutorial6()
    {
        var thrown = Assert.Throws<DanmarkPersonnummerException>(() => DanmarkPersonnummer.Parse("\u00a710180-1234"));
        Assert.Equal(DanmarkPersonnummerError.Characters, thrown.Error);
        Assert.False(DanmarkPersonnummer.TryParse("\u00a710180-1234", out _));
    }
}
