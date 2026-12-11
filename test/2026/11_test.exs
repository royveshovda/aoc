import AOC

aoc_test 2026, 11, async: true do
  test "p1 real input" do
    assert Y2026.D11.p1(input_string()) == 22_731_085
  end

  test "p2 real input" do
    assert Y2026.D11.p2(input_string()) == 143_417_555_920_076
  end
end
