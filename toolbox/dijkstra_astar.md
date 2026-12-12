# Dijkstra's Algorithm & A*

## Overview
Dijkstra's algorithm finds the shortest path in weighted graphs. A* is an optimized version that uses heuristics to guide the search.

## When to Use
- Shortest path in weighted graphs
- Minimum cost pathfinding
- When edges have different costs (movement, rotation, etc.)
- A* when you have a good heuristic (e.g., Manhattan distance to goal)

## Used In
- 2024 Day 16 (Reindeer Maze - pathfinding with rotation costs)
- 2023 Day 17 (Clumsy Crucible - A* with direction constraints)

## Dijkstra with Priority Queue (gb_sets)

```elixir
def dijkstra(grid, start, goal) do
  # Priority queue: {cost, position}
  queue = :gb_sets.singleton({0, start})
  costs = %{start => 0}
  
  dijkstra_loop(queue, costs, goal, grid)
end

defp dijkstra_loop(queue, costs, goal, grid) do
  case :gb_sets.is_empty(queue) do
    true -> nil  # No path found
    false ->
      {{cost, current}, queue} = :gb_sets.take_smallest(queue)
      
      if current == goal do
        cost
      else
        neighbors = get_neighbors(current, grid)
        
        {queue, costs} = 
          Enum.reduce(neighbors, {queue, costs}, fn {neighbor, edge_cost}, {q, c} ->
            new_cost = cost + edge_cost
            
            if new_cost < Map.get(c, neighbor, :infinity) do
              q = :gb_sets.add({new_cost, neighbor}, q)
              c = Map.put(c, neighbor, new_cost)
              {q, c}
            else
              {q, c}
            end
          end)
        
        dijkstra_loop(queue, costs, goal, grid)
      end
  end
end
```

## Dijkstra with State (Position + Direction) - 2024 Day 16

```elixir
def dijkstra_with_direction(grid, start, goal) do
  # State: {cost, position, direction, path}
  start_state = {0, start, {0, 1}, [start]}
  queue = :gb_sets.singleton(start_state)
  visited = MapSet.new()
  
  dijkstra_dir_loop(queue, visited, goal, grid)
end

defp dijkstra_dir_loop(queue, visited, goal, grid) do
  case :gb_sets.is_empty(queue) do
    true -> nil
    false ->
      {{cost, pos, dir, path}, queue} = :gb_sets.take_smallest(queue)
      
      if pos == goal do
        {cost, path}
      else
        if MapSet.member?(visited, {pos, dir}) do
          dijkstra_dir_loop(queue, visited, goal, grid)
        else
          visited = MapSet.put(visited, {pos, dir})
          
          # Generate neighbors with different costs
          neighbors = [
            # Move forward: cost + 1
            {cost + 1, move_forward(pos, dir), dir, [move_forward(pos, dir) | path]},
            # Rotate clockwise: cost + 1000
            {cost + 1000, pos, rotate_cw(dir), path},
            # Rotate counter-clockwise: cost + 1000
            {cost + 1000, pos, rotate_ccw(dir), path}
          ]
          |> Enum.filter(fn {_, new_pos, _, _} -> grid[new_pos] != "#" end)
          
          queue = Enum.reduce(neighbors, queue, fn state, q ->
            :gb_sets.add(state, q)
          end)
          
          dijkstra_dir_loop(queue, visited, goal, grid)
        end
      end
  end
end

defp rotate_cw({dx, dy}), do: {dy, -dx}
defp rotate_ccw({dx, dy}), do: {-dy, dx}
defp move_forward({x, y}, {dx, dy}), do: {x + dx, y + dy}
```

## A* with Manhattan Distance Heuristic - 2023 Day 17

```elixir
def a_star(grid, start, goal) do
  h = fn pos -> manhattan_distance(pos, goal) end
  
  # Priority queue: {f_score, g_score, position, direction}
  # f_score = g_score + h(position)
  start_state = {h.(start), 0, start, :horizontal}
  queue = Heap.new() |> Heap.push(start_state)
  costs = %{start => 0}
  
  a_star_loop(queue, costs, goal, grid, h)
end

defp a_star_loop(queue, costs, goal, grid, heuristic) do
  case Heap.empty?(queue) do
    true -> nil
    false ->
      {{_f, g, pos, dir}, queue} = Heap.split(queue)
      
      if pos == goal do
        g  # Return cost
      else
        neighbors = generate_neighbors(pos, dir, grid)
        
        {queue, costs} = 
          Enum.reduce(neighbors, {queue, costs}, fn {next_pos, next_dir, edge_cost}, {q, c} ->
            new_g = g + edge_cost
            
            if new_g < Map.get(c, {next_pos, next_dir}, :infinity) do
              new_f = new_g + heuristic.(next_pos)
              q = Heap.push(q, {new_f, new_g, next_pos, next_dir})
              c = Map.put(c, {next_pos, next_dir}, new_g)
              {q, c}
            else
              {q, c}
            end
          end)
        
        a_star_loop(queue, costs, goal, grid, heuristic)
      end
  end
end

defp manhattan_distance({x1, y1}, {x2, y2}) do
  abs(x1 - x2) + abs(y1 - y2)
end
```

## Using Heap Library for Priority Queue

```elixir
# Add to mix.exs: {:heap, "~> 3.0"}

def dijkstra_with_heap(grid, start, goal) do
  queue = Heap.new() |> Heap.push({0, start})
  costs = %{start => 0}
  
  dijkstra_heap_loop(queue, costs, goal, grid)
end

defp dijkstra_heap_loop(queue, costs, goal, grid) do
  case Heap.empty?(queue) do
    true -> nil
    false ->
      {{cost, current}, queue} = Heap.split(queue)
      
      if current == goal do
        cost
      else
        # Skip if we've found a better path already
        if cost > Map.get(costs, current, :infinity) do
          dijkstra_heap_loop(queue, costs, goal, grid)
        else
          neighbors = get_neighbors(current, grid)
          
          {queue, costs} = 
            Enum.reduce(neighbors, {queue, costs}, fn {neighbor, edge_cost}, {q, c} ->
              new_cost = cost + edge_cost
              
              if new_cost < Map.get(c, neighbor, :infinity) do
                q = Heap.push(q, {new_cost, neighbor})
                c = Map.put(c, neighbor, new_cost)
                {q, c}
              else
                {q, c}
              end
            end)
          
          dijkstra_heap_loop(queue, costs, goal, grid)
        end
      end
  end
end
```

## Path Reconstruction

```elixir
def dijkstra_with_path(grid, start, goal) do
  queue = :gb_sets.singleton({0, start, [start]})
  costs = %{start => 0}
  
  dijkstra_path_loop(queue, costs, goal, grid)
end

defp dijkstra_path_loop(queue, costs, goal, grid) do
  case :gb_sets.is_empty(queue) do
    true -> {:error, :no_path}
    false ->
      {{cost, current, path}, queue} = :gb_sets.take_smallest(queue)
      
      if current == goal do
        {:ok, cost, Enum.reverse(path)}
      else
        neighbors = get_neighbors(current, grid)
        
        {queue, costs} = 
          Enum.reduce(neighbors, {queue, costs}, fn {neighbor, edge_cost}, {q, c} ->
            new_cost = cost + edge_cost
            
            if new_cost < Map.get(c, neighbor, :infinity) do
              q = :gb_sets.add({new_cost, neighbor, [neighbor | path]}, q)
              c = Map.put(c, neighbor, new_cost)
              {q, c}
            else
              {q, c}
            end
          end)
        
        dijkstra_path_loop(queue, costs, goal, grid)
      end
  end
end
```

## Multi-Robot State Search (2019 Day 18)

For problems with multiple agents sharing state (like keys/doors):

```elixir
# State: {list_of_positions, collected_items}
# Pre-compute graph of distances between important points

def search(starts, all_keys, graph, keys) do
  heap = Heap.new(fn {d1, _, _}, {d2, _, _} -> d1 < d2 end)
  heap = Heap.push(heap, {0, starts, MapSet.new()})
  
  search_loop(heap, all_keys, graph, keys, %{{starts, MapSet.new()} => 0})
end

defp search_loop(heap, all_keys, graph, keys, visited) do
  case Heap.root(heap) do
    nil -> :no_solution
    {dist, positions, collected} ->
      heap = Heap.pop(heap)
      
      if MapSet.equal?(collected, all_keys) do
        dist
      else
        state = {positions, collected}
        
        if Map.get(visited, state, :infinity) < dist do
          search_loop(heap, all_keys, graph, keys, visited)
        else
          # Try moving each robot to each reachable target
          {new_heap, new_visited} =
            positions
            |> Enum.with_index()
            |> Enum.reduce({heap, visited}, fn {pos, idx}, {h, v} ->
              reachable = get_reachable(graph, pos, collected, keys)
              
              Enum.reduce(reachable, {h, v}, fn {dest, d}, {h2, v2} ->
                new_dist = dist + d
                new_key = Map.get(keys, dest)
                new_collected = MapSet.put(collected, new_key)
                new_positions = List.replace_at(positions, idx, dest)
                new_state = {new_positions, new_collected}
                
                if new_dist < Map.get(v2, new_state, :infinity) do
                  {Heap.push(h2, {new_dist, new_positions, new_collected}),
                   Map.put(v2, new_state, new_dist)}
                else
                  {h2, v2}
                end
              end)
            end)
          
          search_loop(new_heap, all_keys, graph, keys, new_visited)
        end
      end
  end
end

# Pre-compute distances with BFS, tracking required items (doors)
defp build_graph(grid, points) do
  points
  |> Enum.map(fn point -> {point, bfs_from(grid, point, points)} end)
  |> Map.new()
end
```

**Key Optimizations:**
- Pre-compute distances between all important points (not grid cells)
- Track door requirements during BFS to filter reachable destinations
- State = `{positions, collected}` - robots share collected items
- Use `List.replace_at/3` to update single robot position

## Broadcast Moves, Many Robots, Max-Distance Heuristic (2026 Day 10)

Every robot gets the same move each step (a blocked robot stays put); the goal
is all robots on a goal cell at once. Joint state is the tuple of positions, so
the product space can be astronomically large (12 robots in 17-cell mazes is
17^12). A* with `h = max over robots of BFS distance to its nearest goal`
(admissible: one move brings each robot at most one step closer) expands only a
tiny part of it: under 1.5 s per region in Elixir, including two ~1000-cell
mazes. Precompute the goal distances with one multi-source BFS from all goals.

```elixir
h = fn st -> st |> Tuple.to_list() |> Enum.map(&Map.fetch!(dist, &1)) |> Enum.max() end
# goal reached when popped f == g, i.e. h == 0
```

Part 1 of the same day (robots moved one at a time, no interaction) is plain
min-cost assignment: BFS distance matrix, then bitmask DP over shelters
(`n * 2^n`, fine up to ~20); 12! permutations is too many.

## Shortest Path in a Recursive (Fractal) Grid: Port Tables per Level (2026 Day 12)

A map built by substituting each tile with a k x k template of tiles, many
times over (19^9 rooms of 19x19 cells, ~6e12 cells a side), then shortest path
edge to edge. Never build it. Reduce every block (a mundane room, or room X
expanded L times) to its **ports** (open cells on its outer edge that reach
another port) and a table of inside-the-block distances between them. A level-L
block is Dijkstra over the ports of its k x k level-(L-1) sub-blocks: internal
edges from the sub-block tables, cost 1 between facing doors of neighbours,
started from each new port. Memoise per `{room, level}`. Exact by induction:
every path between sub-blocks crosses at ports, and leaving a block and coming
back is covered one level up.

Check the port count first: in the real input each template opened only at
the middle of each side, so every block had at most 4 ports (about 0.3 s). The
example opened at several positions per side and still ran all nine levels
in under a second, so the same code serves both. Ports are `{side, offset}`
with the offset in cells (`i * sub_size + o`), so equal offsets on facing
sides are the doors that touch.

## Key Points
- **Dijkstra**: Guarantees shortest path in weighted graphs (non-negative weights)
- **A***: Faster than Dijkstra when good heuristic available
- **Priority Queue**: Essential for performance
  - `:gb_sets` (Erlang balanced tree) - good for most cases
  - `Heap` library - cleaner API, similar performance
- **State Representation**: Can include position, direction, constraints, etc.
- **Heuristic Requirements** (A*): Must be admissible (never overestimate) and consistent
- **Visited Set**: Track explored states to avoid redundant work
- **Cost Tracking**: Maintain best-known cost to each state

## Common Heuristics
- **Manhattan Distance**: `|x1 - x2| + |y1 - y2|` (grid with 4-directional movement)
- **Euclidean Distance**: `sqrt((x1-x2)² + (y1-y2)²)` (free movement)
- **Chebyshev Distance**: `max(|x1-x2|, |y1-y2|)` (grid with 8-directional movement)
- **Zero Heuristic**: A* becomes Dijkstra

## Optimization Tips
- Skip states already processed with lower cost
- Use efficient priority queue implementation
- Consider bidirectional search for long paths
- Precompute heuristic values if possible
- For grid-based problems, can optimize with corridor detection (2024 Day 16)
- **Graph reduction**: Pre-compute distances between important points only (Day 18)
- **Multi-agent state**: Include all agent positions in state tuple
