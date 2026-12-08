# Adapted from advent_of_code_utils (https://github.com/mathsaey/advent_of_code_utils),
# Copyright 2020, Mathijs Saey, MIT License. See THIRD_PARTY_NOTICES.md.

defmodule Mix.Tasks.Aoc.Get do
  @moduledoc """
  Fetch a day's input and save the code blocks of its page as example files
  (`input/YEAR_DAY.txt`, `input/YEAR_DAY_example_N.txt`). Existing files are
  kept. Uses `AocClient` and `AOC_TOKEN`, like the automation tasks.

      mix aoc.get -y 2025 -d 1
      mix aoc.get -y 2025 -d 1 --no-example
  """
  @shortdoc "Fetch the input and example files of a day"
  use Mix.Task
  alias AOC.Helpers

  @impl true
  def run(args), do: args |> Helpers.parse_args!(example: :boolean) |> run_task()

  def run_task(opts) do
    Mix.Task.run("app.config")
    {year, day} = {opts[:year], opts[:day]}

    if Keyword.get(opts, :example, true) do
      case AocClient.status(year, day) do
        {:ok, status} ->
          for path <- AocFiles.save_examples(status),
              do: Mix.shell().info([:green, "* creating ", :reset, path])

        other ->
          Mix.raise("Could not fetch the examples: #{inspect(other)}")
      end
    end

    input = Helpers.input_path(year, day)
    existed? = File.exists?(input) and File.stat!(input).size > 0

    case AocFiles.save_input(year, day) do
      {:ok, path} when existed? ->
        Mix.shell().info([:yellow, "* skipping ", :reset, path, " (already exists)"])

      {:ok, path} ->
        Mix.shell().info([:green, "* creating ", :reset, path])

      {:error, reason} ->
        Mix.raise("Could not fetch the input: #{inspect(reason)}")
    end
  end
end
