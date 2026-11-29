defmodule Mix.Tasks.Aoc.Puzzle do
  @moduledoc """
  Fetch the puzzle description for a day and save it as Markdown.

      mix aoc.puzzle                 # today (AoC time zone)
      mix aoc.puzzle -y 2025 -d 3
      mix aoc.puzzle --wait 15       # poll every 30s for up to 15 minutes until it unlocks

  Writes `puzzles/<year>_<day>.md` (gitignored: puzzle text must not be
  republished) containing part 1, and part 2 once part 1 is solved, plus the
  accepted answers. Re-run after solving part 1 to pick up part 2.

  Also prints a one-line JSON status (see `mix aoc.status`).
  """
  @shortdoc "Fetch AoC puzzle description (part 1 and 2) as Markdown"
  use Mix.Task

  @impl true
  def run(args) do
    {opts, _, _} =
      OptionParser.parse(args,
        aliases: [y: :year, d: :day],
        strict: [year: :integer, day: :integer, wait: :integer]
      )

    Mix.Task.run("app.config")
    year = opts[:year] || AOC.Helpers.year()
    day = opts[:day] || AOC.Helpers.day()
    deadline = System.monotonic_time(:second) + 60 * Keyword.get(opts, :wait, 0)

    status = fetch_until_available(year, day, deadline)

    unless status.available, do: Mix.raise("Puzzle #{year}/#{day} is not available yet")

    unless status.logged_in,
      do:
        Mix.shell().error(
          "WARNING: not logged in - AOC_TOKEN missing or expired; part 2 and answers are hidden"
        )

    path = AocFiles.write_puzzle(status)
    AocFiles.save_examples(status)
    Mix.shell().info("Wrote #{path}")
    Mix.Tasks.Aoc.Status.print(status)
  end

  defp fetch_until_available(year, day, deadline) do
    case AocClient.status(year, day) do
      {:ok, %{available: false} = status} ->
        if System.monotonic_time(:second) < deadline do
          Mix.shell().info("Not unlocked yet, retrying in 30s...")
          Process.sleep(30_000)
          fetch_until_available(year, day, deadline)
        else
          status
        end

      {:ok, status} ->
        status

      {:error, reason} ->
        Mix.raise("Could not fetch puzzle: #{inspect(reason)}")
    end
  end
end
