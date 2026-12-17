# ==== danmark-personnummer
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
# TESTS
test "checks seventh digit century matrix" do
  expect("290200-4000", :ok)
  expect("290200-0000", :date)
  expect("290258-5000", :date)
  expect("290240-9000", :ok)
end
