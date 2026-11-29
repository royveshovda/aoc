defmodule AocRehearsal do
  @moduledoc """
  Rehearsal mode: practise on a day that is already solved, with the answers hidden.

  The mode is on when a file named `.aoc_dry_run` exists in the current
  directory. It is meant for a throwaway worktree only, never the real checkout.

  While it is on:

    * `AocClient.status/2` makes the day look unsolved: only part 1 is visible,
      and no accepted answers are shown. Part 2 appears once part 1 has been
      "accepted" in the rehearsal.
    * `AocClient.submit/4` posts nothing. It compares the answer with the
      accepted one on the real page and answers the way the site would.
    * `mix aoc.submit` keeps its history in `submissions/dryrun_<year>_<day>.log`.

  So the same commands, exit codes and output are exercised as on a real day.
  """

  @marker ".aoc_dry_run"

  def marker, do: @marker
  def active?, do: File.exists?(@marker)

  @doc "Where `mix aoc.submit` keeps its history for this day."
  def log_path(year, day) do
    if active?(), do: dry_log(year, day), else: Path.join("submissions", "#{year}_#{day}.log")
  end

  defp dry_log(year, day), do: Path.join("submissions", "dryrun_#{year}_#{day}.log")

  @doc "Hide what a solver would not have seen yet."
  def mask(%{available: true, logged_in: true} = status) do
    solved = min(accepted_parts(status.year, status.day), status.parts_solved)
    visible = min(solved + 1, length(status.descriptions))

    %{
      status
      | parts_solved: solved,
        answers: Enum.take(status.answers, solved),
        descriptions: Enum.take(status.descriptions, visible),
        examples: Enum.take(status.examples, visible),
        final_answer: nil
    }
    |> Map.put(:dry_run, true)
  end

  def mask(status), do: Map.put(status, :dry_run, true)

  @doc "Compare `answer` with the accepted answer instead of posting it."
  def submit(year, day, part, answer) do
    case AocClient.real_status(year, day) do
      {:ok, %{logged_in: false}} ->
        {:error, :not_logged_in}

      {:ok, %{answers: answers}} ->
        compare(Enum.at(answers, part - 1), to_string(answer), part)

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc false
  def compare(nil, _answer, part),
    do: {:error, {:rehearsal_needs_a_solved_day, "no accepted answer for part #{part}"}}

  def compare(accepted, accepted, _part),
    do: {:correct, "DRY RUN: that's the right answer (nothing was posted)."}

  def compare(accepted, answer, _part) do
    hint =
      case {Integer.parse(accepted), Integer.parse(answer)} do
        {{a, ""}, {b, ""}} when b > a -> :too_high
        {{a, ""}, {b, ""}} when b < a -> :too_low
        _ -> nil
      end

    {:wrong, hint, "DRY RUN: that's not the right answer (nothing was posted)."}
  end

  # Parts accepted so far in this rehearsal, read from the rehearsal log.
  defp accepted_parts(year, day) do
    log = dry_log(year, day)

    if File.exists?(log) do
      log
      |> File.stream!()
      |> Stream.map(&String.split(String.trim(&1), "\t"))
      |> Stream.filter(&match?([_ts, _part, "correct", _answer], &1))
      |> Stream.map(&Enum.at(&1, 1))
      |> Enum.uniq()
      |> length()
    else
      0
    end
  end
end
