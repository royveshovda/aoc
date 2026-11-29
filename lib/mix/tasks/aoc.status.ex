defmodule Mix.Tasks.Aoc.Status do
  @moduledoc """
  Print the state of a day as one line of JSON, for scripts and agents.

      mix aoc.status -y 2025 -d 3
      {"year":2025,"day":3,"available":true,"logged_in":true,"parts_solved":1,"answers":["1234"]}

  `logged_in: false` means AOC_TOKEN is missing or expired.
  """
  @shortdoc "Show whether a day is unlocked/solved (JSON)"
  use Mix.Task

  @impl true
  def run(args) do
    {opts, _, _} =
      OptionParser.parse(args,
        aliases: [y: :year, d: :day],
        strict: [year: :integer, day: :integer]
      )

    Mix.Task.run("app.config")
    year = opts[:year] || AOC.Helpers.year()
    day = opts[:day] || AOC.Helpers.day()

    case AocClient.status(year, day) do
      {:ok, status} -> print(status)
      {:error, reason} -> Mix.raise("Could not fetch status: #{inspect(reason)}")
    end
  end

  def print(status) do
    status |> Map.drop([:descriptions, :examples]) |> Jason.encode!() |> Mix.shell().info()
  end
end
