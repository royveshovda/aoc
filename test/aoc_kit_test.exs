defmodule AocKitTest do
  use ExUnit.Case, async: true
  doctest AocKit
  doctest AocKit.Q
  doctest AocKit.Grid

  alias AocKit.Grid

  alias AocKit.Q

  test "combinations and permutations match itertools counts" do
    assert length(AocKit.combinations(Enum.to_list(1..6), 3)) == 20
    assert AocKit.combinations([1, 2], 3) == []
    assert length(AocKit.permutations(Enum.to_list(1..5))) == 120
    assert AocKit.permutations([:a]) == [[:a]]
  end

  test "fractions stay exact and reduced" do
    third = Q.new(1, 3)
    assert Q.add(third, Q.new(1, 6)) == Q.new(1, 2)
    assert third |> Q.mul(3) |> Q.to_int() == 1
    assert Q.div(7, 2) == Q.new(7, 2)
    assert Q.sub(1, Q.new(1, 4)) == Q.new(3, 4)
    assert Q.neg(Q.new(2, 5)) == Q.new(-2, 5)
    assert Q.zero?(Q.sub(third, third))
    assert Q.integer?(Q.new(4, 2))
    assert Q.compare(Q.new(1, 3), Q.new(1, 2)) == :lt
    assert Enum.max([Q.new(1, 3), Q.new(2, 3), Q.new(1, 2)], Q) == Q.new(2, 3)
    assert to_string(Q.new(-3, 6)) == "-1/2"
    assert_raise ArgumentError, fn -> Q.to_int(third) end
    assert_raise ArithmeticError, fn -> Q.div(1, 0) end
  end

  test "ints and uints" do
    assert AocKit.ints("X is +34,+31 from MWK") == [34, 31]
    assert AocKit.ints("3-5") == [3, -5]
    assert AocKit.uints("3-5") == [3, 5]
  end

  @maze """
  S..#....
  .#.#.##.
  .#...#E.
  ...#....
  """

  test "grid parse, size, find, draw and turns" do
    g = Grid.parse(@maze)
    assert Grid.size(g) == {8, 4}
    assert Grid.find(g, "S") == [{0, 0}]
    assert Grid.draw(g) == String.trim_trailing(@maze)
    assert Grid.draw([{-1, -1}, {1, 0}]) == "#..\n..#"

    for d <- Grid.dirs4() do
      assert d |> Grid.turn_right() |> Grid.turn_left() == d

      assert d |> Grid.turn_right() |> Grid.turn_right() |> Grid.turn_right() |> Grid.turn_right() ==
               d
    end

    assert length(Enum.uniq(Grid.neighbors8({5, 5}))) == 8
    assert Grid.manhattan({1, 2}, {-3, 5}) == 7
  end

  test "bfs and dijkstra agree on a maze" do
    g = Grid.parse(@maze)
    [s] = Grid.find(g, "S")
    [e] = Grid.find(g, "E")
    open = fn p -> Grid.neighbors4(p) |> Enum.filter(&(Map.get(g, &1, "#") != "#")) end
    dist = AocKit.bfs([s], open)
    assert dist[e] == 10
    assert AocKit.bfs_to([s], open, &(&1 == e)) == 10
    assert AocKit.bfs_to([s], open, &(&1 == {9, 9})) == nil
    assert AocKit.dijkstra([s], fn p -> Enum.map(open.(p), &{&1, 1}) end) == dist
    assert AocKit.dijkstra_to([s], fn p -> Enum.map(open.(p), &{&1, 1}) end, &(&1 == e)) == 10
  end

  test "dijkstra uses the costs" do
    # going right costs 1, going down costs 10: the cheap route goes right first
    next = fn {x, y} ->
      [{{x + 1, y}, 1}, {{x, y + 1}, 10}] |> Enum.filter(fn {{a, b}, _} -> a <= 3 and b <= 3 end)
    end

    assert AocKit.dijkstra_to([{0, 0}], next, &(&1 == {3, 3})) == 33
    assert AocKit.dijkstra([{0, 0}], next)[{3, 0}] == 3
  end

  test "iterate skips ahead to the same state as stepping one by one" do
    step = fn {a, b} -> {rem(a * a + b, 101), rem(b + 3, 7)} end
    naive = fn n -> Enum.reduce(1..n//1, {2, 0}, fn _, s -> step.(s) end) end

    for n <- [0, 1, 5, 50, 333, 1000] do
      assert AocKit.iterate({2, 0}, step, n) == naive.(n)
    end

    # key: only the first element decides the future here
    assert AocKit.iterate({0, :x}, fn {a, _} -> {rem(a + 1, 5), a} end, 12, &elem(&1, 0)) ==
             {2, 1}
  end

  test "crt matches brute force, including moduli that are not coprime" do
    for m1 <- 2..9, m2 <- 2..9, a1 <- 0..(m1 - 1), a2 <- 0..(m2 - 1) do
      l = AocKit.lcm(m1, m2)
      brute = Enum.find(0..(l - 1), &(rem(&1, m1) == a1 and rem(&1, m2) == a2))
      expected = if brute, do: {brute, l}, else: nil
      assert AocKit.crt([{a1, m1}, {a2, m2}]) == expected
    end

    assert AocKit.crt([{-1, 5}]) == {4, 5}
  end

  test "mod_inv and lcm" do
    for m <- [7, 11, 97], a <- 1..(m - 1), do: assert(rem(a * AocKit.mod_inv(a, m), m) == 1)
    assert_raise ArgumentError, fn -> AocKit.mod_inv(4, 8) end
    assert AocKit.lcm([2, 3, 4, 5, 6]) == 60
  end

  test "merge_ranges covers the same integers as the union" do
    :rand.seed(:exsss, {1, 2, 3})

    for _ <- 1..200 do
      rs =
        for _ <- 1..6,
            do:
              (
                a = :rand.uniform(40)
                a..(a + :rand.uniform(8) - 1)
              )

      merged = AocKit.merge_ranges(rs)

      assert MapSet.new(Enum.flat_map(merged, &Enum.to_list/1)) ==
               MapSet.new(Enum.flat_map(rs, &Enum.to_list/1))

      assert Enum.sum(Enum.map(merged, &Range.size/1)) ==
               MapSet.size(MapSet.new(Enum.flat_map(rs, &Enum.to_list/1)))

      assert merged
             |> Enum.chunk_every(2, 1, :discard)
             |> Enum.all?(fn [_..b//_, c.._//_] -> c > b + 1 end)
    end

    assert AocKit.merge_ranges([5..1//-1]) == [1..5]
  end

  test "memo caches per key and can be cleared" do
    defmodule Fib do
      def fib(n) when n < 2, do: n
      def fib(n), do: AocKit.memo({:fib, n}, fn -> fib(n - 1) + fib(n - 2) end)
    end

    assert Fib.fib(90) == 2_880_067_194_370_816_120
    Process.put(:calls, 0)

    f = fn ->
      Process.put(:calls, Process.get(:calls) + 1)
      :v
    end

    assert AocKit.memo(:k, f) == :v
    assert AocKit.memo(:k, f) == :v
    assert Process.get(:calls) == 1
    AocKit.memo_clear()
    AocKit.memo(:k, f)
    assert Process.get(:calls) == 2
    assert AocKit.transpose([[1, 2], [3, 4], [5, 6]]) == [[1, 3, 5], [2, 4, 6]]
  end
end
