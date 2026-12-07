# How Advent of Code puzzles are built

Read this before the puzzle unlocks. It is about choosing the right approach
quickly, so that no run is spent waiting on a solution that was never going to
finish. Technique details are in the other toolbox files ([index](README.md)).

## What every puzzle has in common

- **A fast solution exists.** The [about page](https://adventofcode.com/2026/about)
  states that every puzzle has a solution that completes in at most 15
  seconds on ten-year-old hardware. If the real input has not finished after
  15 seconds, the approach is wrong. Stop it and rethink; do not wait and do
  not just add cores.
- **Two parts, one input.** Part 2 is hidden until part 1 is accepted, and it
  reuses the same input with a twist.
- **A worked example with its answer.** Get the example right first. A correct
  example does not prove the real input is right, but a wrong one proves the
  reading is wrong.
- **The input is crafted.** Inputs are generated to have the properties that
  make the intended solution work, and these are often not stated in the text.
- **The last paragraph is the question.** It says exactly which number or
  string to produce. Emphasised words (`**like this**` in the saved Markdown)
  mark the rules that matter and the quantity that is asked for.
- **Difficulty rises through the event**, though not strictly: a given day
  can be easier or harder than its neighbours. The first days are parsing and
  counting. Later days need a real algorithm. The event now ends in
  mid-December (2025 had 12 puzzles), so the ramp is steep: from about day 8,
  expect graphs, dynamic programming or linear algebra.

## Two minutes before writing code

1. **Read all of it, prose and example side by side.** Do not skim: rules
   hide in the story text. Most wrong answers come from a skipped sentence:
   inclusive or exclusive ranges, what happens on ties, reading order,
   wrap-around, whether things move at the same time or in turn, whether the
   start counts. Be able to say what the input represents, exactly what is
   asked, and how the example gets from one to the other. Where the text
   leaves a term or a degenerate case undefined, the example decides it.
2. **Look at the input shape** (`mix aoc.start` prints it): number of lines,
   line width, value ranges, number of sections. Then size the search:

   | What you see | What it allows |
   |---|---|
   | up to about 20 items to choose from or order | subsets or bitmasks, `2^n` |
   | up to about 1 000 items | all pairs, `n^2` |
   | 100 000 or more items | sort, map or sweep, `n log n` |
   | a grid up to about 150 by 150 | BFS or Dijkstra over cells, also with a small extra state |
   | "after 1 000 000 000 steps", huge counts, very large numbers | cycle detection, a closed formula, or counting by state, never simulation |
   | numbers above `10^12` in the answer | count with a map of state to count, not with a list of things |

3. **Name the problem type** and pick the technique from the
   [selection guide](README.md#algorithm-selection-guide). If two techniques
   fit, take the simpler one that is fast enough for the sizes above.
   Tell-tale signs:

   | Sign in the text or input | Usual technique |
   |---|---|
   | every step costs the same | BFS |
   | steps have different costs | Dijkstra, with direction or tool in the state if it matters |
   | the same sub-question comes up again and again | memoization or bottom-up DP |
   | a map that wraps or repeats forever | modular arithmetic on the coordinates |
   | coordinates that are negative, unbounded or huge | a map or set of points, or coordinate compression, never an array |
   | things inside things inside things | recursion |
   | codes made of two symbols | binary numbers in disguise |
   | ranges that overlap | sort, then merge in one sweep |
   | groups that join up | union-find or flood fill |
   | "before" and "after" rules | topological sort |
   | named values defined by each other (offsets, midpoints, sums) that do not all resolve by following definitions: undefined names, repeated names, cycles | a linear system: sparse Gauss-Jordan over rationals, read off the variables that are determined ([2026 day 7](mathematical_algorithms.md#sparse-gauss-jordan-over-rationals-2026-day-7)). One-unknown propagation stalls on cycles |
   | an absurd number of rounds | find the cycle. The state is everything that decides the next step; check that the period is not doubled by a parity effect |
   | no formula in sight | compute small cases and look at the differences between them |
4. **If it looks NP-hard, look again.** Packing, longest path, travelling
   salesman and exact cover appear, but the input always makes them easy:
   few items, a special graph shape, or a simple bound that already decides it
   (2025 day 12: comparing areas was enough). Check the cheap bound first.

## What part 2 usually does

Write part 1 so that these changes are cheap, without building for them:

- **Scale**: more steps, a bigger grid, larger numbers, the input repeated
  many times. Simulation stops working; use a cycle, a formula or memoization.
- **Count instead of test**: "how many ways" instead of "is it possible", or
  all paths instead of the shortest. Reachability sets become maps of counts
  (2025 day 7).
- **Optimise instead of evaluate**: find the best configuration, the first
  time something happens, or the smallest input that works. Often a binary
  search or a search over the part 1 function.
- **Drop an assumption**: another operator, another direction, diagonals,
  items that may be reused, one mistake allowed.
- **Read the same input differently**: by columns instead of rows, as one
  number instead of many (2025 day 6).

Keep parsing separate from the logic, and pass the varying thing (step count,
operator set, size) as a parameter. That covers most twists. Parse everything
the input offers even if part 1 ignores some of it, and have helpers return
the full result (the list, the path) rather than only its count: part 2 often
needs what part 1 threw away. Beyond that, solve part 1 the simple way. Do
not build for a part 2 you are guessing at.

## Properties the input often has

Check with a quick `mix run` one-liner when the general case looks too hard:

- Cycle lengths that are coprime, or every ghost or signal returning to its
  start with a fixed period, so the answer is an LCM (2023 day 8).
- A graph that is a tree, a DAG or a few clusters joined by single edges.
- A clear border, an empty row and column through the start, or a size that
  divides the step count (2023 day 21).
- Values that are all distinct, all positive or all prime.
- Linear systems with exactly one solution (2024 day 13).
- An assembly-like program that computes something simple slowly: read it,
  then compute the result directly (2018 days 19 and 21).

A solution may rely on such a property. Say so in the report, and assert the
property in the code (a pattern match or a `raise`) so that a wrong assumption
fails loudly instead of producing a wrong answer. Such a solution can be right
for the real input and wrong for the example, which lacks the property; then
check the example with a plain brute force instead.

## When the real input is wrong but the example passes

The about page's own advice, in order: check the examples give the stated
answers; if they do not, re-read the text; if they do and the answer is still
wrong, build small cases of your own whose answers you can verify by hand; and
make sure the whole input was read. A puzzle bug is very unlikely. Typical
causes:

- Numbers with several digits, negative numbers (`-?\d+`), a trailing
  newline, a blank last section, `\r`.
- Overlapping matches, repeated values, or ties that the example does not have.
- Edges and corners of the grid, wrap-around, the start cell.
- A rule that the example never triggers. Re-read the text for it.
- Use the "too high" or "too low" hint to decide which rule is over- or
  under-counting, then walk the example by hand against the text. Too high is
  often something counted twice.
- After a rewrite for speed, check that the example and the accepted part 1
  answer still come out the same.

Never change the answer by hand. Find the misread rule. Print intermediate
states and compare them with the example's walk-through, or shrink the input
to the smallest case that goes wrong. Each wrong answer also costs a waiting
time that grows, so a minute of checking is cheaper than a guess.

## When it is too slow

1. Estimate the number of steps before optimising anything: sizes multiplied
   out, as in the table above. That shows which loop is the problem.
2. Change the algorithm, not the constants: a formula, a cycle, memoization,
   a better data structure (`MapSet`, a heap), or pruning from the far end.
3. Only then look at constant factors.

## What solvers like you tend to get wrong

Notes from published experiments with LLM solvers on this event:

- The first draft is correct but brute force. Do the size estimate before
  running it on the real input.
- Edge cases are missed: the empty case, the first and last element, ties.
- Shortcuts in the input's structure are not noticed unless looked for. Look
  for them (see "Properties the input often has").
- Parsing ends up tangled into the logic, which makes part 2 a rewrite.

## Odd formats

- **Letters drawn in a grid**: the answer is text read from pixels. Print the
  grid and read the letters (2016 day 8, 2019 days 8 and 11, 2021 day 13,
  2022 day 10).
- **The last day** has one puzzle. Its second star is a button that needs
  every other star of the year.

## Sources

- The event's own [about page](https://adventofcode.com/2026/about): the
  15-second guarantee, the debugging advice, and the event length.
- Write-ups by fast solvers:
  [betaveros](https://blog.vero.site/post/advent-leaderboard),
  [mcpower](https://gist.github.com/mcpower/87427528b9ba5cac6f0c679370789661),
  [Kevin Yap](https://kevinyap.ca/2019/12/going-fast-in-advent-of-code/).
- General guides:
  [worthe-it](https://worthe-it.co.za/blog/2024-02-26-my-approach-to-advent-of-code-puzzles.html),
  [hamatti](https://hamatti.org/posts/tips-for-advent-of-code/),
  [Auth0](https://auth0.com/blog/advent-of-code-tips-tricks/),
  [eScience Center](https://blog.esciencecenter.nl/posts/2024-12-03---tackling-advent-of-code),
  [abnew123](https://abnew123.substack.com/p/advent-of-code-2023-part-5).
- LLM solvers on AoC:
  [Norvig](https://github.com/norvig/pytudes/blob/main/ipynb/Advent-2025-AI.ipynb),
  [Ronacher](https://lucumr.pocoo.org/2025/12/23/advent-of-slop/).
- This repository's own notes in [day_specific_patterns.md](day_specific_patterns.md).
