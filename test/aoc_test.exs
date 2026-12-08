defmodule AOC.Tests do
  use ExUnit.Case, async: true
  alias AOC.Helpers

  test "module names and paths" do
    assert Helpers.module_name(2026, 7) == Y2026.D7
    assert Helpers.test_module_name(2026, 7) == Y2026.D7.AOCTest
    assert Helpers.input_path(2026, 7) == "input/2026_7.txt"
    assert Helpers.example_path(2026, 7, 2) == "input/2026_7_example_2.txt"
    assert Helpers.code_path(2026, 7) == "lib/2026/7.ex"
    assert Helpers.test_path(2026, 7) == "test/2026/7_test.exs"
  end

  test "today is the date in AoC's time zone (UTC-5)" do
    expected = DateTime.utc_now() |> DateTime.add(-5 * 3600) |> DateTime.to_date()
    assert Helpers.today() == expected
  end

  test "arguments default to today and accept -y and -d" do
    assert Helpers.parse_args!(["-y", "2024", "-d", "3"]) == [year: 2024, day: 3]
    assert Helpers.parse_args!([])[:day] == Helpers.day()
    assert_raise Mix.Error, fn -> Helpers.parse_args!(["--nope"]) end
  end

  # automation/solve_prompt.md describes this skeleton to the solver word for word
  test "the skeleton has the shape the solver prompt describes" do
    src = Mix.Tasks.Aoc.Gen.solution(2099, 9)
    assert src =~ ~s|aoc 2099, 9 do|
    assert src =~ "https://adventofcode.com/2099/day/9"
    assert src =~ "iex> p1(example_string(0))"
    assert src =~ "iex> p2(example_string(0))"
    assert Code.string_to_quoted!(src)

    assert Mix.Tasks.Aoc.Gen.test(2099, 9) ==
             "import AOC\n\naoc_test 2099, 9, async: true do\nend\n"
  end
end
