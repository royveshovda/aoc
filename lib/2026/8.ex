import AOC

aoc 2026, 8 do
  @moduledoc """
  https://adventofcode.com/2026/day/8
  """

  @doc """
      iex> p1(example_string(0))
      "dceacbed"
  """
  def p1(input) do
    {seed, start, len} = parse(input)
    password(seed, start, len)
  end

  @doc """
      iex> p2(example_string(0))
      "edebcaac"
  """
  def p2(input) do
    {seed, start, len} = parse(input)
    password(seed, start + 100_000_000_000_000, len)
  end

  def password(seed, start, len) do
    s = :binary.list_to_bin(seed)
    n = byte_size(s)
    for p <- (start - 1)..(start + len - 2), into: "", do: <<char_at(s, n, p)>>
  end

  # 0-indexed position lookup without building the string
  def char_at(s, n, pos) when pos < n, do: :binary.at(s, pos)

  def char_at(s, n, pos) do
    k = step_for(n, pos)
    o = pos - (n + div((k - 1) * k, 2))
    char_at(s, n, 2 * k - 2 - o)
  end

  # smallest k with n + k(k+1)/2 > pos
  defp step_for(n, pos) do
    m = pos - n
    k = max(isqrt(2 * m) - 2, 1)
    adjust(k, m)
  end

  defp adjust(k, m) do
    cond do
      div(k * (k + 1), 2) <= m -> adjust(k + 1, m)
      k > 1 and div((k - 1) * k, 2) > m -> adjust(k - 1, m)
      true -> k
    end
  end

  defp isqrt(0), do: 0

  defp isqrt(x) do
    isqrt_iter(x, x)
  end

  defp isqrt_iter(x, g) do
    ng = div(g + div(x, g), 2)
    if ng >= g, do: g, else: isqrt_iter(x, ng)
  end

  def parse(input) do
    [seed_line | rest] = String.split(input, "\n", trim: true)
    seed = seed_line |> String.split(": ") |> List.last() |> String.trim() |> String.to_charlist()
    [start, len] = rest |> Enum.join(" ") |> AocKit.ints()
    {seed, start, len}
  end
end
