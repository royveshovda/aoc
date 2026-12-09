import AOC

aoc_test 2026, 8, async: true do
  test "p1 real input" do
    assert Y2026.D8.p1(input_string()) == "qvbdtwnjwqjdtwqv"
  end

  test "p2 real input" do
    assert Y2026.D8.p2(input_string()) == "vbwtwnjvbdtqwnjv"
  end
end
