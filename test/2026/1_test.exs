import AOC

aoc_test 2026, 1, async: true do
  test "p1 real input" do
    assert Y2026.D1.p1(input_string()) == 39_288_496
  end

  test "p2 real input" do
    assert Y2026.D1.p2(input_string()) == 102_181_716
  end
end
