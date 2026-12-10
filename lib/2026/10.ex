import AOC

aoc 2026, 10 do
  @moduledoc """
  https://adventofcode.com/2026/day/10
  """

  @doc """
      iex> p1(example_string(0))
      48384
  """
  def p1(input) do
    input
    |> parse()
    |> Enum.map(&region_cost/1)
    |> Enum.product()
  end

  @doc """
      iex> p2(example_string(0))
      11424
  """
  def p2(input) do
    input
    |> parse()
    |> Enum.map(&broadcast_cost/1)
    |> Enum.product()
  end

  # A* over the joint state of all robots (each sits in its own compartment,
  # so they never collide). Heuristic: max over robots of distance to a shelter.
  def broadcast_cost(grid) do
    open = fn p -> Map.get(grid, p, "#") != "#" end
    robots = for {p, "@"} <- grid, do: p
    shelters = for {p, "S"} <- grid, do: p
    dist = AocKit.bfs(shelters, fn p -> Enum.filter(AocKit.Grid.neighbors4(p), open) end)

    move = fn pos, d ->
      n = AocKit.Grid.add(pos, d)
      if open.(n), do: n, else: pos
    end

    h = fn st -> st |> Tuple.to_list() |> Enum.map(&Map.fetch!(dist, &1)) |> Enum.max() end
    start = List.to_tuple(robots)
    astar(:gb_sets.singleton({h.(start), 0, start}), %{start => 0}, move, h)
  end

  defp astar(open, best, move, h) do
    {{f, g, st}, open} = :gb_sets.take_smallest(open)

    cond do
      Map.fetch!(best, st) < g ->
        astar(open, best, move, h)

      f == g ->
        g

      true ->
        {open, best} =
          Enum.reduce(AocKit.Grid.dirs4(), {open, best}, fn d, {o, b} ->
            ns = st |> Tuple.to_list() |> Enum.map(&move.(&1, d)) |> List.to_tuple()
            ng = g + 1

            if Map.get(b, ns, :infinity) > ng,
              do: {:gb_sets.add({ng + h.(ns), ng, ns}, o), Map.put(b, ns, ng)},
              else: {o, b}
          end)

        astar(open, best, move, h)
    end
  end

  def parse(input) do
    input
    |> String.split(~r/\n\s*\n/, trim: true)
    |> Enum.map(&AocKit.Grid.parse/1)
  end

  def region_cost(grid) do
    robots = for {p, "@"} <- grid, do: p
    shelters = for {p, "S"} <- grid, do: p

    dists =
      Enum.map(robots, fn r ->
        d = AocKit.bfs([r], fn p -> AocKit.Grid.neighbors4(p) |> Enum.filter(&(Map.get(grid, &1, "#") != "#")) end)
        Enum.map(shelters, &Map.get(d, &1, :infinity)) |> List.to_tuple()
      end)

    assign(dists, length(shelters))
  end

  # bitmask DP: robots in order, mask of used shelters
  defp assign(dists, n) do
    Enum.reduce(dists, %{0 => 0}, fn row, acc ->
      for {mask, cost} <- acc, j <- 0..(n - 1), Bitwise.band(mask, Bitwise.bsl(1, j)) == 0,
          d = elem(row, j), d != :infinity, reduce: %{} do
        m ->
          k = Bitwise.bor(mask, Bitwise.bsl(1, j))
          Map.update(m, k, cost + d, &min(&1, cost + d))
      end
    end)
    |> Map.values()
    |> Enum.min()
  end
end
