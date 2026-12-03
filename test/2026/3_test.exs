import AOC

aoc_test 2026, 3, async: true do
  test "p1 real input" do
    assert Y2026.D3.p1(input_string()) == 327
  end

  test "p2 real input" do
    assert Y2026.D3.p2(input_string()) == 1242
  end
end
