# Adapted from advent_of_code_utils (https://github.com/mathsaey/advent_of_code_utils),
# Copyright 2020, Mathijs Saey, MIT License. See THIRD_PARTY_NOTICES.md.

defmodule AOC.IEx do
  @moduledoc """
  Shortcuts for `iex -S mix` (imported by `.iex.exs`). Every function takes
  `year:`, `day:` (default: today in AoC's time zone) and, for examples, `n:`
  (default 0). `p1/2` and friends recompile first and print how long the call took
  (`time: false` turns that off).

      p1e(year: 2024, day: 1)   # part 1 on example 0
      p2i(year: 2024, day: 1)   # part 2 on the real input
  """
  alias AOC.Helpers

  def p1(input, opts \\ []), do: call(:p1, input, opts)
  def p2(input, opts \\ []), do: call(:p2, input, opts)
  def p1e(opts \\ []), do: p1(example_string(opts), opts)
  def p1i(opts \\ []), do: p1(input_string(opts), opts)
  def p2e(opts \\ []), do: p2(example_string(opts), opts)
  def p2i(opts \\ []), do: p2(input_string(opts), opts)

  @doc "The solution module for the day."
  def mod(opts \\ []) do
    {y, d} = year_day(opts)
    Helpers.module_name(y, d)
  end

  def input_path(opts \\ []), do: apply(Helpers, :input_path, Tuple.to_list(year_day(opts)))
  def input_string(opts \\ []), do: opts |> input_path() |> Helpers.path_to_string()

  def example_path(opts \\ []) do
    {y, d} = year_day(opts)
    Helpers.example_path(y, d, Keyword.get(opts, :n, 0))
  end

  def example_string(opts \\ []), do: opts |> example_path() |> Helpers.path_to_string()

  @doc "The saved example files of the day."
  def list_examples(opts \\ []) do
    {y, d} = year_day(opts)

    0
    |> Stream.iterate(&(&1 + 1))
    |> Stream.map(&Helpers.example_path(y, d, &1))
    |> Enum.take_while(&File.exists?/1)
  end

  defp year_day(opts), do: {opts[:year] || Helpers.year(), opts[:day] || Helpers.day()}

  defp call(fun, input, opts) do
    if Code.ensure_loaded?(IEx.Helpers) and Process.whereis(IEx.Supervisor),
      do: apply(IEx.Helpers, :recompile, [])

    m = mod(opts)

    if Keyword.get(opts, :time, true) do
      {us, result} = :timer.tc(m, fun, [input])
      IO.puts("#{inspect(m)}.#{fun}/1 took #{Float.round(us / 1000, 3)} ms")
      result
    else
      apply(m, fun, [input])
    end
  end
end
