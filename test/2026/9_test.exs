import AOC

aoc_test 2026, 9, async: true do
  test "p1 real input" do
    assert Y2026.D9.p1(input_string()) == 7_925_609_561
  end

  test "p2 real input" do
    assert Y2026.D9.p2(input_string()) == 8_668_446_421
  end
end
