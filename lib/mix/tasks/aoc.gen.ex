# Adapted from advent_of_code_utils (https://github.com/mathsaey/advent_of_code_utils),
# Copyright 2020, Mathijs Saey, MIT License. See THIRD_PARTY_NOTICES.md.

defmodule Mix.Tasks.Aoc.Gen do
  @moduledoc """
  Create the solution skeleton `lib/YEAR/DAY.ex` and the test file
  `test/YEAR/DAY_test.exs` for a day. Existing files are left alone.

      mix aoc.gen -y 2026 -d 8

  The skeleton has `p1/1` and `p2/1` that return their input, each with an
  `iex> pN(example_string(0))` doctest line without an expected value.
  `automation/solve_prompt.md` describes this shape; keep them in step.
  """
  @shortdoc "Create the solution and test skeleton for a day"
  use Mix.Task
  alias AOC.Helpers

  @impl true
  def run(args), do: args |> Helpers.parse_args!() |> run_task()

  def run_task(opts) do
    {year, day} = {opts[:year], opts[:day]}
    create(Helpers.code_path(year, day), solution(year, day))
    create(Helpers.test_path(year, day), test(year, day))
  end

  defp create(path, contents) do
    if File.exists?(path) do
      Mix.shell().info([:yellow, "* skipping ", :reset, path, " (already exists)"])
    else
      Mix.shell().info([:green, "* creating ", :reset, path])
      File.mkdir_p!(Path.dirname(path))
      File.write!(path, contents)
    end
  end

  @doc false
  def solution(year, day) do
    """
    import AOC

    aoc #{year}, #{day} do
      @moduledoc \"\"\"
      #{Helpers.url(year, day)}
      \"\"\"

      @doc \"\"\"
          iex> p1(example_string(0))
      \"\"\"
      def p1(input) do
        input
      end

      @doc \"\"\"
          iex> p2(example_string(0))
      \"\"\"
      def p2(input) do
        input
      end
    end
    """
  end

  @doc false
  def test(year, day) do
    """
    import AOC

    aoc_test #{year}, #{day}, async: true do
    end
    """
  end
end
