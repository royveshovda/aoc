import AOC

aoc_test 2026, 4, async: true do
  test "p1 real input" do
    assert Y2026.D4.p1(input_string()) == 8039
  end

  test "p2 real input" do
    assert Y2026.D4.p2(input_string()) == 1765
  end
end
