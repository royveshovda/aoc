import AOC

aoc 2026, 9 do
  @moduledoc """
  https://adventofcode.com/2026/day/9
  """

  # shape => {up, down, left, right}
  @shapes %{
    "|" => {true, true, false, false},
    "-" => {false, false, true, true},
    "F" => {false, true, false, true},
    "7" => {false, true, true, false},
    "L" => {true, false, false, true},
    "J" => {true, false, true, false}
  }
  @cost %{"|" => 2, "-" => 3, "F" => 5, "7" => 7, "L" => 11, "J" => 13}
  @all Map.keys(@shapes)
  @dirs [{0, -1, 0, 1}, {0, 1, 1, 0}, {-1, 0, 2, 3}, {1, 0, 3, 2}]

  @doc """
      iex> p1(example_string(0))
      290521

      iex> p1(example_string(5))
      50104

      iex> p1(example_string(6))
      1853455
  """
  def p1(input) do
    input |> parse() |> deduce() |> score()
  end

  @doc """
      iex> p2(example_string(0))
      662985

      iex> p2(example_string(6))
      2663193
  """
  def p2(input) do
    grid = parse(input)
    cells = for {p, c} <- grid, c != "#", do: p
    cellset = MapSet.new(cells)

    adj =
      Map.new(cells, fn {x, y} = p ->
        es =
          for {dx, dy, _, _} <- @dirs, q = {x + dx, y + dy}, MapSet.member?(cellset, q),
              do: ekey(p, q)

        {p, es}
      end)

    st = %{edges: %{}, ends: %{}, on: 0, n: length(cells), adj: adj}

    # fix known shapes (as given; p1 deduction is implied by propagation)
    {st, queue} =
      Enum.reduce(grid, {st, []}, fn
        {_, c}, acc when c in ["#", "."] -> acc
        {{x, y} = p, c}, {st, q} ->
          conn = @shapes[c]

          Enum.reduce(@dirs, {st, q}, fn {dx, dy, i, _}, {st, q} ->
            nb = {x + dx, y + dy}
            want = elem(conn, i)

            cond do
              MapSet.member?(cellset, nb) ->
                case set_edge(st, ekey(p, nb), if(want, do: :on, else: :off)) do
                  {:ok, st, more} -> {st, more ++ q}
                  :fail -> raise "contradiction"
                end

              want ->
                raise "contradiction"

              true ->
                {st, q}
            end
          end)
      end)

    {:ok, st} = solve(st, queue ++ cells)

    cells
    |> Enum.map(fn p ->
      shape = shape_of(st, p)
      {x, y} = p
      @cost[shape] * (1 + y + 1000 * x)
    end)
    |> Enum.sum()
  end

  defp ekey(p, q) when p < q, do: {p, q}
  defp ekey(p, q), do: {q, p}

  defp shape_of(st, {x, y} = p) do
    conn =
      for {dx, dy, _, _} <- @dirs do
        Map.get(st.edges, ekey(p, {x + dx, y + dy})) == :on
      end
      |> List.to_tuple()

    [{s, _}] = Enum.filter(@shapes, fn {_, c} -> c == conn end)
    s
  end

  # returns {:ok, st, cells_to_recheck} | :fail
  defp set_edge(st, {a, b} = e, val) do
    case Map.get(st.edges, e) do
      ^val ->
        {:ok, st, []}

      nil when val == :off ->
        {:ok, %{st | edges: Map.put(st.edges, e, :off)}, [a, b]}

      nil ->
        oa = Map.get(st.ends, a, a)
        ob = Map.get(st.ends, b, b)
        on = st.on + 1

        if oa == b do
          # closing a loop
          if on == st.n do
            {:ok, %{st | edges: Map.put(st.edges, e, :on), on: on}, [a, b]}
          else
            :fail
          end
        else
          ends = st.ends
          ends = if oa != a, do: Map.delete(ends, a), else: ends
          ends = if ob != b, do: Map.delete(ends, b), else: ends
          ends = ends |> Map.put(oa, ob) |> Map.put(ob, oa)
          st = %{st | edges: Map.put(st.edges, e, :on), on: on, ends: ends}
          # forbid premature closure
          ce = ekey(oa, ob)

          if on + 1 < st.n and Map.has_key?(st.adj, oa) and ce in st.adj[oa] and
               Map.get(st.edges, ce) == nil do
            {:ok, %{st | edges: Map.put(st.edges, ce, :off)}, [a, b, oa, ob]}
          else
            {:ok, st, [a, b]}
          end
        end

      _ ->
        :fail
    end
  end

  defp propagate2(st, []), do: {:ok, st}

  defp propagate2(st, [p | rest]) do
    es = st.adj[p]
    on = Enum.count(es, &(Map.get(st.edges, &1) == :on))
    unk = Enum.filter(es, &(Map.get(st.edges, &1) == nil))

    cond do
      on > 2 -> :fail
      on + length(unk) < 2 -> :fail
      unk == [] -> propagate2(st, rest)
      on == 2 -> set_all(st, unk, :off, rest)
      on + length(unk) == 2 -> set_all(st, unk, :on, rest)
      true -> propagate2(st, rest)
    end
  end

  defp set_all(st, [], _, rest), do: propagate2(st, rest)

  defp set_all(st, [e | es], val, rest) do
    case set_edge(st, e, val) do
      {:ok, st, more} -> set_all(st, es, val, more ++ rest)
      :fail -> :fail
    end
  end

  defp solve(st, queue) do
    case propagate2(st, queue) do
      :fail ->
        :fail

      {:ok, st} ->
        if st.on == st.n do
          {:ok, st}
        else
          # branch on an unknown edge at a fragment endpoint
          case pick(st) do
            nil ->
              :fail

            {e, {a, b}} ->
              with :fail <- try_edge(st, e, :on, [a, b]) do
                try_edge(st, e, :off, [a, b])
              end
          end
        end
    end
  end

  defp try_edge(st, e, val, cells) do
    case set_edge(st, e, val) do
      :fail -> :fail
      {:ok, st, more} -> solve(st, more ++ cells)
    end
  end

  defp pick(st) do
    Enum.find_value(st.ends, fn {p, _} ->
      Enum.find_value(st.adj[p], fn e ->
        if Map.get(st.edges, e) == nil, do: {e, e}
      end)
    end)
  end

  def parse(input) do
    input
    |> String.split("\n", trim: true)
    |> Enum.with_index()
    |> Enum.flat_map(fn {row, y} ->
      row
      |> String.graphemes()
      |> Enum.with_index()
      |> Enum.map(fn {c, x} -> {{x, y}, c} end)
    end)
    |> Map.new()
  end

  # domains: pos => list of possible shapes; obstruction => :wall
  def deduce(grid) do
    doms =
      Map.new(grid, fn
        {p, "#"} -> {p, :wall}
        {p, "."} -> {p, @all}
        {p, c} -> {p, [c]}
      end)

    propagate(doms, Map.keys(doms))
  end

  defp propagate(doms, []), do: doms

  defp propagate(doms, [p | rest]) do
    case Map.get(doms, p) do
      :wall ->
        propagate(doms, rest)

      dom ->
        {x, y} = p

        new =
          Enum.filter(dom, fn s ->
            conn = @shapes[s]

            Enum.all?(@dirs, fn {dx, dy, i, j} ->
              c = elem(conn, i)

              case Map.get(doms, {x + dx, y + dy}) do
                nil -> not c
                :wall -> not c
                nd -> Enum.any?(nd, fn t -> elem(@shapes[t], j) == c end)
              end
            end)
          end)

        if length(new) == length(dom) do
          propagate(doms, rest)
        else
          nbrs = for {dx, dy, _, _} <- @dirs, Map.has_key?(doms, {x + dx, y + dy}), do: {x + dx, y + dy}
          propagate(Map.put(doms, p, new), nbrs ++ rest)
        end
    end
  end

  def score(doms) do
    doms
    |> Enum.map(fn
      {{x, y}, [s]} -> @cost[s] * (1 + y + 1000 * x)
      _ -> 0
    end)
    |> Enum.sum()
  end
end
