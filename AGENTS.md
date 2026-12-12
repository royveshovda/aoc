# Advent of Code - Agent Instructions

## Project Overview

Elixir AoC workspace. The `aoc`/`aoc_test` macros, `mix aoc`, `mix aoc.gen` and `mix aoc.get` live in `lib/aoc_*.ex` and `lib/mix/tasks/` (adapted from advent_of_code_utils, see `THIRD_PARTY_NOTICES.md`). Helpers for solutions: `lib/aoc_kit.ex`. Uses `mise` for version management.

## Solution Requirements

For each day solved:
1. **Implement examples as doctests** in solution file
2. **Verify with tests**: `mix test test/YYYY/DD_test.exs` (only that day's file; do not run the full suite while solving a day)
3. **Document learnings**: Save patterns to `toolbox/` folder

## Project Structure

```
aoc/
├── lib/YYYY/DD.ex      # Solutions by year
├── input/YYYY_DD.txt   # Puzzle inputs
├── test/YYYY/          # Tests
├── toolbox/            # Algorithm reference library
└── config/config.exs   # Session cookie config
```

## Algorithm Toolbox

**📚 See [toolbox/README.md](toolbox/README.md)** for comprehensive algorithms.

Quick guide:
- **Shortest path** → BFS (unweighted) or Dijkstra (weighted)
- **Count ways** → Dynamic Programming
- **Large iterations** → Cycle Detection or Math
- **Grid problems** → Grid Operations + BFS/DFS
- **Hex grids** → Cube coords `{x,y,z}` or axial `{q,r}`
- **Assembly/VM** → [Interpreter Patterns](toolbox/interpreter_patterns.md)
- **Modular arithmetic** → [Number Theory](toolbox/number_theory.md) (CRT sieving, modular inverse)
- **Circular list (millions ops)** → Array-based linked list with `:array`
- **Grammar/parsing** → Backtracking parser returning all remainders
- **Beam/particle splitting** → `MapSet` for unique positions, `Map` with counts for timelines/paths
- **Day-specific gotchas** → [Day Patterns](toolbox/day_specific_patterns.md)
- **Choosing an approach, what part 2 usually does** → [Puzzle Structure](toolbox/puzzle_structure.md)

## Quick Start

```bash
# Generate boilerplate for today
mix aoc
# Or specific day
mix aoc -y 2024 -d 1

# Test in IEx
iex -S mix
p1e(year: 2024, day: 1)  # Part 1 with example
p1i(year: 2024, day: 1)  # Part 1 with input

# Run tests
mix test test/2024/1_test.exs

# Run solution from CLI
mix run -e 'input = File.read!("input/2024_1.txt"); IO.puts(Y2024.D1.p1(input))'
```

## Module Naming

`aoc YYYY, DD` creates module `Y<year>.D<day>`:
- `aoc 2025, 1` → `Y2025.D1`
- Use `Y2025.D1.p1(input)`, NOT `AOC.Y2025.D1.p1(input)`

## Input Parsing Patterns

```elixir
# Lines
input |> String.split("\n", trim: true)

# Integers
input |> String.split("\n", trim: true) |> Enum.map(&String.to_integer/1)

# Grid to map
input |> String.split("\n", trim: true)
|> Enum.with_index()
|> Enum.flat_map(fn {row, y} ->
  row |> String.graphemes() |> Enum.with_index()
  |> Enum.map(fn {c, x} -> {{x, y}, c} end)
end) |> Map.new()

# Regex extract
~r/(\d+)/ |> Regex.scan(input) |> List.flatten() |> Enum.map(&String.to_integer/1)
```

## Key Elixir Idioms

```elixir
# BFS with :queue
queue = :queue.from_list([start])
{{:value, item}, queue} = :queue.out(queue)
queue = :queue.in(next, queue)

# Priority queue with Heap
heap = Heap.new(fn {a,_}, {b,_} -> a < b end) |> Heap.push({0, start})
{min, heap} = {Heap.root(heap), Heap.pop(heap)}

# Helpers in lib/aoc_kit.ex (import AocKit; alias AocKit.Q)
ints("p=+3,-4")               # [3, -4]   (uints/1 ignores minus signs)
combinations(list, 2)         # itertools.combinations; permutations(list)
Q.new(1, 3) |> Q.add(Q.new(1, 6))   # exact fractions, #Q<1/2>
g = AocKit.Grid.parse(input)  # %{{x, y} => char}; Grid.find/2, neighbors4/1, draw/1
bfs([start], next_fn)         # %{state => steps}; bfs_to/3, dijkstra/2, dijkstra_to/3
iterate(state, step, 1_000_000_000)  # skips ahead once states repeat
crt([{a, m}, ...]); lcm(list); merge_ranges(ranges); memo({:tag, args}, fn -> ... end)

# Frequencies, zip, chunk
Enum.frequencies(list)
Enum.zip(list1, list2)
Enum.chunk_every(list, n)
```

## Performance Tips

- Solutions should complete in < 15 seconds
- Use `Heap` for priority queues, `:queue` for BFS
- Maps with `{x,y}` keys for grids
- **Avoid `list ++ list` in loops** - prepend and reverse, or use a map, `:array` or ETS for indexed access
- **Cycle detection** for huge iterations
- **Memoize** expensive recursive computations with `AocKit.memo/2`

```bash
# Timeout for slow solutions
timeout 30 mix run -e 'YourModule.solve(input)'
```

## Part 2 Notes

- **Cannot fetch Part 2 until Part 1 submitted**
- Start a day (waits for the unlock, fetches puzzle, input and examples, creates the skeleton, prints the puzzle): `mix aoc.start -y YYYY -d D`
- Fetch description again (part 1, plus part 2 once unlocked): `mix aoc.puzzle -y YYYY -d D` → `puzzles/YYYY_D.md`
- Check progress: `mix aoc.status -y YYYY -d D` (JSON with `parts_solved`, `answers`, `logged_in`)
- Submit (guarded): `mix aoc.submit -y YYYY -d D -p 1 ANSWER` (exit 0 correct, 1 wrong, 2 rate-limited, 3 refused). A correct part 1 prints part 2 and saves its examples
- Never commit `input/`, `puzzles/`, `submissions/` or `logs/` (public repo; AoC asks not to republish)
- Common patterns: larger scale, count differently, additional rules. See [Puzzle Structure](toolbox/puzzle_structure.md)

## Troubleshooting

```bash
# Clean rebuild
mix clean && mix compile

# Erlang version issues
mix deps.clean --all && mix deps.get && mix deps.compile && mix clean && mix compile

# Hex issues
mix local.hex --force
```

## Quick Commands

```bash
mix aoc                    # New day
mix aoc -y 2024 -d 1       # Specific day
iex -S mix                 # Interactive
mix test                   # All tests (slow, needs every year's input; never while solving a day)
mix run run_days.exs 2019 1 25  # Run year
mix aoc.start / aoc.status / aoc.submit   # Fetch at unlock, progress, guarded submit
automation/daily_task.md   # Unattended daily run (Claude app task, see automation/README.md)
```

## Working agreements (owner's choices)

For agents working on this repository, in a session or in an unattended run:

- **Keep everything in the repo.** Anything needed later (next year included) goes in this repository, not in an agent's memory or other local notes.
- **Solutions** (`lib/YYYY/`, `test/YYYY/`) reach `main` only through a pull request. Do not merge it unless the owner says so.
- **Runner fixes** (`automation/`, `toolbox/`, `AGENTS.md`, `lib/aoc_*.ex`, `lib/mix/`) are committed and pushed straight to `main`, without asking. During the event, push nothing to `main` from 04:45 UTC until that day's run has finished.
- **Other changes** (README, docs, deleting files): ask first; docs go through a pull request.
- **Reports** stay local in `logs/` (gitignored). After the event, a year review may go in `writeups/YEAR/`: `README.md` with SVG diagrams (what GitHub renders) and a self-contained `review.html` to download. No puzzle text, inputs or answers.
- **Speed** from the unlock to the second star is what matters most.
- **Risk:** larger runner changes during the event are fine if they are verified. Check the licence of anything copied in.
- **Agents:** Claude only. Scheduling is the Claude desktop app's scheduled tasks (see `automation/README.md`), one run a day; re-run a day with Run now.

## Resources

- [Elixir docs](https://hexdocs.pm/elixir/)
- [r/adventofcode](https://www.reddit.com/r/adventofcode/)
