import AOC

aoc 2026, 2 do
  @moduledoc """
  https://adventofcode.com/2026/day/2
  """

  @colors ~w(r o y g b v)

  @doc """
      iex> p1("obbvb")
      16
      iex> p1("roygbv")
      11
      iex> p1("vbgyor")
      30
      iex> p1("vvvvvv")
      35
  """
  def p1(input) do
    input
    |> parse()
    |> distances(0)
    |> Enum.sum()
  end

  @doc """
      iex> p2("rybryb")
      32
      iex> p2("vrvbvg")
      33
      iex> p2("groovyyoyo")
      55
      iex> p2("roygbvroygbvroygbv")
      103
  """
  def p2(input) do
    input
    |> parse()
    |> greedy(0)
    |> distances(0)
    |> Enum.sum()
  end

  # Rearrange: at colour `cur`, always take the remaining colour that moves furthest
  # (cur itself = 6, then cur-1 = 5, ..., cur+1 = 1).
  def greedy(program, start) do
    counts = Enum.frequencies(program)
    do_greedy(counts, start, length(program), [])
  end

  defp do_greedy(_counts, _cur, 0, acc), do: Enum.reverse(acc)

  defp do_greedy(counts, cur, n, acc) do
    t =
      0..5
      |> Enum.map(&Integer.mod(cur - &1, 6))
      |> Enum.find(&(Map.get(counts, &1, 0) > 0))

    do_greedy(Map.update!(counts, t, &(&1 - 1)), t, n - 1, [t | acc])
  end

  def parse(input) do
    input
    |> String.trim()
    |> String.graphemes()
    |> Enum.map(fn c -> Enum.find_index(@colors, &(&1 == c)) || raise("bad #{c}") end)
  end

  # Distance travelled for each instruction, starting at colour index `start`.
  def distances(program, start) do
    {ds, _} =
      Enum.map_reduce(program, start, fn t, cur ->
        {Integer.mod(t - cur - 1, 6) + 1, t}
      end)

    ds
  end
end
