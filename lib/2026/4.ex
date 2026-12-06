import AOC

aoc 2026, 4 do
  @moduledoc """
  https://adventofcode.com/2026/day/4
  """

  @doc """
      iex> p1(example_string(0))
      16
  """
  def p1(input) do
    input |> parse() |> Enum.map(&min_period/1) |> Enum.sum()
  end

  @doc """
      iex> p2(example_string(1))
      16
  """
  def p2(input) do
    s = input |> String.replace(~r/\s/, "")
    n = byte_size(s)
    Enum.find(1..n, fn p -> period_ok?(s, n, p) end)
  end

  defp period_ok?(s, n, p), do: check(s, n, p, 0, %{})

  defp check(_s, n, _p, i, _acc) when i >= n, do: true

  defp check(s, n, p, i, acc) do
    c = :binary.at(s, i)

    if c == ?? do
      check(s, n, p, i + 1, acc)
    else
      k = rem(i, p)

      case acc do
        %{^k => ^c} -> check(s, n, p, i + 1, acc)
        %{^k => _} -> false
        _ -> check(s, n, p, i + 1, Map.put(acc, k, c))
      end
    end
  end

  def parse(input) do
    input
    |> String.split("\n", trim: true)
    |> Enum.map(&String.graphemes/1)
  end

  def min_period(chars) do
    n = length(chars)
    indexed = Enum.with_index(chars)
    Enum.find(1..n, fn p -> consistent?(indexed, p) end)
  end

  defp consistent?(indexed, p) do
    indexed
    |> Enum.reject(fn {c, _} -> c == "?" end)
    |> Enum.reduce_while(%{}, fn {c, i}, acc ->
      k = rem(i, p)

      case Map.get(acc, k) do
        nil -> {:cont, Map.put(acc, k, c)}
        ^c -> {:cont, acc}
        _ -> {:halt, :bad}
      end
    end)
    |> Kernel.!=(:bad)
  end
end
