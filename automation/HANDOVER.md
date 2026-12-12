# Handover: the always-on Mac for AoC 2026

Updated 2026-12-03, after the first three days of the event. The general runbook is
[README.md](README.md); this file records what is set up here, what has been
verified, and what is still open.

## What changed from the original plan

The original handover (2026-11-27) scheduled `run_day.sh` with launchd and
called the `claude` CLI. This Mac has the Claude desktop app but no CLI, so
the schedule now lives in the app as scheduled tasks. `run_day.sh`,
`install_launchd.sh` and `claude_flags.sh` are not used here.

## Set up and verified on this Mac

- Toolchain from `.tool-versions` (Erlang 29.1.3, Elixir 1.20.5) via mise.
- `.env` with `AOC_TOKEN` in the repository root (created 2026-11-29; the
  cookie lasts about a month).
- `git push` to `origin` works. The remote is HTTPS with the macOS keychain,
  not SSH.
- System sleep is off.
- `automation/preflight.sh` passes (it warns that the `claude` CLI is
  missing, which is expected here).
- Live page parsing, which the development Mac could not test: 2025 day 1
  parses as solved with two answers, and the 2025 day 12 final-day page is
  understood.
- The 2025 inputs were fetched for the preflight tests (`input/` is
  gitignored, so a new machine starts without them).
- Two scheduled tasks in the Claude app, both in Auto mode:
  `aoc-daily-solve` (starts 05:56, December 1 to 25; the 08:56 and 17:56
  retries were dropped on 2026-12-03, since every one found the day done)
  and `aoc-rehearsal` (manual; it was called `aoc-rehearsal-2024-7`).
  Both were deleted after the 2026 event; recreate them from `app_tasks/`.
- Rehearsals in a throwaway worktree, with nothing posted, committed or
  pushed. See `logs/dryrun/` for their reports.
- The real run, December 1 to 3: both stars every day with no wrong
  submissions, the second star 36 to 61 s after the unlock. Live submit
  responses and the unlock of part 2 work. Unattended `git commit`,
  `git push`, `gh pr create` and the pushes of runner fixes to `main` work.

## Still open

- Whether the app sends a notification when a run finishes.
- How many puzzles 2026 has. 2025 had 12. The schedule covers December 1 to
  25 and stops early on a day without a puzzle.
- How the solver and the advice file do on a hard day: on days 1 to 3 the
  solver never needed the advice.
- A `mix phx.server` from another project has run on this Mac since
  2026-11-27. It is probably not why mix commands stalled on day 2 (two mix
  commands overlapping is the likelier cause, now avoided), but stopping it
  during the event removes the doubt.

## During the event

- Each morning: a pull request `2026 day N` from the branch `aoc/2026-day-N`
  with the solution and its tests, for review. The run does not merge it.
- The report is the final message of the run under Scheduled in the Claude
  app, and `logs/reports/2026_N.md` on this Mac. It is not committed.
- After the pull request, the run may push `runner: ...` and `toolbox: ...`
  commits straight to `main`: fixes and notes from that day's retrospective.
  This was agreed on 2026-11-29 so that the next run benefits without waiting
  for a review. Riskier ideas are only proposed, in the final message and in
  `logs/improvements.md`.
- If a day ends with fewer than 2 stars, the report says why.
  `mix aoc.submit` stops after 3 wrong answers per part. To take over by
  hand: `iex -S mix`, then submit with `mix aoc.submit` so the guard log
  stays complete.
- Timeline of a day: `mix aoc.timeline -y 2026 -d N`.
- Cookie expired: the run stops and says so. Update `.env`, then **Run now**
  the same day (the next scheduled run is already the next day's puzzle).
- Re-run a day by hand: **Run now** on `aoc-daily-solve` in the app. It always
  works on the current AoC day. There are no scheduled retries, so a run that
  fails in the morning waits for this. If the earlier run crashed, a Run now
  within 175 minutes of its start replies "Another run is active" until
  `logs/run.lock` is removed (`rmdir logs/run.lock`).
- The Claude app must stay open, and the Mac awake.
- The event ends in mid-December (2025 had 12 puzzles). On the remaining days
  up to the 25th the run finds no puzzle and stops; disable the task after
  the last puzzle to save those runs.

## After the event

Disable or delete the two tasks in the Claude app. Nothing else is installed.
