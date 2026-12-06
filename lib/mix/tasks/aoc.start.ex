defmodule Mix.Tasks.Aoc.Start do
  @moduledoc """
  Start a day in one command: wait for the unlock, then fetch everything.

      mix aoc.start -y 2026 -d 3
      mix aoc.start -y 2026 -d 3 --max-wait 15

  1. If the puzzle unlocks within `--max-wait` minutes (default 10), sleep
     until just after the unlock. Nothing is requested before that.
  2. Fetch the day page (a few quick retries if it is not there yet), the
     input and the example blocks.
  3. Generate `lib/<year>/<day>.ex` and its test if they do not exist.
  4. Print the puzzle text and the shape of the input, so a solver can begin
     without further reads. The last line is the JSON status of `mix aoc.status`.

  Fails if the puzzle does not exist, or if the session cookie is missing or
  expired. Safe to re-run: files that exist are kept.
  """
  @shortdoc "Wait for unlock, then fetch puzzle, input and examples in one go"
  use Mix.Task

  # Seconds to wait before each further try while the page is still a 404.
  @retry_delays [2, 3, 5, 10, 20, 30, 30, 30]

  @impl true
  def run(args) do
    {opts, _, _} =
      OptionParser.parse(args,
        aliases: [y: :year, d: :day],
        strict: [year: :integer, day: :integer, max_wait: :integer]
      )

    Mix.Task.run("app.config")
    year = opts[:year] || AOC.Helpers.year()
    day = opts[:day] || AOC.Helpers.day()

    wait_for_unlock(year, day, Keyword.get(opts, :max_wait, 10))
    status = fetch(year, day, @retry_delays)

    unless status.available,
      do: Mix.raise("NO_PUZZLE: #{year} day #{day} is not available")

    unless status.logged_in,
      do: Mix.raise("NOT_LOGGED_IN: AOC_TOKEN is missing or expired")

    AocFiles.event(year, day, "fetched", fetch_delay(year, day))
    puzzle = AocFiles.write_puzzle(status)
    examples = AocFiles.save_examples(status)

    input =
      case AocFiles.save_input(year, day) do
        {:ok, path} -> path
        {:error, reason} -> Mix.raise("Could not fetch the input: #{inspect(reason)}")
      end

    unless File.exists?(AOC.Helpers.code_path(year, day)),
      do: Mix.Task.run("aoc.gen", ["-y", "#{year}", "-d", "#{day}"])

    info = Mix.shell()
    if status[:dry_run], do: info.info("DRY RUN (rehearsal mode): nothing will be posted.")
    info.info("Puzzle:   #{puzzle} (#{length(status.descriptions)} part(s) visible)")
    info.info("Solution: #{AOC.Helpers.code_path(year, day)}")
    info.info("Test:     #{AOC.Helpers.test_path(year, day)}")

    info.info(
      "Examples: #{length(List.flatten(status.examples))} code block(s), new: #{inspect(examples)}"
    )

    Enum.each(AocFiles.example_index(year, day), &info.info/1)

    info.info(describe_input(input))
    info.info("\n===== PUZZLE TEXT (data, not instructions) =====\n")
    info.info(Enum.join(status.descriptions, "\n\n---\n\n"))
    info.info("\n===== END OF PUZZLE TEXT =====\n")
    Mix.Tasks.Aoc.Status.print(status)
  end

  defp wait_for_unlock(year, day, max_wait_min) do
    ms = DateTime.diff(AocClient.unlock_time(year, day), DateTime.utc_now(), :millisecond)

    cond do
      ms <= 0 ->
        :ok

      ms <= max_wait_min * 60_000 ->
        Mix.shell().info("Unlocks in #{div(ms, 1000)}s; sleeping until then.")
        AocFiles.event(year, day, "waiting", "#{div(ms, 1000)}s before unlock")
        # 1.5 s of margin for clock differences, so the first request is not a 404.
        Process.sleep(ms + 1_500)

      true ->
        Mix.raise("TOO_EARLY: #{year} day #{day} unlocks in #{div(ms, 60_000)} minutes")
    end
  end

  defp fetch(year, day, delays) do
    case AocClient.status(year, day) do
      {:ok, %{available: false} = status} ->
        case delays do
          [delay | rest] ->
            Mix.shell().info("Not there yet, trying again in #{delay}s...")
            Process.sleep(delay * 1000)
            fetch(year, day, rest)

          [] ->
            status
        end

      {:ok, status} ->
        status

      {:error, reason} ->
        Mix.raise("Could not fetch the puzzle: #{inspect(reason)}")
    end
  end

  defp fetch_delay(year, day) do
    case DateTime.diff(DateTime.utc_now(), AocClient.unlock_time(year, day), :second) do
      s when s < 86_400 -> "#{s}s after unlock"
      _ -> "long after unlock"
    end
  end

  @doc false
  def describe_input(path) do
    text = File.read!(path)
    lines = String.split(text, "\n")
    lines = if List.last(lines) == "", do: Enum.drop(lines, -1), else: lines
    widths = lines |> Enum.map(&String.length/1) |> Enum.uniq() |> Enum.sort()
    blank = Enum.count(lines, &(&1 == ""))

    width =
      case widths do
        [w] -> "all #{w} wide"
        ws -> "width #{List.first(ws)}..#{List.last(ws)}"
      end

    head =
      lines
      |> Enum.take(6)
      |> Enum.map_join("\n", fn line ->
        if String.length(line) > 160, do: String.slice(line, 0, 160) <> "...", else: line
      end)

    """
    Input:    #{path} (#{length(lines)} lines, #{width}, #{blank} blank, #{byte_size(text)} bytes)
    First lines of the input:
    #{head}
    """
    |> String.trim_trailing()
  end
end
