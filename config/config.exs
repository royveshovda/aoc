import Config

# Load KEY=value pairs from ./.env (if present) without overriding variables
# that are already set, e.g. by a CI/cloud environment.
if File.exists?(".env") do
  ".env"
  |> File.stream!()
  |> Stream.map(&String.trim/1)
  |> Stream.reject(&(&1 == "" or String.starts_with?(&1, "#")))
  |> Enum.each(fn line ->
    case line |> String.replace_prefix("export ", "") |> String.split("=", parts: 2) do
      [key, value] ->
        if System.get_env(key) in [nil, ""] do
          System.put_env(key, value |> String.trim() |> String.trim("\"") |> String.trim("'"))
        end

      _ ->
        :ok
    end
  end)
end

# AOC_TOKEN is only needed to fetch inputs/puzzles. Missing it must not break
# compiling, testing or `mix deps.*`.
aoc_token = System.get_env("AOC_TOKEN")

if aoc_token in [nil, ""] do
  IO.warn("AOC_TOKEN is not set: fetching puzzle inputs will fail", [])
end

config :advent_of_code_utils,
  auto_compile?: true,
  session: aoc_token,
  time_calls?: true,
  gen_tests?: true,
  # Use AoC's own clock (EST) to decide what "today" is, wherever this runs.
  time_zone: :aoc

config :iex,
  inspect: [charlists: :as_lists]
