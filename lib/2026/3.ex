import AOC

aoc 2026, 3 do
  @moduledoc """
  https://adventofcode.com/2026/day/3
  """

  @doc """
      iex> p1(example_string(0))
      1
      iex> p1(example_string(3))
      1
      iex> p1(example_string(4))
      2
      iex> p1(example_string(6))
      2
      iex> p1(example_string(8))
      5
      iex> p1(example_string(9))
      30
  """
  def p1(input) do
    input |> parse() |> count_squares()
  end

  @doc """
      iex> p2(example_string(10))
      1
      iex> p2(example_string(11))
      1
      iex> p2(example_string(13))
      1
      iex> p2(example_string(14))
      6
      iex> p2(example_string(15))
      6
      iex> p2(example_string(16))
      5
      iex> p2(example_string(17))
      196
  """
  def p2(input) do
    input |> parse() |> count_rotated_squares()
  end

  # Every unordered pair of trees as a square edge; check both sides. Each
  # square has four edges, so it is found four times.
  def count_rotated_squares(trees) do
    list = trees |> Enum.sort() |> List.to_tuple()
    n = tuple_size(list)

    count =
      for i <- 0..(n - 2)//1, j <- (i + 1)..(n - 1)//1, reduce: 0 do
        acc ->
          {ax, ay} = elem(list, i)
          {bx, by} = elem(list, j)
          rx = -(by - ay)
          ry = bx - ax

          acc
          |> add_if(
            MapSet.member?(trees, {ax + rx, ay + ry}) and
              MapSet.member?(trees, {bx + rx, by + ry})
          )
          |> add_if(
            MapSet.member?(trees, {ax - rx, ay - ry}) and
              MapSet.member?(trees, {bx - rx, by - ry})
          )
      end

    div(count, 4)
  end

  defp add_if(acc, true), do: acc + 1
  defp add_if(acc, false), do: acc

  def parse(input) do
    input
    |> String.split("\n", trim: true)
    |> Enum.with_index()
    |> Enum.flat_map(fn {row, y} ->
      row
      |> String.graphemes()
      |> Enum.with_index()
      |> Enum.filter(fn {c, _} -> c == "#" end)
      |> Enum.map(fn {_, x} -> {x, y} end)
    end)
    |> MapSet.new()
  end

  def count_squares(trees) do
    rows = Enum.group_by(trees, fn {_, y} -> y end, fn {x, _} -> x end)

    for {y, xs} <- rows,
        xs = Enum.sort(xs),
        {x1, i} <- Enum.with_index(xs),
        x2 <- Enum.drop(xs, i + 1),
        d = x2 - x1,
        MapSet.member?(trees, {x1, y + d}),
        MapSet.member?(trees, {x2, y + d}),
        reduce: 0 do
      acc -> acc + 1
    end
  end
end
