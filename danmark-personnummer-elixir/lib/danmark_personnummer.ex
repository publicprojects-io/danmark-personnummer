defmodule PublicProjects.DanmarkPersonnummer do
  @moduledoc ~S"""
  Validates the Personal Identification Number (CPR) of Denmark (Personnummer (CPR-nummer)).

  Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next
  three are a serial number whose final digit encodes sex (odd for men, even for women), and the
  last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).

  Ten digits: DDMMYY and four more, the first of which (the seventh digit overall) with the year
  gives the century (0 to 3 the 1900s; 4 and 9 the 2000s up to 36, else the 1900s; 5 to 8 the
  2000s up to 57, else the 1800s). Numbers issued since 2007 need not satisfy the old Modulus-11
  check, so only the date is checked.

  The rules are tried in order and the first one broken is reported:

  * `:characters`: a character outside the identifier's alphabet, such as a letter where only
    digits belong, a lower-case letter, or a symbol.
  * `:length`: too few or too many characters once separators are removed.
  * `:date`: the embedded date of birth is not a real calendar date.

  Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
  that passes is well formed; it does not prove that the identifier was issued.

  ## Examples

      iex> PublicProjects.DanmarkPersonnummer.validate("010180-1234")
      :ok
      iex> PublicProjects.DanmarkPersonnummer.validate("§10180-1234")
      {:error, :characters}
      iex> PublicProjects.DanmarkPersonnummer.compact("010180-1234")
      "0101801234"

  This module is the Elixir twin of the Rust crate `danmark-personnummer`: same rules, same error
  kinds, same worked examples. The contract is in `spec/index.md`.
  """

  @enforce_keys [:value]
  defstruct [:value]

  @typedoc """
  A Personal Identification Number (CPR) (Denmark) that has passed `validate/1`, held in its
  compact form. Make one with `parse/1` or `parse!/1`; two spellings of one identifier give equal
  structs.
  """
  @type t :: %__MODULE__{value: String.t()}

  @typedoc """
  Why an identifier failed validation: which rule it broke. The kinds are the same in every
  identifier package of this family, and match the Rust crates' `Error` variants:

  * `:characters`: Characters that cannot appear in this identifier. For this identifier: a
    character outside the identifier's alphabet, such as a letter where only digits belong, a
    lower-case letter, or a symbol.
  * `:length`: The wrong number of characters. For this identifier: too few or too many characters
    once separators are removed.
  * `:checksum`: The check digit or check letter does not match. Never reported by this
    identifier; it exists so that every identifier package has the same error kinds.
  * `:date`: An embedded date of birth that is not a real calendar date. For this identifier: the
    embedded date of birth is not a real calendar date.
  * `:structure`: Another structural rule of the scheme (an unassigned prefix, a reserved block,
    an impossible serial). Never reported by this identifier; it exists so that every identifier
    package has the same error kinds.
  """
  @type kind :: :characters | :length | :checksum | :date | :structure

  defmodule Error do
    @moduledoc """
    Raised by `PublicProjects.DanmarkPersonnummer.parse!/1` when a value fails validation. The
    `:kind` field is the rule broken; the message is
    `PublicProjects.DanmarkPersonnummer.describe(kind)` and never contains any part of the input,
    so it is safe to log.
    """
    defexception [:kind]

    @type t :: %__MODULE__{kind: PublicProjects.DanmarkPersonnummer.kind()}

    @impl true
    def message(%__MODULE__{kind: kind}), do: PublicProjects.DanmarkPersonnummer.describe(kind)
  end

  @doc ~S"""
  Validates a Personal Identification Number (CPR) (Denmark). The value is first reduced to its
  compact form; the rules then run in order and the first one broken is returned as `{:error,
  kind}`. Returns `:ok` when every rule passes. A passing value is well formed; it is not proof
  that the identifier was issued.

  ## Examples

      iex> PublicProjects.DanmarkPersonnummer.validate("010180-1234")
      :ok
      iex> PublicProjects.DanmarkPersonnummer.validate("§10180-1234")
      {:error, :characters}
  """
  @spec validate(String.t()) :: :ok | {:error, kind()}
  def validate(value) when is_binary(value) do
    # Separators are removed first, then the identifier's own rules run on what remains.
    validate_compact(compact_unchecked(value))
  end

  @doc ~S"""
  Returns `true` when `validate/1` accepts the identifier.

  ## Examples

      iex> PublicProjects.DanmarkPersonnummer.valid?("010180-1234")
      true
      iex> PublicProjects.DanmarkPersonnummer.valid?("")
      false
  """
  @spec valid?(String.t()) :: boolean()
  def valid?(value) when is_binary(value), do: validate(value) == :ok

  @doc ~S"""
  Returns the form that is validated and stored. The identifier with its separators (space, dot,
  dash, slash) removed; nothing else is touched. It never fails: validation, not normalization,
  decides whether a value is acceptable. Applying it twice gives the same result as applying it
  once.

  ## Examples

      iex> PublicProjects.DanmarkPersonnummer.compact("010180-1234")
      "0101801234"
  """
  @spec compact(String.t()) :: String.t()
  def compact(value) when is_binary(value), do: compact_unchecked(value)

  @doc ~S"""
  Returns the fixed, lower-case description of an error kind, the same text as the Rust crate's
  `Display`. It never contains any part of the input.

  ## Examples

      iex> PublicProjects.DanmarkPersonnummer.describe(:checksum)
      "the check digit or check letter does not match"
  """
  @spec describe(kind()) :: String.t()
  def describe(:characters), do: "characters that cannot appear in this identifier"

  def describe(:length), do: "the wrong number of characters"

  def describe(:checksum), do: "the check digit or check letter does not match"

  def describe(:date), do: "an embedded date that is not a real calendar date"

  def describe(:structure), do: "a structural rule of the scheme is broken"

  @doc ~S"""
  Validates the identifier and keeps its compact form in a `PublicProjects.DanmarkPersonnummer` struct.

  ## Examples

      iex> PublicProjects.DanmarkPersonnummer.parse("010180-1234")
      {:ok, %PublicProjects.DanmarkPersonnummer{value: "0101801234"}}
      iex> PublicProjects.DanmarkPersonnummer.parse("§10180-1234")
      {:error, :characters}
  """
  @spec parse(String.t()) :: {:ok, t()} | {:error, kind()}
  def parse(value) when is_binary(value) do
    case validate(value) do
      :ok -> {:ok, %__MODULE__{value: compact_unchecked(value)}}
      {:error, kind} -> {:error, kind}
    end
  end

  @doc ~S"""
  Like `parse/1`, but returns the struct itself and raises `PublicProjects.DanmarkPersonnummer.Error` when the value
  is not valid.

  ## Examples

      iex> to_string(PublicProjects.DanmarkPersonnummer.parse!("010180-1234"))
      "0101801234"
      iex> PublicProjects.DanmarkPersonnummer.parse!("§10180-1234")
      ** (PublicProjects.DanmarkPersonnummer.Error) characters that cannot appear in this identifier
  """
  @spec parse!(String.t()) :: t()
  def parse!(value) when is_binary(value) do
    case parse(value) do
      {:ok, id} -> id
      {:error, kind} -> raise Error, kind: kind
    end
  end

  defimpl String.Chars do
    def to_string(%{value: value}), do: value
  end

  # -------------------------------------------------------------------------------------------
  # The validator. It receives the compact form and applies the scheme's rules in order,
  # returning the first rule broken as {:error, kind}, or :ok when every rule passes. It
  # returns exactly what the Rust crate's validator returns for the same input.

  defp validate_compact(s) do
    # Only digits (else Characters), exactly ten (else Length).
    with :ok <- check_digits(s, [10]) do
      # Positions 5-6 are the year within the century.
      yy = field(binary_part(s, 4, 2))
      # Position 7, the first of the four serial digits, encodes the century.
      d7 = field(binary_part(s, 6, 1))
      # CPR rules: 0-3 always the 1900s; 4 and 9 the 2000s for years 00-36 and the 1900s for
      # 37-99; 5-8 the 2000s for years 00-57 and the 1800s for 58-99.
      century =
        cond do
          d7 in 0..3 -> 1900
          d7 in [4, 9] -> if yy <= 36, do: 2000, else: 1900
          true -> if yy <= 57, do: 2000, else: 1800
        end

      # Positions 3-4 month and 1-2 day; the full date must exist (else Date). The last digit
      # (odd for men, even for women) is not a check digit for numbers issued since 2007, so
      # no checksum is enforced.
      if is_calendar_date(century + yy, field(binary_part(s, 2, 2)), field(binary_part(s, 0, 2))) do
        :ok
      else
        {:error, :date}
      end
    end
  end

  # Removes separators; see compact/1.
  defp compact_unchecked(value) do
    strip_separators(value)
  end

  # -------------------------------------------------------------------------------------------
  # Private helpers. Each identifier package carries its own copy of the helpers it uses, so
  # the packages share no code and have no dependencies.

  # The identifier with its separators (space, dot, dash, slash) removed; nothing else is touched.
  # The separators are ASCII, so working on bytes leaves every multi-byte character intact.
  defp strip_separators(value) do
    for <<b <- value>>, b not in [?\s, ?., ?-, ?/], into: "", do: <<b>>
  end

  # True when `s` is non-empty and every byte is an ASCII digit.
  defp is_digits(s) do
    s != "" and Enum.all?(:binary.bin_to_list(s), &(&1 in ?0..?9))
  end

  # Every byte a digit (else :characters), and one of the allowed lengths (else :length).
  defp check_digits(s, lengths) do
    cond do
      not is_digits(s) -> {:error, :characters}
      byte_size(s) not in lengths -> {:error, :length}
      true -> :ok
    end
  end

  # The decimal value of an all-digit string; long input saturates at 2^64 - 1, as Rust's u64.
  defp number(s) do
    for <<b <- s>>, reduce: 0 do
      n -> min(n * 10 + rem(b + 208, 256), 18_446_744_073_709_551_615)
    end
  end

  # The decimal value of a short all-digit field (a day, a month, a year); saturates at 2^32 - 1.
  defp field(s) do
    min(number(s), 4_294_967_295)
  end

  # True when year, month (1 to 12) and day name a real calendar day; the year is a full year.
  defp is_calendar_date(year, month, day) do
    leap = (rem(year, 4) == 0 and rem(year, 100) != 0) or rem(year, 400) == 0

    last =
      case month do
        m when m in [1, 3, 5, 7, 8, 10, 12] -> 31
        m when m in [4, 6, 9, 11] -> 30
        2 -> if leap, do: 29, else: 28
        _ -> 0
      end

    day >= 1 and day <= last
  end
end
