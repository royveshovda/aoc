import AOC

aoc_test 2026, 7, async: true do
  test "p1 real input" do
    assert Y2026.D7.p1(input_string()) == "15589,12211"
  end

  test "p2 real input" do
    assert Y2026.D7.p2(input_string()) == "15026,12341"
  end
end
