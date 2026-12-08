# Adapted from advent_of_code_utils (https://github.com/mathsaey/advent_of_code_utils),
# Copyright 2020, Mathijs Saey, MIT License. See THIRD_PARTY_NOTICES.md.

defmodule AOC.Case do
  @moduledoc """
  ExUnit case template behind `AOC.aoc_test/4`. Tags each test module with `year`,
  `day` and `aoc: "YEAR-DAY"` (so `mix test --only aoc:2026-7` works) and defines
  `input_path/0`, `input_string/0`, `example_path/1` and `example_string/1` for
  that day. The strings have their trailing newlines removed.
  """
  use ExUnit.CaseTemplate

  using opts do
    day = Keyword.fetch!(opts, :day)
    year = Keyword.fetch!(opts, :year)

    quote do
      @moduletag aoc: "#{unquote(year)}-#{unquote(day)}"
      @moduletag year: unquote(year)
      @moduletag day: unquote(day)

      def input_path, do: AOC.Helpers.input_path(unquote(year), unquote(day))
      def example_path(n \\ 0), do: AOC.Helpers.example_path(unquote(year), unquote(day), n)
      def input_string, do: AOC.Helpers.input_string(unquote(year), unquote(day))
      def example_string(n \\ 0), do: AOC.Helpers.example_string(unquote(year), unquote(day), n)
    end
  end
end
