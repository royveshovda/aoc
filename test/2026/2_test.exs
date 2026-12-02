import AOC

aoc_test 2026, 2, async: true do
  test "p1 real input" do
    assert Y2026.D2.p1(input_string()) == 3930
  end

  test "p2 real input" do
    assert Y2026.D2.p2(input_string()) == 6433
  end
end
