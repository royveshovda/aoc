# Unattended Advent of Code

Each December day the always-on Mac waits for the puzzle to unlock, solves
both parts with Claude, submits the answers, opens a pull request with the
solution, and reports in the run's chat.

```
Claude app scheduled task "aoc-daily-solve"      starts 05:56 (Europe/Oslo), once a day
  └─ orchestrator session (Fable), follows automation/daily_task.md
       ├─ lock, git pull, mix deps.get, compile dev and test
       ├─ starts the solver subagent (Opus, high effort), follows automation/solve_prompt.md
       │    mix aoc.start    sleeps until 06:00:01, fetches puzzle + input + examples, prints them
       │    solve p1 → mix aoc.submit (prints part 2 on success) → solve p2 → mix aoc.submit
       │    real-input tests → toolbox notes → logs/reports/Y_D.md
       ├─ meanwhile writes its own analysis to logs/Y_D_advice.md, and answers NEED_ADVICE
       ├─ pushes branch aoc/Y-day-D and opens a pull request for the solution
       ├─ retrospective: fixes to the runner and toolbox notes go straight to main
       └─ final message: the full report, the PR link, what it changed
```

All state comes from the AoC day page (`mix aoc.status`), so a re-run picks up
where the last one stopped. There are no scheduled retries: to re-run a day,
use **Run now** on the task in the app.

## Tools

| Command | What it does |
|---|---|
| `mix aoc.start -y Y -d D` | Waits for the unlock (if it is within 10 minutes), then fetches the puzzle, input and examples, creates the skeleton, and prints the puzzle text and the input shape |
| `mix aoc.status -y Y -d D` | One-line JSON: `available`, `logged_in`, `parts_solved`, `answers`, `final_answer` |
| `mix aoc.puzzle -y Y -d D [--wait MIN]` | Saves part 1 (and part 2 once unlocked) as Markdown in `puzzles/`, plus the example files |
| `mix aoc.submit -y Y -d D -p P ANSWER` | Guarded submit. Exit codes: 0 correct, 1 wrong, 2 rate-limited, 3 refused. A correct part 1 also fetches and prints part 2 |
| `mix aoc.timeline -y Y -d D` | Fetch and submission times of a day, relative to the unlock (from `logs/Y_D_events.log`) |
| `mix aoc -y Y -d D` / `mix aoc.gen` / `mix aoc.get` | Skeleton and test file, and input and examples (through `AocClient`), for working by hand. The automation uses `mix aoc.start` instead |

`mix aoc.submit` refuses blank answers, answers already rejected, answers
outside earlier too high/too low bounds, parts already solved, any submit
made with an expired cookie, and anything after 3 wrong answers for a part.
That cap holds across the scheduled runs, because `submissions/` persists.

## Scheduling in the Claude app

The Mac runs the Claude desktop app, which must stay open. During the event two tasks live
under **Scheduled** in the app (files in `~/.claude/scheduled-tasks/`):

| Task | Schedule | What it does |
|---|---|---|
| `aoc-daily-solve` | cron `43 5 1-12 12 *` | The daily run. The app adds a fixed delay of about 13 minutes to this task, so it starts at 05:56 |
| `aoc-rehearsal` | manual | A rehearsal on a solved day (edit YEAR and DAY in its prompt) |

- **Model:** the `model:` line in each task file selects the orchestrator
  (`claude-fable-5-2`). The solver's model and effort are set in
  `automation/daily_task.md`, step 5.
- **Permissions:** the tasks run in the app's Auto mode. The limits on what
  a run may do are the hard rules in `daily_task.md` and `solve_prompt.md`;
  there is no tool allowlist as with the CLI runner. So that Auto mode's
  classifier cannot stop the three outward actions, `~/.claude/settings.json`
  on the Mac should allow them explicitly (the owner adds this, not a run):
  ```json
  { "permissions": { "allow": ["Bash(mix aoc.submit *)", "Bash(git push *)", "Bash(gh pr create *)"] } }
  ```
  The prompts run these as single plain commands so that the rules match.
- **Start time:** check the task's next run in the app after any change to
  its schedule. If the delay changes, adjust the cron minute so that the run
  starts three to four minutes before 06:00.
- **Days without a puzzle:** the schedule covers December 1 to 12 (12 puzzles
  a year since 2025). On a day with no puzzle the run stops after one status
  check.
- **Signals:** the pull request `YEAR day N`, and the run under Scheduled in
  the app, whose final message is the report.

## Between events

Both tasks are deleted after the last day; their prompts are kept in
`automation/app_tasks/`. Before the next December 1:

- Create `aoc-daily-solve` and `aoc-rehearsal` again from
  `app_tasks/aoc-daily-solve.md` and `app_tasks/aoc-rehearsal.md` (replace
  REPO_PATH; the header comment in each file gives the schedule and model),
  and check the daily task's next run time in the app.
- Bump dependencies and run the runner tests.
- Run a rehearsal, and one drill (DRILL = yes), on a solved day.
- `mix aoc.submit` treats a reply containing "finished every puzzle" as
  correct. That phrase came from the solver's quote of the final-day reply on
  2026 day 12, not from a saved page; check it against the real reply then.

## Rehearsal

Run `aoc-rehearsal` from the app. It creates a throwaway worktree in
`logs/dryrun-wt` with a `.aoc_dry_run` file. While that file exists, the mix
tasks hide the accepted answers, show part 2 only after part 1 is "accepted",
and compare submissions with the accepted answers instead of posting them
(`lib/aoc_rehearsal.ex`). The same commands and prompts run as on a real day.
Nothing is committed or pushed. Results land in `logs/dryrun/`.

The marker must never exist in the real checkout. The daily run checks for it,
and it is gitignored.

## After each day

- **Review:** each day's solution and tests arrive as a pull request from the
  branch `aoc/YEAR-day-N`. The run never merges it. The stars are already
  earned when the pull request opens.
- **Report:** `logs/reports/YEAR_N.md` on the Mac (gitignored), and in full in
  the run's final message in the app.
- **Improvements:** after the pull request is open, the orchestrator looks
  at what cost time or went wrong. Toolbox notes, fixes to the prompts and
  bug fixes in the client or the mix tasks are committed to `main` and pushed
  at once (`runner: ...` and `toolbox: ...` commits), so the next run uses
  them. Anything that would loosen a hard rule or the submit guard, change the
  request volume, or touch the app's tasks is only proposed. Both kinds are
  listed in the final message and in `logs/improvements.md`.

## Setting up the always-on Mac

1. Clone or pull the repository on `main`, and check that `git push` works.
2. Install the toolchain: `mise install` (it picks up `.tool-versions`).
3. Create `.env` in the repository root:
   ```
   AOC_TOKEN=<value of the "session" cookie from adventofcode.com>
   ```
   The cookie lasts about a month, so refresh it shortly before December 1.
4. Run `automation/preflight.sh`. It checks the toolchain, the tests, the
   cookie, the live page parsing and git push. On a fresh machine first fetch
   the 2025 inputs it tests against:
   `for d in $(seq 1 12); do mix aoc.get -y 2025 -d $d; done`.
   It should end with *Preflight passed*; a warning about the missing
   `claude` CLI is expected with app scheduling.
5. Keep the Mac awake (`sudo pmset -a sleep 0`) and the Claude app open.
6. Create the two tasks in the Claude app from the prompts in
   [app_tasks/](app_tasks/), with the checkout's path filled in. The daily
   task follows `daily_task.md`; the rehearsal task builds the worktree and
   follows `daily_task.md` as a rehearsal.
7. Run the rehearsal and read its final message, or
   `logs/dryrun/YEAR_DAY_report.md`.

See [HANDOVER.md](HANDOVER.md) for the state of this Mac.

## Alternative: launchd and the `claude` CLI

`run_day.sh`, `install_launchd.sh` and `claude_flags.sh` are the original
runner: launchd starts `run_day.sh` at 05:58, 09:00 and 18:00, which calls
`claude -p` with `solve_prompt.md` and a tool allowlist. It needs the `claude`
CLI on the PATH, which the always-on Mac does not have. It is kept for a
machine that has the CLI: `automation/install_launchd.sh` installs it,
`--probe` tests it, `--uninstall` removes it. Do not run both schedulers.

## Where things go

| Path | Committed? | Contents |
|---|---|---|
| `lib/Y/D.ex`, `test/Y/D_test.exs` | yes, through a pull request | Solution, doctests, real-input tests |
| `toolbox/*.md`, `automation/`, `lib/aoc_*.ex`, `lib/mix/tasks/` | yes, directly on `main` | New techniques and runner fixes |
| `logs/reports/Y_D.md`, `logs/improvements.md` | **no** (gitignored) | The day's report, and the list of applied and proposed runner changes |
| `input/`, `puzzles/`, `submissions/`, `logs/`, `.env` | **no** (gitignored) | Inputs, puzzle text, submission log, run logs and advice notes, cookie |

## Notes

- AoC's FAQ asks people not to use AI to solve the puzzles. There is no
  global leaderboard any more. If you are on a private leaderboard, follow
  that group's rules.
- AoC asks that puzzle text and inputs are not republished. The repository
  is public, so both stay gitignored, and pull request descriptions describe
  the puzzle in their own words.
- The GitHub CLI (`gh`) must be signed in for the pull requests.
- The runs are not sandboxed (`mix run` can execute anything). Run them under
  a user account you are comfortable with.
