import AOC

aoc_test 2026, 6, async: true do
  test "p1 real input" do
    assert Y2026.D6.p1(input_string()) == 1352
  end

  test "p2 real input" do
    assert Y2026.D6.p2(input_string()) == "34,55"
  end
end
