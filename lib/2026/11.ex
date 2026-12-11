import AOC

aoc 2026, 11 do
  @moduledoc """
  https://adventofcode.com/2026/day/11

  A one-register program of `acc = acc + X` / `acc = X - acc` steps, each
  optionally guarded by `if acc < Y` / `if acc > Y`. Each branch of a step
  (a shift, a reflection, or the identity when the guard fails) is one-to-one,
  but a guarded step as a whole is not: a moved value can land on one that
  stayed. So the number of inputs mapping to a value is a count, found by
  pushing the whole integer line through and adding the counts where pieces
  overlap.
  """

  @big 10 ** 40

  @doc """
      iex> p1(example_string(0))
      3545
  """
  def p1(input), do: input |> parse() |> run(2026)

  @doc """
      iex> p2(example_string(0))
      40
  """
  def p2(input), do: input |> parse() |> preimage_count(2026)

  def run(prog, acc), do: Enum.reduce(prog, acc, &step/2)

  def step({op, x, cond}, acc) do
    if check(cond, acc), do: apply_op(op, x, acc), else: acc
  end

  defp check(nil, _), do: true
  defp check({:lt, y}, acc), do: acc < y
  defp check({:gt, y}, acc), do: acc > y

  defp apply_op(:add, x, acc), do: acc + x
  defp apply_op(:sub, x, acc), do: x - acc

  # Push the count function c(v) = #{x : f(x) = v} through the program as a
  # list of disjoint {lo, hi, count} intervals, starting from 1 everywhere.
  # Splitting points into separate pieces blows up exponentially; summing
  # the counts of overlapping pieces keeps it to ~150 intervals.
  def preimage_count(prog, target) do
    prog
    |> Enum.reduce([{-@big, @big, 1}], fn {op, x, cond}, ivs ->
      {yes, no} = split(ivs, cond)

      moved =
        Enum.map(yes, fn {a, b, v} ->
          case op do
            :add -> {a + x, b + x, v}
            :sub -> {x - b, x - a, v}
          end
        end)

      combine(moved ++ no)
    end)
    |> Enum.find_value(0, fn {lo, hi, v} -> if lo <= target and target <= hi, do: v end)
  end

  defp split(ivs, nil), do: {ivs, []}
  defp split(ivs, {:lt, y}), do: {clip(ivs, -2 * @big, y - 1), clip(ivs, y, 2 * @big)}
  defp split(ivs, {:gt, y}), do: {clip(ivs, y + 1, 2 * @big), clip(ivs, -2 * @big, y)}

  defp clip(ivs, lo0, hi0) do
    for {lo, hi, v} <- ivs, a = max(lo, lo0), b = min(hi, hi0), a <= b, do: {a, b, v}
  end

  # Sum overlapping weighted intervals with a sweep, then merge equal neighbours.
  defp combine(ivs) do
    ivs
    |> Enum.flat_map(fn {lo, hi, v} -> [{lo, v}, {hi + 1, -v}] end)
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
    |> Enum.map(fn {k, ds} -> {k, Enum.sum(ds)} end)
    |> Enum.sort()
    |> Enum.reduce({[], 0, nil}, fn {pos, d}, {acc, cur, start} ->
      acc = if cur != 0, do: [{start, pos - 1, cur} | acc], else: acc
      {acc, cur + d, pos}
    end)
    |> elem(0)
    |> Enum.reverse()
    |> Enum.reduce([], fn
      {lo, hi, v}, [{plo, phi, v} | rest] when phi + 1 == lo -> [{plo, hi, v} | rest]
      iv, acc -> [iv | acc]
    end)
    |> Enum.reverse()
  end

  def parse(input) do
    input
    |> String.split("\n", trim: true)
    |> Enum.map(fn line ->
      {instr, cond} =
        case String.split(line, " if ") do
          [i] -> {i, nil}
          [i, c] -> {i, parse_cond(c)}
        end

      case Regex.run(~r/^acc = acc \+ (-?\d+)$/, instr) do
        [_, x] ->
          {:add, String.to_integer(x), cond}

        nil ->
          [_, x] = Regex.run(~r/^acc = (-?\d+) - acc$/, instr)
          {:sub, String.to_integer(x), cond}
      end
    end)
  end

  defp parse_cond(c) do
    case Regex.run(~r/^acc ([<>]) (-?\d+)$/, c) do
      [_, "<", y] -> {:lt, String.to_integer(y)}
      [_, ">", y] -> {:gt, String.to_integer(y)}
    end
  end
end
