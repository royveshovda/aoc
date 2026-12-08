# Adapted from advent_of_code_utils (https://github.com/mathsaey/advent_of_code_utils),
# Copyright 2020, Mathijs Saey, MIT License. See THIRD_PARTY_NOTICES.md.

defmodule Mix.Tasks.Aoc do
  @moduledoc """
  Start a day by hand: `mix aoc.gen` plus `mix aoc.get`, then print the puzzle
  URL. For the automated run use `mix aoc.start`, which also waits for the unlock.

      mix aoc               # today in AoC's time zone
      mix aoc -y 2024 -d 1
  """
  @shortdoc "Create the skeleton and fetch input and examples for a day"
  use Mix.Task
  alias AOC.Helpers

  @impl true
  def run(args) do
    opts = Helpers.parse_args!(args, example: :boolean)
    attempt("gen", fn -> Mix.Tasks.Aoc.Gen.run_task(opts) end)
    attempt("get", fn -> Mix.Tasks.Aoc.Get.run_task(opts) end)
    Mix.shell().info("Puzzle: #{Helpers.url(opts[:year], opts[:day])}")
  end

  defp attempt(name, fun) do
    fun.()
  rescue
    e in Mix.Error -> Mix.shell().info([:red, "* #{name} error ", :reset, e.message])
  end
end
