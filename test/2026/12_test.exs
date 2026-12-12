import AOC

aoc_test 2026, 12, async: true do
  test "p1 real input" do
    assert Y2026.D12.p1(input_string()) == 960_252_079_582_618
  end

  test "p2 real input" do
    assert Y2026.D12.p2(input_string()) == 0
  end
end
