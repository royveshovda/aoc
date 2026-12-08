defmodule AocKitTest do
  use ExUnit.Case, async: true
  doctest AocKit
  doctest AocKit.Q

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
end
