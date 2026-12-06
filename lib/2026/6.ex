import AOC

aoc 2026, 6 do
  @moduledoc """
  https://adventofcode.com/2026/day/6
  """

  @doc """
      iex> p1(example_string(0))
      6
  """
  def p1(input) do
    {coords, n} = embed(parse(input))
    m = div(n - 1, 2)
    {center, _} = Enum.find(coords, fn {_, c} -> c == {m, m} end)
    center
  end

  # Canonical grid coordinates: corner c1 at {0,0}, corner c2 at {n-1,0}.
  def embed(g) do
    {c1, _} = Enum.find(g, fn {_, ns} -> MapSet.size(ns) == 2 end)
    d1 = bfs(g, c1)
    # side length n: max distance from corner is 2(n-1)
    half = div(d1 |> Map.values() |> Enum.max(), 2)

    {c2, _} =
      Enum.find(g, fn {v, ns} -> MapSet.size(ns) == 2 and Map.fetch!(d1, v) == half end)

    d2 = bfs(g, c2)

    coords =
      Map.new(g, fn {v, _} ->
        y = div(d1[v] + d2[v] - half, 2)
        {v, {d1[v] - y, y}}
      end)

    {coords, half + 1}
  end

  def parse(input) do
    input
    |> String.split("\n", trim: true)
    |> Enum.reduce(%{}, fn line, acc ->
      [a, rest] = String.split(line, "-")
      a = String.to_integer(a)
      bs = rest |> String.split(",") |> Enum.map(&String.to_integer/1)

      Enum.reduce(bs, acc, fn b, acc ->
        acc
        |> Map.update(a, MapSet.new([b]), &MapSet.put(&1, b))
        |> Map.update(b, MapSet.new([a]), &MapSet.put(&1, a))
      end)
    end)
  end

  def bfs(g, start) do
    do_bfs(g, [start], %{start => 0}, 0)
  end

  defp do_bfs(_g, [], dist, _d), do: dist

  defp do_bfs(g, frontier, dist, d) do
    {next, dist} =
      Enum.reduce(frontier, {[], dist}, fn v, {nx, dist} ->
        Enum.reduce(g[v], {nx, dist}, fn w, {nx, dist} ->
          if Map.has_key?(dist, w), do: {nx, dist}, else: {[w | nx], Map.put(dist, w, d + 1)}
        end)
      end)

    do_bfs(g, next, dist, d + 1)
  end

  @doc """
      iex> p2(example_string(0), [{1, {11, 20}}, {2, {10, 22}}, {3, {12, 20}}], 7)
      "12,22"
  """
  def p2(input, targets \\ [{1, {47, 30}}, {2, {29, 59}}, {3, {56, 35}}], id \\ 2026) do
    {coords, _n} = embed(parse(input))

    transforms = [
      fn {x, y} -> {x, y} end,
      fn {x, y} -> {-x, y} end,
      fn {x, y} -> {x, -y} end,
      fn {x, y} -> {-x, -y} end,
      fn {x, y} -> {y, x} end,
      fn {x, y} -> {-y, x} end,
      fn {x, y} -> {y, -x} end,
      fn {x, y} -> {-y, -x} end
    ]

    [{a, {ax, ay}} | _] = targets

    [{x, y}] =
      for t <- transforms,
          {tx, ty} = t.(coords[a]),
          off = {ax - tx, ay - ty},
          Enum.all?(targets, fn {v, {vx, vy}} ->
            {px, py} = t.(coords[v])
            {px + elem(off, 0), py + elem(off, 1)} == {vx, vy}
          end) do
        {px, py} = t.(coords[id])
        {px + elem(off, 0), py + elem(off, 1)}
      end

    "#{x},#{y}"
  end
end
