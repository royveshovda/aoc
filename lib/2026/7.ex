import AOC

aoc 2026, 7 do
  @moduledoc """
  https://adventofcode.com/2026/day/7
  """

  @doc """
      iex> p1(example_string(0))
      "10185,13797"
  """
  def p1(input) do
    defs = parse(input)
    {{x, y}, _} = resolve("SHOVEL", defs, %{})
    "#{x},#{y}"
  end

  @doc """
      iex> locate(example_string(0), "SHOVEL")
      "10185,13797"

      iex> locate("A is at 0,0\\nB is between A and C\\nC is +4,+2 from B", "C")
      "8,4"
  """
  def p2(input), do: locate(input, "X")

  # Part 2: the system has cycles and constraints in every direction, so solve
  # it as a linear system (Gauss-Jordan over rationals). x and y share the
  # coefficients, so each equation carries a pair of constants.
  def locate(input, name) do
    pivots =
      input
      |> String.split("\n", trim: true)
      |> Enum.map(&equation/1)
      |> Enum.reduce(%{}, &add_equation/2)

    {row, {cx, cy}} = Map.fetch!(pivots, name)
    if map_size(row) != 1, do: raise("#{name} is not determined")
    "#{to_int(cx)},#{to_int(cy)}"
  end

  defp to_int({n, 1}), do: n

  defp equation(line) do
    one = {1, 1}

    cond do
      m = Regex.run(~r/^(\w+) is at (-?\d+),(-?\d+)$/, line) ->
        [_, n, x, y] = m
        {%{n => one}, {{int(x), 1}, {int(y), 1}}}

      m = Regex.run(~r/^(\w+) is ([+-]\d+),([+-]\d+) from (\w+)$/, line) ->
        [_, n, dx, dy, o] = m
        {%{n => one} |> addc(o, {-1, 1}), {{int(dx), 1}, {int(dy), 1}}}

      m = Regex.run(~r/^(\w+) is between (\w+) and (\w+)$/, line) ->
        [_, n, a, b] = m
        {%{n => {2, 1}} |> addc(a, {-1, 1}) |> addc(b, {-1, 1}), {{0, 1}, {0, 1}}}
    end
  end

  defp addc(row, k, v) do
    nv = radd(Map.get(row, k, {0, 1}), v)
    if zero?(nv), do: Map.delete(row, k), else: Map.put(row, k, nv)
  end

  # row1 - f * row2
  defp sub_row({r1, c1}, f, {r2, c2}) do
    r = Enum.reduce(r2, r1, fn {k, v}, acc -> addc(acc, k, rneg(rmul(f, v))) end)
    {r, csub(c1, cmul(f, c2))}
  end

  defp add_equation(eq, pivots) do
    {row, _} = eq

    {row, c} =
      row
      |> Map.keys()
      |> Enum.filter(&Map.has_key?(pivots, &1))
      |> Enum.reduce(eq, fn k, {r, _} = acc ->
        case Map.fetch(r, k) do
          {:ok, f} -> sub_row(acc, f, Map.fetch!(pivots, k))
          :error -> acc
        end
      end)

    case Enum.at(row, 0) do
      nil ->
        if c != {{0, 1}, {0, 1}}, do: raise("inconsistent")
        pivots

      {k, f} ->
        inv = rdiv({1, 1}, f)
        prow = {Map.new(row, fn {kk, v} -> {kk, rmul(v, inv)} end), cmul(inv, c)}

        pivots
        |> Map.new(fn {pk, {pr, _} = p} ->
          case Map.fetch(pr, k) do
            {:ok, g} -> {pk, sub_row(p, g, prow)}
            :error -> {pk, p}
          end
        end)
        |> Map.put(k, prow)
    end
  end

  defp norm({_, 0}), do: raise("div by zero")
  defp norm({n, d}) when d < 0, do: norm({-n, -d})

  defp norm({n, d}) do
    g = Integer.gcd(n, d)
    {div(n, g), div(d, g)}
  end

  defp radd({a, b}, {c, d}), do: norm({a * d + c * b, b * d})
  defp rmul({a, b}, {c, d}), do: norm({a * c, b * d})
  defp rdiv({a, b}, {c, d}), do: norm({a * d, b * c})
  defp rneg({a, b}), do: {-a, b}
  defp zero?({n, _}), do: n == 0
  defp cmul(f, {x, y}), do: {rmul(f, x), rmul(f, y)}
  defp csub({a, b}, {c, d}), do: {radd(a, rneg(c)), radd(b, rneg(d))}

  def parse(input) do
    input
    |> String.split("\n", trim: true)
    |> Map.new(fn line ->
      cond do
        m = Regex.run(~r/^(\w+) is at (-?\d+),(-?\d+)$/, line) ->
          [_, n, x, y] = m
          {n, {:at, String.to_integer(x), String.to_integer(y)}}

        m = Regex.run(~r/^(\w+) is ([+-]\d+),([+-]\d+) from (\w+)$/, line) ->
          [_, n, dx, dy, o] = m
          {n, {:from, o, int(dx), int(dy)}}

        m = Regex.run(~r/^(\w+) is between (\w+) and (\w+)$/, line) ->
          [_, n, a, b] = m
          {n, {:between, a, b}}
      end
    end)
  end

  defp int("+" <> s), do: String.to_integer(s)
  defp int(s), do: String.to_integer(s)

  def resolve(name, defs, memo) do
    case memo do
      %{^name => v} ->
        {v, memo}

      _ ->
        {v, memo} =
          case Map.fetch!(defs, name) do
            {:at, x, y} ->
              {{x, y}, memo}

            {:from, o, dx, dy} ->
              {{x, y}, memo} = resolve(o, defs, memo)
              {{x + dx, y + dy}, memo}

            {:between, a, b} ->
              {{ax, ay}, memo} = resolve(a, defs, memo)
              {{bx, by}, memo} = resolve(b, defs, memo)
              sx = ax + bx
              sy = ay + by
              if rem(sx, 2) != 0 or rem(sy, 2) != 0, do: raise("odd midpoint #{name}")
              {{div(sx, 2), div(sy, 2)}, memo}
          end

        {v, Map.put(memo, name, v)}
    end
  end
end
