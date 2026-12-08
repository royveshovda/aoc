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
