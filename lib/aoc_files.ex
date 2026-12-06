defmodule AocFiles do
  @moduledoc """
  Writes what the automation fetches to disk: the puzzle text, the example
  blocks, the input and a small event log. Everything lands in gitignored
  folders (`puzzles/`, `input/`, `logs/`).
  """

  @doc "Write `puzzles/<year>_<day>.md` and return its path."
  def write_puzzle(status) do
    path = puzzle_path(status.year, status.day)
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, render(status))
    path
  end

  def puzzle_path(year, day), do: Path.join("puzzles", "#{year}_#{day}.md")

  @doc """
  One line per saved example file of a day, in order: its number for
  `example_string/1`, its line count and its first line (cut at 60
  characters), so the solver can pick the worked example without opening
  the files.
  """
  def example_index(year, day) do
    0
    |> Stream.iterate(&(&1 + 1))
    |> Stream.map(&{&1, AOC.Helpers.example_path(year, day, &1)})
    |> Stream.take_while(fn {_, path} -> File.exists?(path) end)
    |> Enum.map(fn {n, path} ->
      lines = path |> File.read!() |> String.split("\n", trim: true)
      first = lines |> List.first("") |> String.slice(0, 60)
      "  example_string(#{n}): #{length(lines)} line(s), first: #{inspect(first)}"
    end)
  end

  @doc """
  Save every visible code block as `input/<year>_<day>_example_<n>.txt`, with
  the numbering `mix aoc.get` uses. Existing files are kept. Returns the paths
  that were created.
  """
  def save_examples(status) do
    status.examples
    |> List.flatten()
    |> Enum.with_index()
    |> Enum.flat_map(fn {text, n} ->
      path = AOC.Helpers.example_path(status.year, status.day, n)

      if File.exists?(path) do
        []
      else
        File.mkdir_p!(Path.dirname(path))
        File.write!(path, text)
        [path]
      end
    end)
  end

  @doc "Fetch the input unless it is already on disk. Returns `{:ok, path}` or `{:error, reason}`."
  def save_input(year, day) do
    path = AOC.Helpers.input_path(year, day)

    if File.exists?(path) and File.stat!(path).size > 0 do
      {:ok, path}
    else
      with {:ok, body} <- AocClient.input(year, day) do
        File.mkdir_p!(Path.dirname(path))
        File.write!(path, body)
        {:ok, path}
      end
    end
  end

  @doc "Append a line to `logs/<year>_<day>_events.log`. Never raises."
  def event(year, day, name, detail \\ "") do
    path = events_path(year, day)
    File.mkdir_p!(Path.dirname(path))
    ts = DateTime.utc_now() |> DateTime.truncate(:second) |> DateTime.to_iso8601()
    File.write!(path, "#{ts}\t#{name}\t#{detail}\n", [:append])
  rescue
    _ -> :ok
  end

  def events_path(year, day), do: Path.join("logs", "#{year}_#{day}_events.log")

  @doc "Markdown for one part (1-based), or nil if it is not visible."
  def part_text(status, part) do
    case Enum.at(status.descriptions, part - 1) do
      nil -> nil
      desc -> "<!-- part #{part} -->\n" <> desc
    end
  end

  def render(status) do
    parts =
      status.descriptions
      |> Enum.with_index(1)
      |> Enum.map(fn {_desc, part} ->
        answer =
          case Enum.at(status.answers, part - 1) do
            nil -> ""
            a -> "\n\n> Accepted answer for part #{part}: `#{a}`"
          end

        part_text(status, part) <> answer
      end)

    """
    # Advent of Code #{status.year} day #{status.day}

    Source: https://adventofcode.com/#{status.year}/day/#{status.day}
    Parts solved: #{status.parts_solved}/2

    #{Enum.join(parts, "\n\n---\n\n")}
    """
  end
end
