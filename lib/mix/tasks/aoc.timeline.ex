defmodule Mix.Tasks.Aoc.Timeline do
  @moduledoc """
  Print the event log of a day with times relative to the unlock.

      mix aoc.timeline -y 2026 -d 3

  The events come from `mix aoc.start` and `mix aoc.submit`
  (`logs/<year>_<day>_events.log`). Use it for the timeline in the daily report.

  Times count from the unlock (00:00 EST), which is what "time to the star"
  means on AoC. When the last fetch was more than a day after the unlock (a
  rehearsal of an old day, or a late re-run), they count from that fetch.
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

    {zero, label} = zero(events, AocClient.unlock_time(year, day))
    Mix.shell().info("Times are mm:ss from the #{label}.")

    for {at, name, detail} <- events do
      Mix.shell().info(
        String.trim_trailing("#{offset(DateTime.diff(at, zero))}  #{name}  #{detail}")
      )
    end
  end

  @doc """
  The reference point of the timeline: `{datetime, label}`. The unlock, unless
  the last fetch came more than a day after it; then that fetch (or the first
  event, if nothing was fetched).
  """
  def zero(events, unlock) do
    fetch =
      events
      |> Enum.filter(&(elem(&1, 1) == "fetched"))
      |> List.last()
      |> case do
        nil -> events |> List.first() |> elem(0)
        {at, _, _} -> at
      end

    if DateTime.diff(fetch, unlock) < 86_400,
      do: {unlock, "unlock"},
      else: {fetch, "fetch of the puzzle"}
  end

  defp offset(seconds) do
    sign = if seconds < 0, do: "-", else: "+"
    s = abs(seconds)
    pad = fn n -> n |> Integer.to_string() |> String.pad_leading(2, "0") end
    "#{sign}#{pad.(div(s, 60))}:#{pad.(rem(s, 60))}"
  end
end
