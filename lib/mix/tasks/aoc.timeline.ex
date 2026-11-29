defmodule Mix.Tasks.Aoc.Timeline do
  @moduledoc """
  Print the event log of a day with times relative to the fetch.

      mix aoc.timeline -y 2026 -d 3

  The events come from `mix aoc.start` and `mix aoc.submit`
  (`logs/<year>_<day>_events.log`). Use it for the timeline in the daily report.
  """
  @shortdoc "Show when the puzzle was fetched and each answer submitted"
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
    path = AocFiles.events_path(year, day)

    unless File.exists?(path), do: Mix.raise("No events logged for #{year} day #{day} (#{path})")

    events =
      path
      |> File.stream!()
      |> Enum.flat_map(fn line ->
        with [ts, name | rest] <- String.split(String.trim_trailing(line, "\n"), "\t"),
             {:ok, at, _} <- DateTime.from_iso8601(ts) do
          [{at, name, Enum.join(rest, " ")}]
        else
          _ -> []
        end
      end)

    # Times count from the last fetch, so a re-run shows its own timeline.
    zero =
      events
      |> Enum.filter(&(elem(&1, 1) == "fetched"))
      |> List.last()
      |> case do
        nil -> events |> List.first() |> elem(0)
        {at, _, _} -> at
      end

    Mix.shell().info("Times are mm:ss from the fetch of the puzzle.")

    for {at, name, detail} <- events do
      Mix.shell().info(
        String.trim_trailing("#{offset(DateTime.diff(at, zero))}  #{name}  #{detail}")
      )
    end
  end

  defp offset(seconds) do
    sign = if seconds < 0, do: "-", else: "+"
    s = abs(seconds)
    pad = fn n -> n |> Integer.to_string() |> String.pad_leading(2, "0") end
    "#{sign}#{pad.(div(s, 60))}:#{pad.(rem(s, 60))}"
  end
end
