# Adapted from advent_of_code_utils (https://github.com/mathsaey/advent_of_code_utils),
# Copyright 2020, Mathijs Saey, MIT License. See THIRD_PARTY_NOTICES.md.

defmodule AOC do
  @moduledoc """
  The `aoc/3` and `aoc_test/4` macros every solution and test file uses.

      import AOC

      aoc 2026, 1 do
        def p1(input), do: ...
        def p2(input), do: ...
      end

  defines `Y2026.D1`, and

      aoc_test 2026, 1, async: true do
        test "p1 real input", do: assert(p1(input_string()) == 42)
      end

  defines `Y2026.D1.AOCTest` (see `AOC.Case`), which imports `Y2026.D1` and runs
  its doctests. `import?: false` and `doctest?: false` turn those off; other options
  go to ExUnit.
  """
  alias AOC.Helpers

  @doc "Part 1: takes the input as a string."
  @callback p1(String.t()) :: any()
  @doc "Part 2: takes the input as a string (optional: the last day has no part 2)."
  @callback p2(String.t()) :: any()
  @optional_callbacks p2: 1

  defmacro aoc(year, day, do: body) do
    quote do
      defmodule unquote(Helpers.module_name(year, day)) do
        @behaviour AOC
        unquote(body)
      end
    end
  end

  defmacro aoc_test(year, day, opts \\ [], do: body) do
    target = Helpers.module_name(year, day)
    opts = opts ++ [year: year, day: day]
    maybe_import = if Keyword.get(opts, :import?, true), do: quote(do: import(unquote(target)))
    maybe_doctest = if Keyword.get(opts, :doctest?, true), do: quote(do: doctest(unquote(target)))
    case_opts = Keyword.drop(opts, [:import?, :doctest?])

    quote do
      defmodule unquote(Helpers.test_module_name(year, day)) do
        use AOC.Case, unquote(case_opts)
        unquote(maybe_import)
        unquote(body)
        unquote(maybe_doctest)
      end
    end
  end
end
