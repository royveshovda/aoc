# Unattended Advent of Code

Each December day the always-on Mac fetches the puzzle, solves both parts with
Claude Code, submits the answers, writes a report and pushes it.

```
launchd 05:58 / 09:00 / 18:00 (Europe/Oslo)
  └─ automation/run_day.sh
       ├─ git pull, mix deps.get, mix compile
       ├─ sleep until 06:00:05 (00:00:05 EST unlock), no early polling of the site
       ├─ mix aoc.puzzle               writes puzzles/Y_D.md and reads the progress
       ├─ stop if the cookie expired (notify) or the day is already done
       ├─ claude -p automation/solve_prompt.md   (time limit 180 min)
       │    mix aoc → solve p1 → mix aoc.submit → mix aoc.puzzle (part 2) → solve p2 → submit
       │    (on the last day, part 2 is a button: its hidden answer comes from mix aoc.status)
       │    → real-input tests → toolbox notes → reports/Y/D.md → commit → push
       └─ notify "Stars n/2 + report link" (optional, via ntfy.sh)
```

All state comes from the AoC day page (`mix aoc.status`), so a re-run picks up
where the last one stopped. The 09:00 and 18:00 runs are retries.

## Tools

| Command | What it does |
|---|---|
| `mix aoc.status -y Y -d D` | One-line JSON: `available`, `logged_in`, `parts_solved`, `answers`, `final_answer` |
| `mix aoc.puzzle -y Y -d D [--wait MIN]` | Saves part 1 (and part 2 once unlocked) as Markdown in `puzzles/` |
| `mix aoc.submit -y Y -d D -p P ANSWER` | Guarded submit. Exit codes: 0 correct, 1 wrong, 2 rate-limited, 3 refused |
| `mix aoc -y Y -d D` / `mix aoc.get` | (library) Generates the skeleton and test, and fetches the input and examples |

`mix aoc.submit` refuses blank answers, answers already rejected, answers
outside earlier too high/too low bounds, parts already solved, any submit
made with an expired cookie, and anything after 3 wrong answers for a part.
That cap holds across the scheduled runs, because `submissions/` persists.

The tool policy for the unattended Claude run is in `automation/claude_flags.sh`.

## Setting up the always-on Mac

For the move to the always-on Mac, follow [HANDOVER.md](HANDOVER.md), which
expands these steps with expected results and fixes.

1. Clone or pull the repository on `main`, and check that `git push` works
   over SSH.
2. Install the toolchain: `mise install` (it picks up `.tool-versions`) and
   Claude Code (`claude`, signed in).
3. Create `.env` in the repository root:
   ```
   AOC_TOKEN=<value of the "session" cookie from adventofcode.com>
   # optional
   NTFY_TOPIC=<a long random topic name>
   ```
   The cookie lasts about a month, so refresh it shortly before December 1.
4. Run `automation/preflight.sh` until it reports *Preflight passed*. It checks
   the toolchain, the tests and the cookie. With a valid cookie it also checks
   that the live 2025 day 1 page parses as solved with two answers, and that
   the 2025 day 12 final-day page is understood. It then checks git push,
   `claude -p` and the sleep settings.
5. Run the same check under launchd: `automation/install_launchd.sh --probe`.
   launchd has a bare environment, so this is what proves that PATH, the
   Claude login and the SSH key work for the scheduled job. The probe job
   removes itself afterwards.
6. Rehearse a full day under launchd: run
   `automation/install_launchd.sh --probe --dry-run 2024 7`, then read
   `logs/dryrun/2024_7_report.md`. The rehearsal runs in a throwaway worktree.
   The real solution is removed there, answers are checked against the
   accepted ones, and nothing is submitted, committed or pushed.
7. Turn off sleep (`sudo pmset -a sleep 0`), or make sure the machine is awake
   at 05:58.
8. Install the schedule: `automation/install_launchd.sh`. Outside December it
   does nothing, so step 6 is the real test. Remove it after the event with
   `automation/install_launchd.sh --uninstall`.

## Where things go

| Path | Committed? | Contents |
|---|---|---|
| `lib/Y/D.ex`, `test/Y/D_test.exs` | yes | Solution, doctests, real-input tests |
| `reports/Y/D.md` | yes | Report in Claude's own words (no puzzle text, no input) |
| `toolbox/*.md` | yes | New techniques |
| `input/`, `puzzles/`, `submissions/`, `logs/`, `.env` | **no** (gitignored) | Inputs, puzzle text, submission log, run logs, cookie |

## Notes

- AoC's FAQ asks people not to use AI to solve the puzzles. There is no
  global leaderboard any more. If you are on a private leaderboard, follow
  that group's rules.
- AoC asks that puzzle text and inputs are not republished. The repository
  is public, so both stay gitignored, and reports describe the puzzle in
  their own words.
- The runner pushes straight to `main`, as the history so far has done.
- The tool allowlist in `claude_flags.sh` limits what Claude can do; it is not a
  sandbox (`mix run` can execute anything). Run it under a user account you
  are comfortable with.
