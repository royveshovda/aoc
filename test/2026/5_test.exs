import AOC

aoc_test 2026, 5, async: true do
  test "p1 real input" do
    assert Y2026.D5.p1(input_string()) == 26802
  end

  test "p2 real input" do
    assert Y2026.D5.p2(input_string()) == 38_501_760
  end
end
