defmodule AocKit do
  @moduledoc """
  Small helpers that Python has built in and Elixir does not, so a solution
  or a scratch script can stay in Elixir.

      import AocKit
      ints("x=3, y=-7")          #=> [3, -7]
      combinations([1, 2, 3], 2) #=> [[1, 2], [1, 3], [2, 3]]

  Exact fractions are in `AocKit.Q`.
  """

  @doc """
  Every integer in a string, in order. A `-` directly before a digit makes it
  negative, so a range like `3-5` gives `[3, -5]`: use `uints/1` there.

      iex> AocKit.ints("p=+34,-31 v=7")
      [34, -31, 7]
  """
  def ints(s), do: ~r/-?\d+/ |> Regex.scan(s) |> Enum.map(fn [m] -> String.to_integer(m) end)

  @doc """
  Every run of digits in a string as a non-negative integer.

      iex> AocKit.uints("3-5,10-12")
      [3, 5, 10, 12]
  """
  def uints(s), do: ~r/\d+/ |> Regex.scan(s) |> Enum.map(fn [m] -> String.to_integer(m) end)

  @doc """
  All `k`-element combinations of `list`, in the order Python's
  `itertools.combinations` gives them.

      iex> AocKit.combinations([1, 2, 3], 2)
      [[1, 2], [1, 3], [2, 3]]
  """
  def combinations(_list, 0), do: [[]]
  def combinations([], _k), do: []

  def combinations([h | t], k),
    do: Enum.map(combinations(t, k - 1), &[h | &1]) ++ combinations(t, k)

  @doc """
  All orderings of `list`, in the order Python's `itertools.permutations`
  gives them.

      iex> AocKit.permutations([1, 2, 3])
      [[1, 2, 3], [1, 3, 2], [2, 1, 3], [2, 3, 1], [3, 1, 2], [3, 2, 1]]
  """
  def permutations([]), do: [[]]

  def permutations(list) do
    list
    |> Enum.with_index()
    |> Enum.flat_map(fn {x, i} ->
      Enum.map(permutations(List.delete_at(list, i)), &[x | &1])
    end)
  end

  # ---- Search -------------------------------------------------------------

  @doc """
  Breadth-first search from a list of start states. `next` returns the
  neighbouring states of a state. Returns `%{state => steps}` for every
  reachable state.

      iex> next = fn x -> Enum.filter([x - 1, x + 1], &(&1 in 0..5)) end
      iex> AocKit.bfs([0], next)[5]
      5
  """
  def bfs(starts, next) do
    queue = :queue.from_list(starts)
    seen = Map.new(starts, &{&1, 0})
    bfs_loop(queue, seen, next, nil)
  end

  @doc """
  Steps from the nearest start to the first state where `goal?` holds, or
  `nil`. Stops as soon as it is found.

      iex> AocKit.bfs_to([1], fn x -> [x * 2, x + 1] end, &(&1 == 10))
      4
  """
  def bfs_to(starts, next, goal?) do
    case Enum.find(starts, goal?) do
      nil -> bfs_loop(:queue.from_list(starts), Map.new(starts, &{&1, 0}), next, goal?)
      _ -> 0
    end
  end

  defp bfs_loop(queue, seen, next, goal?) do
    case :queue.out(queue) do
      {:empty, _} ->
        if goal?, do: nil, else: seen

      {{:value, s}, queue} ->
        d = Map.fetch!(seen, s) + 1

        next.(s)
        |> Enum.reduce_while({queue, seen}, fn n, {q, sn} ->
          cond do
            Map.has_key?(sn, n) -> {:cont, {q, sn}}
            goal? && goal?.(n) -> {:halt, {:found, d}}
            true -> {:cont, {:queue.in(n, q), Map.put(sn, n, d)}}
          end
        end)
        |> case do
          {:found, d} -> d
          {queue, seen} -> bfs_loop(queue, seen, next, goal?)
        end
    end
  end

  @doc """
  Dijkstra from a list of start states. `next` returns `{state, cost}`
  pairs with costs >= 0. Returns `%{state => lowest cost}` for every
  reachable state.

      iex> next = fn :a -> [b: 1, c: 5]; :b -> [c: 1]; :c -> [] end
      iex> AocKit.dijkstra([:a], next)
      %{a: 0, b: 1, c: 2}
  """
  def dijkstra(starts, next) do
    dijkstra_loop(:gb_sets.from_list(Enum.map(starts, &{0, &1})), %{}, next, nil)
  end

  @doc """
  Lowest cost from a start to the first state where `goal?` holds, or `nil`.

      iex> next = fn :a -> [b: 1, c: 5]; :b -> [c: 1]; :c -> [] end
      iex> AocKit.dijkstra_to([:a], next, &(&1 == :c))
      2
  """
  def dijkstra_to(starts, next, goal?) do
    dijkstra_loop(:gb_sets.from_list(Enum.map(starts, &{0, &1})), %{}, next, goal?)
  end

  defp dijkstra_loop(pq, done, next, goal?) do
    if :gb_sets.is_empty(pq) do
      if goal?, do: nil, else: done
    else
      {{d, s}, pq} = :gb_sets.take_smallest(pq)

      cond do
        Map.has_key?(done, s) ->
          dijkstra_loop(pq, done, next, goal?)

        goal? && goal?.(s) ->
          d

        true ->
          done = Map.put(done, s, d)

          pq =
            Enum.reduce(next.(s), pq, fn {n, c}, pq ->
              if Map.has_key?(done, n), do: pq, else: :gb_sets.add({d + c, n}, pq)
            end)

          dijkstra_loop(pq, done, next, goal?)
      end
    end
  end

  # ---- Long simulations ----------------------------------------------------

  @doc """
  The state after `n` applications of `step`, skipping ahead once the
  states repeat. `key` maps a state to what decides its future (default:
  the whole state). For "after 1_000_000_000 rounds" puzzles.

      iex> AocKit.iterate(1, fn x -> rem(x * 3, 7) end, 1_000_000_000)
      rem(Integer.pow(3, rem(1_000_000_000, 6)), 7)
  """
  def iterate(state, step, n, key \\ & &1), do: iterate(state, step, n, key, 0, %{}, %{})

  defp iterate(state, _step, n, _key, i, _seen, _hist) when i == n, do: state

  defp iterate(state, step, n, key, i, seen, hist) do
    k = key.(state)

    case seen do
      %{^k => j} ->
        Map.fetch!(hist, j + rem(n - j, i - j))

      _ ->
        iterate(step.(state), step, n, key, i + 1, Map.put(seen, k, i), Map.put(hist, i, state))
    end
  end

  # ---- Number theory -------------------------------------------------------

  @doc """
      iex> AocKit.lcm([4, 6, 10])
      60
  """
  def lcm(list) when is_list(list), do: Enum.reduce(list, 1, &lcm/2)
  def lcm(a, b), do: div(abs(a * b), Integer.gcd(a, b))

  @doc """
  The inverse of `a` modulo `m`; raises if there is none.

      iex> AocKit.mod_inv(3, 11)
      4
  """
  def mod_inv(a, m) do
    case egcd(Integer.mod(a, m), m) do
      {1, x, _} -> Integer.mod(x, m)
      _ -> raise ArgumentError, "#{a} has no inverse modulo #{m}"
    end
  end

  defp egcd(a, 0), do: {a, 1, 0}

  defp egcd(a, b) do
    {g, x, y} = egcd(b, rem(a, b))
    {g, y, x - div(a, b) * y}
  end

  @doc """
  The smallest `x >= 0` with `x ≡ a (mod m)` for every `{a, m}`, as
  `{x, lcm of the moduli}`, or `nil` if the conditions contradict each
  other. The moduli need not be coprime (Chinese remainder theorem).

      iex> AocKit.crt([{2, 3}, {3, 5}, {2, 7}])
      {23, 105}
  """
  def crt(conds) do
    Enum.reduce_while(conds, {0, 1}, fn {a, m}, {x, mm} ->
      g = Integer.gcd(mm, m)

      if rem(Integer.mod(a - x, m), g) != 0 do
        {:halt, nil}
      else
        # x + mm * t ≡ a (mod m)  =>  t ≡ (a - x) / g * inv(mm / g) (mod m / g)
        m2 = div(m, g)

        t =
          if m2 == 1,
            do: 0,
            else: Integer.mod(div(Integer.mod(a - x, m), g) * mod_inv(div(mm, g), m2), m2)

        l = mm * m2
        {:cont, {Integer.mod(x + mm * t, l), l}}
      end
    end)
  end

  # ---- Lists and ranges ----------------------------------------------------

  @doc """
  Sorts integer ranges and merges the ones that overlap or touch.
  Sum `Range.size/1` over the result to count the covered integers.

      iex> AocKit.merge_ranges([10..14, 3..5, 16..20, 12..18, 6..7])
      [3..7, 10..20]
  """
  def merge_ranges(ranges) do
    ranges
    |> Enum.map(fn a..b//_ -> min(a, b)..max(a, b) end)
    |> Enum.sort_by(& &1.first)
    |> Enum.reduce([], fn
      a..b//_, [pa..pb//_ | rest] when a <= pb + 1 -> [pa..max(pb, b) | rest]
      r, acc -> [r | acc]
    end)
    |> Enum.reverse()
  end

  @doc """
  Rows become columns. Rows of different length are cut to the shortest.

      iex> AocKit.transpose([[1, 2, 3], [4, 5, 6]])
      [[1, 4], [2, 5], [3, 6]]
  """
  def transpose(rows), do: Enum.zip_with(rows, & &1)

  # ---- Memoisation ---------------------------------------------------------

  @doc """
  Returns the cached value for `key`, or runs `fun` and caches its result.
  The cache is an ETS table owned by the calling process, so it suits
  recursive functions in one solution run and disappears with the process.
  Put every argument that matters in `key`, and a tag that names the
  function.

      iex> AocKit.memo({:sq, 4}, fn -> 4 * 4 end)
      16
  """
  def memo(key, fun) do
    tab = memo_table()

    case :ets.lookup(tab, key) do
      [{_, v}] ->
        v

      [] ->
        v = fun.()
        :ets.insert(tab, {key, v})
        v
    end
  end

  @doc "Forgets everything `memo/2` cached in this process."
  def memo_clear do
    :ets.delete_all_objects(memo_table())
    :ok
  end

  defp memo_table do
    case Process.get({__MODULE__, :memo}) do
      nil ->
        tab = :ets.new(__MODULE__, [:set, :private])
        Process.put({__MODULE__, :memo}, tab)
        tab

      tab ->
        tab
    end
  end
end

defmodule AocKit.Q do
  @moduledoc """
  Exact fractions, like Python's `fractions.Fraction`. Always reduced, with a
  positive denominator. Every operation also takes plain integers.

      alias AocKit.Q
      Q.new(1, 3) |> Q.add(Q.new(1, 6)) #=> #Q<1/2>
      Q.div(7, 2) |> Q.mul(2) |> Q.to_int() #=> 7
  """
  import Kernel, except: [div: 2]
  defstruct n: 0, d: 1

  @doc """
      iex> AocKit.Q.new(6, -4)
      #Q<-3/2>
  """
  def new(n, d \\ 1)
  def new(_n, 0), do: raise(ArithmeticError, "fraction with denominator 0")

  def new(n, d) when is_integer(n) and is_integer(d) do
    g = Integer.gcd(n, d)
    s = if d < 0, do: -1, else: 1
    %__MODULE__{n: s * Kernel.div(n, g), d: s * Kernel.div(d, g)}
  end

  def new(%__MODULE__{} = q, 1), do: q

  defp q(%__MODULE__{} = q), do: q
  defp q(n) when is_integer(n), do: %__MODULE__{n: n, d: 1}

  def add(a, b), do: with(a = q(a), b = q(b), do: new(a.n * b.d + b.n * a.d, a.d * b.d))
  def sub(a, b), do: add(a, neg(b))
  def mul(a, b), do: with(a = q(a), b = q(b), do: new(a.n * b.n, a.d * b.d))
  def div(a, b), do: with(a = q(a), b = q(b), do: new(a.n * b.d, a.d * b.n))
  def neg(a), do: with(a = q(a), do: %__MODULE__{a | n: -a.n})

  def zero?(a), do: q(a).n == 0
  def integer?(a), do: q(a).d == 1

  @doc "`:lt`, `:eq` or `:gt`, so it works with `Enum.sort/2` and `Enum.max/2` (pass `AocKit.Q`)."
  def compare(a, b) do
    a = q(a)
    b = q(b)
    x = a.n * b.d
    y = b.n * a.d

    cond do
      x < y -> :lt
      x > y -> :gt
      true -> :eq
    end
  end

  @doc "The integer value; raises if the fraction is not a whole number."
  def to_int(a) do
    case q(a) do
      %{n: n, d: 1} -> n
      other -> raise ArgumentError, "#{inspect(other)} is not a whole number"
    end
  end

  def to_float(a), do: with(a = q(a), do: a.n / a.d)

  defimpl Inspect do
    def inspect(%{n: n, d: 1}, _), do: "#Q<#{n}>"
    def inspect(%{n: n, d: d}, _), do: "#Q<#{n}/#{d}>"
  end

  defimpl String.Chars do
    def to_string(%{n: n, d: 1}), do: Integer.to_string(n)
    def to_string(%{n: n, d: d}), do: "#{n}/#{d}"
  end
end

defmodule AocKit.Grid do
  @moduledoc """
  Grids as maps `%{{x, y} => value}`: `x` is the column and `y` the row, both
  from 0, with `y` growing downwards. Directions are `{dx, dy}` vectors.

      alias AocKit.Grid
      g = Grid.parse(input)
      [start] = Grid.find(g, "S")
      Grid.neighbors4(start) |> Enum.filter(&(Map.get(g, &1) == "."))
  """

  @doc """
  Parses lines of characters. `fun` maps each character (default: keep it).

      iex> AocKit.Grid.parse("ab\\n.#\\n")
      %{{0, 0} => "a", {1, 0} => "b", {0, 1} => ".", {1, 1} => "#"}
      iex> AocKit.Grid.parse("12\\n34", &String.to_integer/1)[{1, 1}]
      4
  """
  def parse(input, fun \\ & &1) do
    for {line, y} <- input |> String.split("\n", trim: true) |> Enum.with_index(),
        {c, x} <- line |> String.graphemes() |> Enum.with_index(),
        into: %{},
        do: {{x, y}, fun.(c)}
  end

  @doc "Width and height of a parsed grid: `{w, h}`."
  def size(grid) do
    {mx, my} =
      grid |> Map.keys() |> Enum.reduce({0, 0}, fn {x, y}, {a, b} -> {max(a, x), max(b, y)} end)

    {mx + 1, my + 1}
  end

  @doc """
  The positions holding `value`, sorted by row, then column.

      iex> AocKit.Grid.parse("#.\\n.#") |> AocKit.Grid.find("#")
      [{0, 0}, {1, 1}]
  """
  def find(grid, value) do
    for({p, ^value} <- grid, do: p) |> Enum.sort_by(fn {x, y} -> {y, x} end)
  end

  @doc "Right, down, left, up: clockwise on screen."
  def dirs4, do: [{1, 0}, {0, 1}, {-1, 0}, {0, -1}]

  @doc "The eight directions around a cell, clockwise from right."
  def dirs8, do: [{1, 0}, {1, 1}, {0, 1}, {-1, 1}, {-1, 0}, {-1, -1}, {0, -1}, {1, -1}]

  def add({x, y}, {dx, dy}), do: {x + dx, y + dy}

  @doc """
      iex> AocKit.Grid.neighbors4({0, 0})
      [{1, 0}, {0, 1}, {-1, 0}, {0, -1}]
  """
  def neighbors4(p), do: Enum.map(dirs4(), &add(p, &1))
  def neighbors8(p), do: Enum.map(dirs8(), &add(p, &1))

  @doc """
  Clockwise on screen (y down): right becomes down.

      iex> AocKit.Grid.turn_right({1, 0})
      {0, 1}
  """
  def turn_right({dx, dy}), do: {-dy, dx}

  @doc """
      iex> AocKit.Grid.turn_left({1, 0})
      {0, -1}
  """
  def turn_left({dx, dy}), do: {dy, -dx}

  def manhattan({x1, y1}, {x2, y2}), do: abs(x1 - x2) + abs(y1 - y2)

  @doc """
  Text picture of a grid map, or of a set or list of positions (`#` on
  `.`), over the bounding box of its positions. For debugging.

      iex> AocKit.Grid.draw(MapSet.new([{0, 0}, {2, 1}]))
      "#..\\n..#"
  """
  def draw(grid) when is_map(grid) and not is_struct(grid), do: draw(grid, &to_string/1)
  def draw(points), do: draw(Map.new(points, &{&1, "#"}), & &1)

  defp draw(grid, show) do
    {xs, ys} = grid |> Map.keys() |> Enum.unzip()
    {x0, x1} = Enum.min_max(xs)
    {y0, y1} = Enum.min_max(ys)

    Enum.map_join(y0..y1, "\n", fn y ->
      Enum.map_join(x0..x1, fn x ->
        case Map.fetch(grid, {x, y}) do
          {:ok, v} -> show.(v)
          :error -> "."
        end
      end)
    end)
  end
end
