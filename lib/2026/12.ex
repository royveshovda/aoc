import AOC

aoc 2026, 12 do
  @moduledoc """
  https://adventofcode.com/2026/day/12
  """

  @doc """
  Shortest path from the left edge to the right edge after eight recursive
  expansions (nine levels of blocks above the mundane rooms).

      iex> p1(example_string(0))
      19472200
  """
  def p1(input), do: solve(input, 9)

  @doc """
  Day 12 part 2 is the final-day button: there is nothing to compute.

      iex> p2("anything")
      0
  """
  def p2(_input), do: 0

  @doc """
  `levels` counts block layers above the mundane rooms: no expansion is one
  level, eight expansions are nine.

  Each block (a mundane room, or a recursive room expanded `levels` times) is
  reduced to its ports, the open door cells on its outer edge that lead to
  another door, and the shortest distance between each pair of ports inside
  the block. A block one level up is Dijkstra over the ports of its k x k
  sub-blocks: internal edges from the sub-block tables, 1 step between facing
  doors of neighbours. Memoised per (room, level).

      iex> solve(example_string(0), 1)
      40
      iex> solve(example_string(0), 2)
      222
  """
  def solve(input, levels) do
    rooms = parse(input)
    {blk, _} = block("T", levels, rooms, %{})

    for {{:w, _}, edges} <- blk.dist, {{:e, _}, d} <- edges do
      d
    end
    |> Enum.min()
  end

  def parse(input) do
    input
    |> String.split(~r/\n\s*\n/, trim: true)
    |> Enum.chunk_every(3)
    |> Map.new(fn [h, t, m] ->
      [_, name] = Regex.run(~r/Room "(.)"/, h)
      {name, {lines(t), lines(m)}}
    end)
  end

  defp lines(s),
    do:
      s
      |> String.split("\n", trim: true)
      |> Enum.map(&String.trim/1)
      |> Enum.map(&String.graphemes/1)

  # block: %{size: cells, ports: MapSet, dist: %{port => [{port, d}]}}
  def block(name, level, rooms, memo) do
    case memo do
      %{{^name, ^level} => b} ->
        {b, memo}

      _ ->
        {b, memo} =
          if level == 0,
            do: {mundane(elem(rooms[name], 1)), memo},
            else: composite(name, level, rooms, memo)

        {b, Map.put(memo, {name, level}, b)}
    end
  end

  defp mundane(rows) do
    n = length(rows)

    g =
      for {row, r} <- Enum.with_index(rows),
          {c, col} <- Enum.with_index(row),
          into: %{},
          do: {{r, col}, c}

    doors =
      for o <- 0..(n - 1),
          {port, cell} <- [
            {{:n, o}, {0, o}},
            {{:s, o}, {n - 1, o}},
            {{:w, o}, {o, 0}},
            {{:e, o}, {o, n - 1}}
          ],
          g[cell] == ".",
          do: {port, cell}

    dist =
      for {p, cell} <- doors, into: %{} do
        seen = bfs(g, cell)
        {p, for({q, c2} <- doors, q != p, Map.has_key?(seen, c2), do: {q, seen[c2]})}
      end
      |> Enum.reject(fn {_, l} -> l == [] end)
      |> Map.new()

    %{size: n, ports: MapSet.new(Map.keys(dist)), dist: dist}
  end

  defp bfs(g, s) do
    bfs_loop(g, :queue.from_list([s]), %{s => 0})
  end

  defp bfs_loop(g, q, seen) do
    case :queue.out(q) do
      {:empty, _} ->
        seen

      {{:value, {r, c} = cur}, q} ->
        d = seen[cur]

        {q, seen} =
          for nb <- [{r + 1, c}, {r - 1, c}, {r, c + 1}, {r, c - 1}],
              g[nb] == ".",
              not Map.has_key?(seen, nb),
              reduce: {q, seen} do
            {q, seen} -> {:queue.in(nb, q), Map.put(seen, nb, d + 1)}
          end

        bfs_loop(g, q, seen)
    end
  end

  defp composite(name, level, rooms, memo) do
    t = elem(rooms[name], 0) |> Enum.map(&List.to_tuple/1) |> List.to_tuple()
    k = tuple_size(t)

    {subs, memo} =
      t
      |> Tuple.to_list()
      |> Enum.flat_map(&Tuple.to_list/1)
      |> Enum.uniq()
      |> Enum.reduce({%{}, memo}, fn nm, {acc, memo} ->
        {b, memo} = block(nm, level - 1, rooms, memo)
        {Map.put(acc, nm, b), memo}
      end)

    sub = fn i, j -> subs[elem(elem(t, i), j)] end
    s = subs |> Map.values() |> hd() |> Map.get(:size)

    new_ports =
      for i <- 0..(k - 1),
          {si, sj, side} <- [{i, 0, :w}, {i, k - 1, :e}, {0, i, :n}, {k - 1, i, :s}],
          {^side, o} = p <- sub.(si, sj).ports,
          do: {{side, i * s + o}, {si, sj, p}}

    node_to_port = Map.new(new_ports, fn {np, node} -> {node, np} end)

    nbrs = fn {i, j, p} ->
      b = sub.(i, j)
      internal = for {q, d} <- Map.get(b.dist, p, []), do: {{i, j, q}, d}

      ext =
        case p do
          {:e, o} when j + 1 < k -> [{i, j + 1, {:w, o}}]
          {:w, o} when j > 0 -> [{i, j - 1, {:e, o}}]
          {:s, o} when i + 1 < k -> [{i + 1, j, {:n, o}}]
          {:n, o} when i > 0 -> [{i - 1, j, {:s, o}}]
          _ -> []
        end
        |> Enum.filter(fn {a, b2, q} -> MapSet.member?(sub.(a, b2).ports, q) end)
        |> Enum.map(&{&1, 1})

      internal ++ ext
    end

    dist =
      for {np, node} <- new_ports, into: %{} do
        seen = dijkstra(node, nbrs)

        {np,
         for(
           {node2, d} <- seen,
           node2 != node,
           Map.has_key?(node_to_port, node2),
           do: {node_to_port[node2], d}
         )}
      end
      |> Enum.reject(fn {_, l} -> l == [] end)
      |> Map.new()

    {%{size: s * k, ports: MapSet.new(Map.keys(dist)), dist: dist}, memo}
  end

  defp dijkstra(start, nbrs) do
    dj(:gb_sets.singleton({0, start}), %{}, nbrs)
  end

  defp dj(pq, done, nbrs) do
    if :gb_sets.is_empty(pq) do
      done
    else
      {{d, node}, pq} = :gb_sets.take_smallest(pq)

      if Map.has_key?(done, node) do
        dj(pq, done, nbrs)
      else
        done = Map.put(done, node, d)

        pq =
          Enum.reduce(nbrs.(node), pq, fn {n2, w}, pq ->
            if Map.has_key?(done, n2), do: pq, else: :gb_sets.add({d + w, n2}, pq)
          end)

        dj(pq, done, nbrs)
      end
    end
  end
end
