import AOC

aoc 2026, 5 do
  @moduledoc """
  https://adventofcode.com/2026/day/5
  """

  @doc """
      iex> p1(example_string(0))
      4268
  """
  def p1(input) do
    input |> parse() |> reach(3) |> Enum.sum()
  end

  @doc """
      iex> p2(example_string(0))
      35332647
  """
  def p2(input) do
    input |> parse() |> closure() |> Enum.sum()
  end

  # Part 2: BFS to closure; a press that would exceed four digits does nothing,
  # so it adds nothing new and is simply skipped.
  def closure(buttons), do: closure(MapSet.new([0]), [0], buttons)

  defp closure(seen, [], _), do: seen

  defp closure(seen, frontier, buttons) do
    next =
      for v <- frontier,
          b <- buttons,
          n = press(b, v),
          n <= 9999,
          not MapSet.member?(seen, n),
          uniq: true,
          do: n

    closure(Enum.reduce(next, seen, &MapSet.put(&2, &1)), next, buttons)
  end

  # Part 1: every value reachable in at most n presses (no display limit).
  def reach(buttons, n) do
    Enum.reduce(1..n, {MapSet.new([0]), MapSet.new([0])}, fn _, {seen, frontier} ->
      next =
        for v <- frontier, b <- buttons, into: MapSet.new() do
          press(b, v)
        end

      new = MapSet.difference(next, seen)
      {MapSet.union(seen, new), new}
    end)
    |> elem(0)
  end

  def press({:app, a}, 0), do: String.to_integer(a)
  def press({:app, a}, v), do: String.to_integer(Integer.to_string(v) <> a)
  def press({:mul, a}, v), do: v * a
  def press({:div, a}, v), do: div(v, a)

  def press({:rep, a, b}, v),
    do: v |> Integer.to_string() |> String.replace(a, b) |> String.to_integer()

  def press(:oct, v), do: v |> Integer.to_string(8) |> String.to_integer()
  def press(:bksp, v), do: div(v, 10)

  def parse(input) do
    Regex.scan(~r/\[([^\]]+)\]/, input, capture: :all_but_first)
    |> Enum.map(fn [s] ->
      cond do
        s == "oct" ->
          :oct

        s == "bksp" ->
          :bksp

        String.starts_with?(s, "*") ->
          {:mul, String.to_integer(String.slice(s, 1..-1//1))}

        String.starts_with?(s, "/") ->
          {:div, String.to_integer(String.slice(s, 1..-1//1))}

        String.contains?(s, "->") ->
          s |> String.split("->") |> List.to_tuple() |> then(fn {a, b} -> {:rep, a, b} end)

        true ->
          {:app, s}
      end
    end)
  end
end
