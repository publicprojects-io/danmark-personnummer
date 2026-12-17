defmodule PublicProjects.DanmarkPersonnummerTest do
  use ExUnit.Case, async: true

  import PublicProjects.DanmarkPersonnummer
  alias PublicProjects.DanmarkPersonnummer

  doctest DanmarkPersonnummer

  # The README's examples, run as doctests so that the README cannot drift from the code.
  doctest_file(Path.expand("../README.md", __DIR__))

  # Every worked example in spec/index.md, with its documented result.
  @worked [
    {"010180-1234", :ok},
    {"010105-4234", :ok},
    {"010160-4234", :ok},
    {"010105-5234", :ok},
    {"010160-5234", :ok},
    {"290200-5234", :ok},
    {"290259-5234", :date},
    {"310280-1234", :date},
    {"011380-1234", :date},
    {"010180-123", :length},
    {"010180-123x", :characters},
    {"290200-4000", :ok},
    {"290200-0000", :date},
    {"290258-5000", :date},
    {"290240-9000", :ok},
    {"§10180-1234", :characters}
  ]

  # Asserts the result of validate/1 for one value; :ok means valid, otherwise the kind.
  defp expect(value, :ok), do: assert(validate(value) == :ok)
  defp expect(value, kind), do: assert(validate(value) == {:error, kind})

  test "example is valid and every constructor agrees" do
    expect("010180-1234", :ok)
    assert valid?("010180-1234")
    assert {:ok, id} = parse("010180-1234")
    assert to_string(id) == compact("010180-1234")
    assert to_string(id) == "0101801234"
    assert "#{id}" == "0101801234"
    assert parse(compact("010180-1234")) == {:ok, id}
    assert parse!("010180-1234") == id
  end

  test "worked examples" do
    for {value, want} <- @worked do
      expect(value, want)
      assert valid?(value) == (want == :ok)

      case want do
        :ok -> assert parse(value) == {:ok, %DanmarkPersonnummer{value: compact(value)}}
        kind -> assert parse(value) == {:error, kind}
      end
    end
  end

  test "compact is idempotent" do
    for {value, want} <- @worked do
      once = compact(value)
      assert compact(once) == once
      expect(once, want)
    end
  end

  test "validation is total" do
    chars = String.codepoints("010180-1234")

    for i <- 0..(length(chars) - 1), r <- ["é", "€", "𝟘", <<0>>, "a", "Z", "-", " "] do
      value = chars |> List.replace_at(i, r) |> Enum.join()
      assert validate(value) == :ok or match?({:error, _}, validate(value))
      assert is_binary(compact(value))
    end

    for i <- 0..(length(chars) - 2)//1, r <- ["é", "ß", "Ñ", "𝟘"] do
      value = Enum.join(Enum.take(chars, i)) <> r <> Enum.join(Enum.drop(chars, i + 2))
      assert validate(value) == :ok or match?({:error, _}, validate(value))
    end

    for n <- 0..39, c <- ["0", "9", "A", "é", "€", "§"] do
      value = String.duplicate(c, n)
      assert validate(value) == :ok or match?({:error, _}, validate(value))
    end

    # An invalid UTF-8 binary is a binary too.
    assert match?({:error, _}, validate(<<0xFF, 0xFE>>))
  end

  test "a non-binary argument is a FunctionClauseError" do
    assert_raise FunctionClauseError, fn -> apply(DanmarkPersonnummer, :validate, [nil]) end
    assert_raise FunctionClauseError, fn -> apply(DanmarkPersonnummer, :compact, [123]) end
  end

  test "errors name the rule and never echo the input" do
    assert validate("§10180-1234") == {:error, :characters}
    error = assert_raise DanmarkPersonnummer.Error, fn -> parse!("§10180-1234") end
    assert error.kind == :characters
    assert Exception.message(error) == "characters that cannot appear in this identifier"
    refute String.contains?(Exception.message(error), "§")
    assert describe(:checksum) == "the check digit or check letter does not match"

    for kind <- [:characters, :length, :checksum, :date, :structure] do
      assert is_binary(describe(kind))
    end
  end

  # Scheme-specific cases, ported from the Rust crate's tests.

  test "checks seventh digit century matrix" do
    expect("290200-4000", :ok)
    expect("290200-0000", :date)
    expect("290258-5000", :date)
    expect("290240-9000", :ok)
  end
end
