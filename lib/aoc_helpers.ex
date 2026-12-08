# Adapted from advent_of_code_utils (https://github.com/mathsaey/advent_of_code_utils),
# Copyright 2020, Mathijs Saey, MIT License. See THIRD_PARTY_NOTICES.md.

defmodule AOC.Helpers do
  @moduledoc """
  Paths, module names and "today" for the AoC tooling. Paths are fixed:
  `input/YEAR_DAY.txt`, `input/YEAR_DAY_example_N.txt`, `lib/YEAR/DAY.ex` and
  `test/YEAR/DAY_test.exs`. "Today" is the date in AoC's time zone (UTC-5, no
  daylight saving in December); `AOC_YEAR` and `AOC_DAY` override it.
  """

  @doc "The current date in AoC's time zone: UTC-5."
  def today, do: DateTime.utc_now() |> DateTime.add(-5 * 3600) |> DateTime.to_date()

  def year, do: env_int("AOC_YEAR") || today().year
  def day, do: env_int("AOC_DAY") || today().day

  defp env_int(key) do
    case System.get_env(key) do
      v when v in [nil, ""] -> nil
      v -> String.to_integer(v)
    end
  end

  def module_name(year, day), do: Module.concat(:"Y#{year}", :"D#{day}")
  def test_module_name(year, day), do: Module.concat(module_name(year, day), AOCTest)

  def input_path(year, day), do: "input/#{year}_#{day}.txt"
  def example_path(year, day, n \\ 0), do: "input/#{year}_#{day}_example_#{n}.txt"
  def code_path(year, day), do: "lib/#{year}/#{day}.ex"
  def test_path(year, day), do: "test/#{year}/#{day}_test.exs"
  def url(year, day), do: "https://adventofcode.com/#{year}/day/#{day}"

  def path_to_string(path), do: path |> File.read!() |> String.trim_trailing("\n")
  def input_string(year, day), do: year |> input_path(day) |> path_to_string()
  def example_string(year, day, n \\ 0), do: year |> example_path(day, n) |> path_to_string()

  @doc "Parses `-y/--year` and `-d/--day` (defaults: today) plus the given extra switches."
  def parse_args!(args, extra \\ []) do
    switches = [year: :integer, day: :integer] ++ extra

    case OptionParser.parse(args, aliases: [y: :year, d: :day], strict: switches) do
      {opts, [], []} -> opts
      {_, [], [{flag, _} | _]} -> Mix.raise("Invalid option: #{flag}")
      {_, rest, _} -> Mix.raise("Unexpected argument(s): #{Enum.join(rest, " ")}")
    end
    |> Keyword.put_new_lazy(:year, &year/0)
    |> Keyword.put_new_lazy(:day, &day/0)
  end
end
