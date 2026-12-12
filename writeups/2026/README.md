# Advent of Code 2026: all 24 stars, no wrong answers

An unattended Claude runner solved all twelve puzzles in Elixir. It got a median first star 0:27 and second star 1:03 after the 06:00 unlock, and opened each solution's pull request a median 3:06 after it. Days 11 and 12 were the slow ones. On day 11 the first two ideas blew up exponentially, and day 12's map was far too large to build.

| Stars | Wrong submissions | Median to both stars | Slowest |
|:-:|:-:|:-:|:-:|
| **24/24** | **0** | **1:03** | **3:14** (day 11) |

![Time from unlock to first star, second star and pull request, per day](timeline.svg)

For the illustrated page with the same content, download [`review.html`](review.html) (use "Download raw file" on that page) and open it in a browser.

[Timings](#timings) · [Day 1](#day-1) · [Day 2](#day-2) · [Day 3](#day-3) · [Day 4](#day-4) · [Day 5](#day-5) · [Day 6](#day-6) · [Day 7](#day-7) · [Day 8](#day-8) · [Day 9](#day-9) · [Day 10](#day-10) · [Day 11](#day-11) · [Day 12](#day-12) · [Notes](#notes)

<a id="timings"></a>

## Timings per day

| Day | Puzzle | Part 1 solved | Part 2 solved | Pull request | Part 1 runtime | Part 2 runtime |
|---:|---|---:|---:|---:|---:|---:|
| [1](#day-1) | Dusty Shed | 0:23 | 0:35 | 3:02 | 0.52 ms | 0.49 ms |
| [2](#day-2) | Fulminating Farmland | 0:40 | 1:01 | 8:17 | 0.16 ms | 0.28 ms |
| [3](#day-3) | Foggy Forest | 0:27 | 0:56 | 2:23 | 1.5 ms | 74 ms |
| [4](#day-4) | Perilous Pier | 0:41 | 1:05 | 3:11 | 3.4 ms | 51 ms |
| [5](#day-5) | Rhythmic Factory | 0:21 | 0:37 | 2:18 | 0.05 ms | 13 ms |
| [6](#day-6) | Obscured Airfield | 0:37 | 0:57 | 2:33 | 4.9 ms | 3.8 ms |
| [7](#day-7) | Lava Flows | 0:17 | 1:48 | 3:57 | 1.9 ms | 43 ms |
| [8](#day-8) | Word Pass | 0:35 | 0:56 | 3:19 | 0.01 ms | 0.01 ms |
| [9](#day-9) | Peaceful Parlor | 0:27 | 1:21 | 2:27 | 122 ms | 170 ms |
| [10](#day-10) | Icy Expanse | 0:28 | 1:29 | 2:51 | 3.7 ms | 2.75 s |
| [11](#day-11) | Sprawling Warehouse | 0:16 | 3:14 | 4:27 | 0.46 ms | 6.2 ms |
| [12](#day-12) | Unfathomable Workshop | 2:37 | 2:45 | 5:38 | 447 ms | none (final-day star) |

Solve and delivery times are minutes:seconds after the 06:00 CET unlock (05:00 UTC). They include fetching the puzzle (about 2 s), solving, testing and the guarded submission. Delivery is when the pull request opened. Runtimes were measured afterwards on the runner's Mac: real input, warm VM, best of five in-process runs (one for anything over 3 s). They leave out the 0.5–2 s it takes to start `mix run`. Day 2's late pull request came from `mix` commands stalling while another project's server ran; the runner now runs no `mix` command of its own while the solver works.

<a id="day-1"></a>

## Day 1 · Dusty Shed: Count, sort, take three

★ 0:23 · ★★ 0:35 · pull request 3:02 · runtime 0.52 ms / 0.49 ms

![A list of IDs becomes a bar chart of counts; the three tallest bars answer part 1 and the three shortest answer part 2](day-1.svg)

*Count each ID once, sort by count, and read the answer off either end. Made-up IDs.*

**The problem.** A list of about two thousand three-digit IDs. Part 1 wants the product of the three IDs that occur most often, part 2 the three that occur least often.

**The solution.** `Enum.frequencies/1` turns the list into a map of ID to count. Sort that by count, take three, multiply. The one trap is a tie at third place, which would make the answer ambiguous; the code raises if it happens, and the real input has none.

> [!TIP]
> **Algorithm to learn.** **Frequency counting.** A hash map from item to count answers "how often", "most common" and "unique" questions in one pass. Sorting the distinct items costs O(k log k) for k distinct values.
>
> Reach for it whenever a puzzle says "most", "least" or "how many times".

<a id="day-2"></a>

## Day 2 · Fulminating Farmland: Distances on a colour wheel

★ 0:40 · ★★ 1:01 · pull request 8:17 · runtime 0.16 ms / 0.28 ms

![Waypoints repeat in six colours; moving to the next waypoint of a colour costs between 1 and 6 steps; part 2 always picks the colour that is furthest away](day-2.svg)

*Distance from colour c to colour t is ((t − c − 1) mod 6) + 1. The greedy order from any colour is the same rotation of the wheel. Made-up program.*

**The problem.** Waypoints repeat in six colours. Each letter of a program sends a robot forward to the next waypoint of that colour. Part 1 sums the distance of the program as given. Part 2 rebuilds the program greedily, always taking the remaining colour that moves the robot furthest, and sums that.

**The solution.** Map colours to 0–5. The step cost is a single modular expression, so part 1 is one pass. For part 2, "furthest" from colour c is always c itself, then c−1, c−2 and so on, so the greedy needs only a count of each colour left: six checks per step, no search.

> [!TIP]
> **Algorithm to learn.** **Modular distance and greedy with counts.** On a cycle of length m, the forward distance is ((t − c − 1) mod m) + 1 when staying put is not allowed. When a greedy choice only depends on how many of each kind remain, keep a count per kind instead of a list.
>
> Cost: O(n) for both parts.

<a id="day-3"></a>

## Day 3 · Foggy Forest: Squares from pairs of trees

★ 0:27 · ★★ 0:56 · pull request 2:23 · runtime 1.54 ms / 74.2 ms

![Trees on a grid form squares; turning the vector between two trees by 90 degrees gives the other two corners to check](day-3.svg)

*An edge and a side fix a square. Turning (dx, dy) by 90° gives (−dy, dx). Made-up trees.*

**The problem.** A map of about 1300 trees. Part 1 counts squares aligned with the grid whose four corners are trees. Part 2 counts squares at any rotation.

**The solution.** Part 1 pairs trees in the same row and looks for the two trees the same distance below. Part 2 takes every pair of trees as one edge, turns the edge vector by 90° and checks whether both remaining corners are trees, on both sides of the edge. Each square is seen once from each of its four edges, so the total is divided by four. Under a million pairs, each with two set lookups.

> [!TIP]
> **Algorithm to learn.** **Enumerate the smallest thing that fixes the answer.** Four corners are too many to try; one edge plus a side is enough. Rotation by 90° on a grid is just (dx, dy) → (−dy, dx), with no trigonometry.
>
> Cost: O(n²) set lookups. Counting each shape several times and dividing is often simpler than finding it once.

<a id="day-4"></a>

## Day 4 · Perilous Pier: Shortest repeating pattern with gaps

★ 0:41 · ★★ 1:05 · pull request 3:11 · runtime 3.41 ms / 51.1 ms

![A barcode with unreadable cells is wrapped into p columns; the smallest p where every column agrees is the answer](day-4.svg)

*A period p fits when, within each column i mod p, all known cells agree. Made-up barcode.*

**The problem.** Each line is a damaged barcode of colour letters with unreadable cells. A printer repeats a short list until the barcode is full. Part 1 sums the shortest list for every line. Part 2 joins all lines into one barcode of about 20 000 cells.

**The solution.** Try p = 1, 2, 3 … and, for each, walk the known cells, remembering the first colour seen in each column i mod p. Stop at the first disagreement. Wrong periods fail within a few cells, so even the long barcode is quick.

> [!TIP]
> **Algorithm to learn.** **Period finding with wildcards.** Without unknown cells, the prefix function of KMP gives the period in O(n). Wildcards break that trick, so test candidate periods by residue classes with an early exit.
>
> Worst case O(n²), in practice near O(answer × a few cells).

<a id="day-5"></a>

## Day 5 · Rhythmic Factory: Every value a keypad can reach

★ 0:21 · ★★ 0:37 · pull request 2:18 · runtime 0.05 ms / 13.4 ms

![Keypad buttons change a number on a four-digit display; a breadth-first search visits every reachable value once](day-5.svg)

*Breadth-first search to closure. Only three of the buttons (append 5, × 3, backspace) are drawn in the search. Made-up buttons.*

**The problem.** A row of keypad buttons, each changing the number on a small display: append digits, multiply, divide, swap one digit for another, convert to octal, backspace. Part 1 sums every value reachable in at most three presses. Part 2 allows any number of presses, but a press that would overflow four digits does nothing.

**The solution.** Part 1 is three layers of a breadth-first search. In part 2 the four-digit cap leaves at most 10 000 states, so search from 0 until a layer adds nothing new, and sum the seen set. An overflowing press leaves the value as it was, so it never adds a state.

> [!TIP]
> **Algorithm to learn.** **Breadth-first search to closure.** When a state space is small and finite, "everything reachable" is a BFS with a seen set: at most states × moves steps. Look for the cap that makes it finite.
>
> Cost: O(10 000 × buttons) here.

<a id="day-6"></a>

## Day 6 · Obscured Airfield: Rebuild a grid from its neighbour list

★ 0:37 · ★★ 0:57 · pull request 2:33 · runtime 4.87 ms / 3.76 ms

![A shuffled neighbour list hides a grid; corners have two neighbours, and distances from two corners give every node's coordinates](day-6.svg)

*The labels under each node are the BFS distances d₁, d₂ from two adjacent corners. Made-up IDs on a 3 × 3 grid.*

**The problem.** A square grid of lights, given only as a shuffled list of which IDs are neighbours. Part 1 asks for the ID in the exact centre. Part 2 pins three IDs to target coordinates and asks where another ID ends up once the grid is turned or flipped to match.

**The solution.** Corners are the only nodes with two neighbours. BFS from one corner gives x + y for every node; BFS from an adjacent corner gives (n − 1 − x) + y. Two equations, two unknowns: every node's coordinates follow. For part 2, try the eight rotations and reflections of a square and keep the one that puts all three anchors in place.

> [!TIP]
> **Algorithm to learn.** **BFS distances as coordinates.** On a grid graph, the graph distance from a corner is the Manhattan distance, so two BFS runs recover positions. **The dihedral group:** a square has exactly 8 symmetries (4 rotations × optional mirror), small enough to try them all.
>
> Cost: two BFS runs, O(nodes).

<a id="day-7"></a>

## Day 7 · Lava Flows: When definitions loop, solve the equations

★ 0:17 · ★★ 1:48 · pull request 3:57 · runtime 1.91 ms / 43.3 ms

![Named points refer to each other in a cycle; written as linear equations and reduced, the target point is fixed even though other names are not](day-7.svg)

*Each statement is a linear equation; elimination with exact fractions fixes the target. Made-up names and numbers, x axis only.*

**The problem.** About 800 statements place named points: absolute ("at x, y"), relative ("dx, dy from another point") or as the midpoint of two others. Part 1 resolves one point by following definitions. Part 2's target cannot be reached that way: it depends on a name that is never defined, some names are defined twice, and the statements form cycles.

**The solution.** Write every statement as a linear equation per axis and run Gauss–Jordan elimination with exact fractions, keeping each pivot row fully reduced. The system as a whole is underdetermined, but the target's row ends up with only the target in it, so its value is fixed. Propagating "any equation with one unknown" in every direction found only a third of the points and missed the target.

> [!TIP]
> **Algorithm to learn.** **Gauss–Jordan elimination.** When constraints refer to each other in cycles, stop resolving and solve the system. Use exact rationals (AocKit's `Q`) so no rounding creeps in, and sparse rows (maps) for hundreds of unknowns. A variable is determined when its reduced row contains no free variable.
>
> Cost: about equations × pivots row operations.

<a id="day-8"></a>

## Day 8 · Word Pass: Trace letters back instead of building the string

★ 0:35 · ★★ 0:56 · pull request 3:19 · runtime 0.01 ms / 0.01 ms

![Each step copies earlier letters in reverse, so any position can be traced back to the seed in a few hops, even at position 10 to the 14th](day-8.svg)

*After k steps the string is n + k(k+1)/2 long, so an integer square root finds the step that wrote any position; a position near k²/2 hops to below 2k. Made-up four-letter seed.*

**The problem.** A short seed string grows step by step: step k appends k letters, copied in reverse from earlier in the string. Part 1 reads a 16-letter password from around position 1700. Part 2 moves the start by 10¹⁴, far beyond any string you could build.

**The solution.** Never build the string. For a position, find the step that wrote it with an integer square root, compute which earlier position it copied, and repeat until the position falls inside the seed. Each hop shrinks a position of about k²/2 to under 2k, so even 10¹⁴ needs only a handful of hops. The solver wrote it this way from the start, expecting a huge part 2, so part 2 was a one-line change.

> [!TIP]
> **Algorithm to learn.** **Implicit sequences: trace back, don't build.** When every new element is a copy of an older one, a position can be resolved by following copies backwards. Triangular numbers and an integer square root locate the block.
>
> Cost: O(log log position) hops per letter.

<a id="day-9"></a>

## Day 9 · Peaceful Parlor: Constraint propagation on pipes

★ 0:27 · ★★ 1:21 · pull request 2:27 · runtime 122 ms / 170 ms

![An unknown pipe cell keeps only the shapes its neighbours agree with; in part 2 every cell has exactly two loop edges, which forces most of the single loop](day-9.svg)

*Left: arc consistency picks the one shape that agrees with all four neighbours. Right: edge rules force a single loop through every cell. Made-up board.*

**The problem.** A grid of pipe pieces (straights and bends), walls and damaged cells. Part 1 fills every damaged cell whose shape is forced and sums a weighted score. Part 2 adds a rule: all non-wall cells form one single closed loop, so every cell can be filled.

**The solution.** Part 1 is arc consistency: each damaged cell starts with all six shapes, and a shape survives only if every neighbour still has a shape that agrees on the shared side. When a cell loses options, its neighbours are checked again. Part 2 is a Hamiltonian cycle, normally hard, but working on edges (on, off, unknown) with "exactly two per cell" and "no early loop" decides almost the whole board. A small backtracking search finishes it; immutable maps make undoing a guess free.

> [!TIP]
> **Algorithm to learn.** **Constraint propagation with a worklist (AC-3)**, then **backtracking** on what is left. Propagate until nothing changes, guess one variable, propagate again. A union-find or endpoint map detects a loop closing too early.
>
> Cost: near linear here, because propagation does almost all the work.

<a id="day-10"></a>

## Day 10 · Icy Expanse: Many robots, one joystick

★ 0:28 · ★★ 1:29 · pull request 2:51 · runtime 3.67 ms / 2751 ms

![Each move goes to every robot at once; a distance map from the shelters gives an A* heuristic: the largest distance any robot still has to go](day-10.svg)

*Left: a broadcast move; the blocked robot stays. Right: one BFS from all shelters gives each cell's distance; the heuristic is the largest distance among the robots. Made-up rooms.*

**The problem.** Five maze regions, each with several robots and as many shelters. Part 1 moves robots one at a time and wants the fewest total moves to shelter them all. Part 2 sends every move to all robots at once (a blocked robot stays put), and all of them must be on a shelter at the same time.

**The solution.** Part 1: robots don't interact, so BFS gives a robot-to-shelter distance matrix, and a bitmask DP over used shelters finds the cheapest assignment (n·2ⁿ instead of n! orders). Part 2: the joint state is the tuple of all positions, up to about 13¹² states in one region. A* with "largest remaining distance of any robot" as the heuristic is admissible and tight enough to explore only a tiny part of it.

> [!TIP]
> **Algorithm to learn.** **A* with an admissible heuristic** on a product state space, and **assignment by bitmask DP**. A multi-source BFS from all goals gives a per-cell distance map, so the heuristic is a lookup per robot.
>
> Cost: part 2 took 2.75 s, the slowest part of the year.

<a id="day-11"></a>

## Day 11 · Sprawling Warehouse: Count inputs by pushing weights through the program

★ 0:16 · ★★ 3:14 · pull request 4:27 · runtime 0.46 ms / 6.15 ms

![A guarded reflection folds negative values onto values that are already there; tracking a count per interval answers how many inputs reach a target](day-11.svg)

*Every value at 6 or above now has two sources. About 150 weighted pieces describe the whole program; keeping pieces apart blows up exponentially. Made-up step.*

**The problem.** A program of about 175 steps for a one-register machine. Each step adds a constant or reflects (acc = x − acc), and may be guarded by "only if acc < y" or "only if acc > y". Part 1 runs it from one value. Part 2 asks the reverse: how many integer start values, negatives included, end at a given target.

**The solution.** Each branch of a step (shift, reflection, or no change when the guard fails) is one-to-one, but a guarded step as a whole is not: a moved value can land on one that stayed. So track, for every output value, how many inputs reach it. Start with count 1 on the whole line, split pieces at each guard, move the guarded half, and sweep to add counts where pieces overlap. The answer is the count on the piece holding the target.

> [!TIP]
> **Algorithm to learn.** **Pushing a weighted step function through piecewise maps.** Track a measure (counts per interval), not the intervals themselves, and merge overlaps with a sweep line (+v at lo, −v at hi + 1).
>
> This day took longest: two exponential attempts (separate intervals forward, a point set backward) came first. The advisor had this approach checked after 25 s, but the solver did not read it; the runner now reads advice after a timeout.

<a id="day-12"></a>

## Day 12 · Unfathomable Workshop: Shortest path through a map that contains itself

★ 2:37 · ★★ 2:45 · pull request 5:38 · runtime 447 ms / final-day star

![Every room is a grid of rooms, nine levels deep; each room is reduced to its doors and a table of door-to-door distances, built level by level](day-12.svg)

*A 3 × 3 version of the idea; the real rooms are larger. Each (room, level) table is computed once, and the real input keeps every block to at most four doors. Made-up layout.*

**The problem.** A set of room types, each with a small maze and a template saying which room types make up its grid. Substituting templates level after level, nine levels deep, gives a map trillions of cells across. Part 1 asks for the shortest path from the left edge to the right. Part 2 is the traditional last-day star, given for having all the others.

**The solution.** Never build the map. Reduce every block to its boundary doors and a table of shortest distances between them. Level 0 tables come from BFS inside each small maze. A level L block is a grid of level L − 1 blocks: run Dijkstra over their doors, using their tables inside a block and one step across facing doors. Memoise per (room, level). A quick Python check first confirmed that every block keeps at most four doors.

> [!TIP]
> **Algorithm to learn.** **Hierarchical shortest paths by boundary compression.** If a region only touches the rest through a few doors, replace its inside with a door-to-door distance table and plan on the doors. This is the idea behind portal graphs and contraction hierarchies in route planners.
>
> Cost: rooms × levels × small Dijkstras; 0.45 s.

<a id="notes"></a>

## Notes

- The puzzles are by Eric Wastl at [adventofcode.com](https://adventofcode.com/2026). This page describes them in its own words and draws its own small made-up examples. It contains no puzzle text, inputs or answers, as the site asks.
- How it ran: a scheduled task in the Claude desktop app woke a few minutes before each unlock. An orchestrator started a solver subagent and worked on its own approach in parallel as an advisor. The solver submitted through a guarded `mix aoc.submit` and opened a pull request; the owner reviews and merges each one.
- Python appeared twice, as a quick check before the Elixir: the linear solve on day 7 and the door count on day 12. Every submitted answer came from Elixir.
- The solutions are in [`lib/2026/`](../../lib/2026), and the algorithm notes the runner collected are in [`toolbox/`](../../toolbox).
