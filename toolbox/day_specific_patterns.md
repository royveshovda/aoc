# Day-Specific Patterns & Gotchas

Quick reference for patterns learned from specific AoC days. Organized by year,
newest first. Add a missing year as a new `## YEAR`
section in that order, and day lines in day order.

## 2026

- **Cyclic forward distance (Day 2)**: Next occurrence of colour `t` from `c` on a repeating cycle of length 6 is `Integer.mod(t - c - 1, 6) + 1` (same colour = 6, not 0). Part 2: greedy rearrangement with a frequency map, preference order `c, c-1, ..., c+1` ([greedy](optimization_search.md#2-greedy-algorithms))
- **Squares among points (Day 3)**: Part 1 axis-aligned squares: pairs in a row plus a lookup `d` rows down. Part 2 any rotation: every pair as an edge, rotate the vector 90 degrees both ways, `MapSet` lookups, divide by 4 ([grid operations](grid_operations.md#counting-squares-among-points-2026-day-3))
- **Smallest period with wildcards (Day 4)**: Shortest repeating pattern (truncated, so period need not divide length) where `?` matches anything: try `p = 1..n`, per residue class all known chars must agree, stop at first conflict. Part 2 joins all lines into one 20k string; same brute force is under a second ([string algorithms](string_algorithms.md#smallest-period-with-wildcards-2026-day-4))
- **Calculator buttons reachability (Day 5)**: Buttons that append digits, multiply, divide, replace digits, convert to octal, backspace. Keep the value as an integer, do digit ops through `Integer.to_string` (octal: `Integer.to_string(v, 8) |> String.to_integer()`). Part 1: 3 BFS layers. Part 2: a 4-digit cap ("press does nothing") bounds the state space to 10^4, so BFS to closure, skipping results above 9999 ([BFS](bfs.md))
- **Grid graph unscrambling (Day 6)**: Adjacency list of a shuffled square grid. BFS from two adjacent corners (degree-2 nodes) gives `x + y` and `(n-1-x) + y`, so every coordinate. Part 1 centre node; part 2 orient with the 8 dihedral symmetries plus translation to match three anchor IDs ([graph algorithms](graph_algorithms.md#recovering-grid-coordinates-from-an-adjacency-list-2026-day-6))
- **Relative locations with cycles (Day 7)**: Points given as absolute, `+dx,+dy from Y` or `between A and B`. Part 1: memoised recursion from the target. Part 2: names repeat on the left, some references are never defined and constraints form cycles, so one-direction resolution (even propagation in all directions) stalls; solve as a sparse linear system with Gauss-Jordan over rationals, x and y sharing one coefficient matrix. The target is determined when its pivot row has a single variable ([mathematical algorithms](mathematical_algorithms.md#sparse-gauss-jordan-over-rationals-2026-day-7))
- **Self-extending string, letter lookup (Day 8)**: Step `k` appends the `k` letters starting at the `k`th, reversed. Part 1 position ~1700, part 2 adds 10^14. Never build it: find the step whose block holds the position (integer sqrt of the triangular-number offset), map back to source index `2k - 2 - o`, recurse until inside the seed ([string algorithms](string_algorithms.md#9-character-at-position-in-a-self-referential-string-2026-day-8))
- **Pipe tiles, deduce shapes then one loop (Day 9)**: Part 1 arc consistency on shape domains (edge/wall = no connection), score only determined cells. Part 2 every non-wall tile on a single closed loop: edge-level on/off propagation (degree exactly 2), fragment-endpoint map to forbid premature loops, branch at an endpoint ([constraint propagation](optimization_search.md#single-loop-pipe-puzzle-2026-day-9))
- **Robots to shelters, individual vs broadcast (Day 10)**: Part 1 robots move one at a time: min-cost assignment of BFS distances, bitmask DP (12 robots). Part 2 one instruction moves every robot (blocked ones stay): A* over the tuple of positions with `h = max` distance to a shelter; tiny fraction of the 17^12 space is visited ([Dijkstra & A*](dijkstra_astar.md#broadcast-moves-many-robots-max-distance-heuristic-2026-day-10))
- **Accumulator program, count preimages (Day 11)**: Guarded `acc + X` / `X - acc` steps. Part 1 just run it. Part 2 counts inputs giving 2026 (answer ~1.4e14): pieces or backward point sets double per guard; push a weighted interval step function `{lo, hi, count}` through instead and sum overlaps, ~150 intervals ([interpreter patterns](interpreter_patterns.md#counting-preimages-of-a-straight-line-program-2026-day-11))
- **Recursive room map, edge-to-edge shortest path (Day 12)**: Rooms are pipe-like 19x19 mazes; each room type also has a 19x19 template of room names, expanded 8 times (~6e12 cells a side, answer ~1e15). Per `{room, level}` keep only boundary ports and their inside distances; the next level is Dijkstra over the sub-blocks' ports. Real templates open only mid-side, so 4 ports per block. Part 2 is the final-day button ([Dijkstra & A*](dijkstra_astar.md#shortest-path-in-a-recursive-fractal-grid-port-tables-per-level-2026-day-12))

## 2025

- **Columnar parsing (Day 6)**: Problems arranged vertically, separated by space columns. Transpose rows→columns, group by all-space separators. Part 2 twist: each column = digit, read numbers top-to-bottom, problems read right-to-left
- **Beam splitting (Day 7)**: Part 1 uses `MapSet` for positions (beams merge), Part 2 uses `Map` with counts (timelines are independent). Each splitter doubles timeline count = exponential growth
- **Linear Systems (Day 10)**: Gaussian Elimination for systems of equations. Part 1: GF(2) (XOR). Part 2: Rational numbers + ILP search over free variables for underdetermined systems.
- **Path counting (Day 11)**: Directed graph; parse `node: neighbors...`. Count distinct paths start→target with DFS + memoization; guard against cycles. For “must visit X/Y” constraints, add bitmask state to memo (e.g., 2 bits for required nodes).
- **Relaxed Constraints (Day 12)**: Problem looked like 2D bin packing (NP-hard), but Part 1 only required checking if `Region Area >= Sum(Present Areas)`. Always check simple bounds/heuristics before implementing complex solvers.

## 2020

- **Bag containment rules (Day 7)**: Parse → graph. Reverse graph for "which can contain X", recursive count for "how many inside X"
- **Adapter chain DP (Day 10)**: Sort adapters, `ways[j] = sum(ways[i])` for valid predecessors
- **Seating cellular automaton (Day 11)**: Part 1=adjacent, Part 2=line-of-sight (skip floor until seat)
- **Bus schedule CRT (Day 13)**: Sieving approach - find t satisfying constraints one at a time, multiply step by modulus
- **Bitmask with floating bits (Day 14)**: Part 2 expands X→{0,1}, generates 2^n addresses
- **Grammar matching with recursion (Day 19)**: Parser returns all possible remainders. Handles ambiguous/recursive rules
- **Image tile assembly (Day 20)**: Match edges (8 orientations). Corners have 2 unmatched edges. Assemble by constraint propagation
- **Recursive card game (Day 22)**: Track seen states to prevent infinite loops. Sub-games use deck copies
- **Circular linked list with :array (Day 23)**: `array[cup] = next_cup` for O(1) operations. Critical for 10M moves
- **Hex grid with axial coords (Day 24)**: `{q, r}` coords, 6 directions. Game of Life on hex grid

## 2019

- **Intcode VM**: Map for memory, modes (0=pos, 1=imm, 2=rel), suspendable for I/O
- **Line of sight (Day 10)**: Normalize with GCD, `atan2(dx, -dy)` for clockwise angle
- **N-Body cycle (Day 12)**: Axes independent → LCM of individual cycles
- **Chemical reactions (Day 14)**: Work backwards, track surplus. Binary search for Part 2
- **Maze exploration (Day 15)**: DFS with backtracking, build map before pathfinding
- **FFT (Day 16)**: Part 2: offset in second half → cumulative sum from end
- **ASCII Intcode (Day 17)**: Path compression into A/B/C (max 20 chars). `mem[0]=2` to wake
- **Multi-robot keys (Day 18)**: Pre-compute distances, track required doors. State = `{positions, keys}`
- **Tractor beam (Day 19)**: Grid is monotonic - binary search in rows/cols. Part 2: track left edge
- **Recursive maze (Day 20)**: Portals have inner/outer variants. Part 2: depth as state dimension
- **Springdroid (Day 21)**: Boolean logic for jumping. Walk=4 tiles, Run=9 tiles lookahead
- **Card shuffle (Day 22)**: Linear functions under modular arithmetic. `f(x)=ax+b mod N`. Compose & invert with modular exponentiation
- **Network simulation (Day 23)**: 50 Intcode VMs. Non-blocking input returns -1. NAT monitors address 255
- **Recursive Game of Life (Day 24)**: Center tile is portal. Edge neighbors connect to outer level
- **Text adventure (Day 25)**: DFS exploration, collect safe items, try all 2^n combinations at checkpoint

## 2018

- **Grid power/sums (Day 11)**: Summed area table for O(1) rectangle queries
- **Turn-based collision (Day 13)**: Sort by position each tick, check collisions during processing
- **Combat simulation (Day 15)**: Remove self from map during BFS! Reading order tiebreaks. BFS backward from target
- **Reverse-engineering opcodes (Day 16)**: Constraint sets + iterative satisfaction
- **Water flow (Day 17)**: Recursive flood-fill. **Water rises** - check row above when settling
- **Cellular automaton (Day 18)**: Cycle detection for huge iterations
- **VM with IP binding (Day 19)**: Reverse-engineer for Part 2 (e.g., sum of divisors)
- **Regex pathfinding (Day 20)**: Track all positions, branches split/merge
- **VM halt analysis (Day 21)**: Find comparison value, cycle detection for Part 2
- **Dijkstra with tools (Day 22)**: State = `{pos, tool}`, extend map beyond target
- **3D octree search (Day 23)**: Subdivide cubes, priority by count then distance
- **Combat with boosts (Day 24)**: Binary search boost. Watch for stalemates
- **4D constellations (Day 25)**: Connected components, Manhattan distance ≤ 3

## 2017

- **Hexagonal grids (Day 11)**: Cube coords `{x,y,z}` where `x+y+z=0`, distance = `(|x|+|y|+|z|)/2`
- **Concurrent programs (Day 18)**: Run until blocked, exchange messages, deadlock = both blocked with empty queues
- **Circular buffer (Day 17)**: Track only target position, not full buffer. O(n) vs O(n²)
- **Particle simulations (Day 20)**: Long-term = acceleration dominates. Group by position for collisions
- **Pattern matching with transforms (Day 21)**: Pre-generate all 8 orientations during parsing
- **Component building (Day 24)**: DFS with backtracking, track used components

## 2016

- **Keypad/Grid navigation**: Use `Map.has_key?(grid, new_pos)` for boundary checking on irregular grids

## General Gotchas

- **Modular arithmetic**: Edge cases at 0 and max position
- **TSP variants**: Distance matrix + permutations for small sets
- **String replacement**: Generate all single replacements, deduplicate with MapSet
- **ETS for performance**: O(1) random access, always cleanup in `try/after`
- **Assembly interpreters**: Detect multiplication loops, replace with direct calculation
- **Self-modifying code**: Store instructions in mutable map
- **Parser with backtracking**: Return list of remainders, not single result. Check if any path consumes all input
