# Advent of Code in Elixir

My [Advent of Code](https://adventofcode.com) solutions in Elixir, 2015 to
2026, built on [advent_of_code_utils](https://hexdocs.pm/advent_of_code_utils/).
Since 2026 an unattended runner solves each day as it unlocks and opens a
pull request for review (see [automation/](automation/README.md)).

## Years

| Year | Solutions | Notes |
|---|---|---|
| 2026 | [lib/2026](lib/2026) | Solved by the [unattended runner](automation/README.md), one PR per day |
| 2025 | [lib/2025](lib/2025) | 12 puzzles |
| 2024 | [lib/2024](lib/2024) | [2024.md](2024.md) |
| 2023 | [lib/2023](lib/2023) | [2023.md](2023.md) |
| 2022 | [lib/2022](lib/2022) | [2022.md](2022.md) |
| 2021 | [lib/2021](lib/2021) | [2021.md](2021.md), Livebook notebooks in [2021/](2021) |
| 2020 | [lib/2020](lib/2020) | [2020.md](2020.md) |
| 2019 | [lib/2019](lib/2019) | [2019.md](2019.md) |
| 2015–2018 | [lib/2015](lib/2015) · [2016](lib/2016) · [2017](lib/2017) · [2018](lib/2018) | |

Each day is `lib/YEAR/DAY.ex` (module `YYEAR.DDAY`, e.g. `Y2024.D1`) with
`p1/1` and `p2/1`, the worked examples as doctests, and
`test/YEAR/DAY_test.exs` for the real input.

## Getting started

1. Install Erlang and Elixir from `.tool-versions` with `mise install`.
2. Put your adventofcode.com session cookie in `.env` in the repository root:
   `AOC_TOKEN=<value of the "session" cookie>`. `config/config.exs` reads it;
   without it everything compiles and tests run, but fetching inputs fails.
3. `mix deps.get`

```bash
mix aoc -y 2024 -d 1               # skeleton, test, input and examples for a day
mix test test/2024/1_test.exs      # one day's tests
mix run run_days.exs 2024 1 25     # run and time a range of days
iex -S mix                         # then p1e(year: 2024, day: 1) for the example, p1i(...) for the input
```

Inputs, puzzle text and submission logs stay local and are gitignored: AoC
asks that they are not republished. That also means the full `mix test`
needs every year's input on the machine, so run one day's file at a time.

## In this repository

- [toolbox/](toolbox/README.md): algorithms and patterns that keep coming
  back, with the days they came from.
- [automation/](automation/README.md): the unattended daily runner (Claude
  app scheduled task, guarded submit, daily pull requests).
- [AGENTS.md](AGENTS.md): conventions for coding agents working in the repo.

## Resources

- [advent_of_code_utils cheatsheet](https://hexdocs.pm/advent_of_code_utils/cheatsheet.html)
  and [source](https://github.com/mathsaey/advent_of_code_utils/)
- [Elixir `Enum`](https://hexdocs.pm/elixir/Enum.html)
