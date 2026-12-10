import AOC

aoc_test 2026, 10, async: true do
  test "p1 real input" do
    assert Y2026.D10.p1(input_string()) == 41_269_702_656
  end

  test "p2 real input" do
    assert Y2026.D10.p2(input_string()) == 965_580_000
  end
end
