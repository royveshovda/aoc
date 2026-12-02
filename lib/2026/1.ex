import AOC

aoc 2026, 1 do
  @moduledoc """
  https://adventofcode.com/2026/day/1
  """

  @doc """
      iex> p1(example_string(0))
      186276
  """
  def p1(input) do
    input
    |> parse()
    |> top_ids(3)
    |> Enum.product()
  end

  @doc """
      iex> p2(example_string(0))
      193050
  """
  def p2(input) do
    input
    |> parse()
    |> top_ids(3, :asc)
    |> Enum.product()
  end

  def parse(input) do
    input |> String.split("\n", trim: true) |> Enum.map(&String.to_integer(String.trim(&1)))
  end

  # The n most (:desc) or least (:asc) frequent IDs; raises on a tie at the cut-off.
  def top_ids(ids, n, order \\ :desc) do
    sorted = ids |> Enum.frequencies() |> Enum.sort_by(fn {_, c} -> c end, order)
    {top, rest} = Enum.split(sorted, n)

    {_, last} = List.last(top)

    case rest do
      [{_, ^last} | _] -> raise "tie at cut-off"
      _ -> Enum.map(top, &elem(&1, 0))
    end
  end
end
