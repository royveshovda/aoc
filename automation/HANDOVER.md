# Handover: setting up the always-on Mac for AoC 2026

Written 2026-11-27 on the development Mac. Everything below happens on the
**always-on Mac**. The general runbook is [README.md](README.md); this file is
the checklist for the move, with what to expect at each step.

## Where things stand

Done and verified on the development Mac:

- Toolchain upgraded (Erlang 29.1.3, Elixir 1.20.5, see `.tool-versions`) and
  every Hex dependency is at its latest version. All 575 tests pass. 45 old
  2016/2017 doctests fail, but they failed before the upgrade too.
- New tasks `mix aoc.status`, `mix aoc.puzzle` and `mix aoc.submit` (guarded),
  covered by `test/aoc_client_test.exs`.
- `automation/run_day.sh`, `preflight.sh`, `install_launchd.sh`,
  `solve_prompt.md` and `claude_flags.sh`.
- The Claude tool policy, tested with a real `claude -p` run: tests and
  `mix run` were allowed; curl, printenv and the blocked submit/push were
  denied.
- `preflight.sh` under launchd: PATH, the Claude login and git push over SSH all
  worked. Nothing is left scheduled on the development Mac.

Not verified yet, because the AoC cookie had expired:

- Parsing of a live, logged-in day page (stars, accepted answers, the final
  day's hidden answer). Preflight step 4 below is the first real test.
- A full unattended solve. The dry run in step 6 is the first one.

## Before you start

The always-on Mac needs:

- [ ] An SSH key that can push to `github.com:royveshovda/aoc`
- [ ] [mise](https://mise.jdx.dev) installed. The runner expects its shims in
      `~/.local/share/mise/shims`, which is the default.
- [ ] Claude Code installed (`claude` in `~/.local/bin`, `/opt/homebrew/bin`
      or `/usr/local/bin`) and signed in to the account that should run the
      solves
- [ ] GNU `timeout` (`brew install coreutils`). The solve prompt runs the
      real input under `timeout 120`, and macOS does not ship it.
- [ ] A browser where you can log in to adventofcode.com and copy the
      `session` cookie

## Steps

Run every command from the repository root.

### 1. Get the code

```bash
git clone git@github.com:royveshovda/aoc.git ~/src/royveshovda/aoc
```

If it is already cloned there: `git checkout main && git pull --ff-only`.
Expect `automation/` to be present.

### 2. Install the toolchain

```bash
mise install
```

Erlang comes as a prebuilt download, so this takes seconds, not minutes.
Afterwards `elixir --version` should report 1.20.5 with OTP 29.

### 3. Create `.env`

```
AOC_TOKEN=<value of the "session" cookie from adventofcode.com>
# optional: a push notification after each run (install the ntfy app and subscribe)
NTFY_TOPIC=<long random string, e.g. from: openssl rand -hex 16>
# optional overrides
# AOC_MODEL=claude-opus-5-5
# AOC_MAX_MINUTES=180
```

The cookie lasts about a month. If you set this up well before December 1,
refresh it on November 30. `.env` is gitignored, and the runner never prints it.

### 4. Preflight

```bash
automation/preflight.sh
```

Expect **Preflight passed** at the end. Typical failures:

| Failure | Fix |
|---|---|
| elixir version mismatch | `mise install`, then open a new shell |
| `claude` not found / `claude -p` fails | Install Claude Code, or run `claude` once and sign in |
| not logged in (`logged_in:false`) | Copy a fresh `session` cookie into `.env` |
| 2025 day 1 not parsed as 2 parts / 2 answers | The page parser does not match the live HTML. Stop here and fix `lib/aoc_client.ex` (`parse_day_page/3`) before relying on it |
| not on main / tree not clean | `git checkout main`, and commit or remove stray changes |
| `push --dry-run` fails | The SSH key cannot push. Fix GitHub access |
| sleep warning | Expected until step 7 |
| launchd job not loaded | Expected until step 8 |

### 5. The same check under launchd

```bash
automation/install_launchd.sh --probe
```

launchd starts jobs with a bare environment, so this is what proves the
scheduled job can find mise, `claude` and the SSH key. Expect the preflight
output followed by `Probe exit code: 0`. The probe job removes itself.

### 6. Rehearse a full day under launchd

```bash
automation/install_launchd.sh --probe --dry-run 2024 7
```

This takes 5 to 30 minutes. It works in a throwaway worktree: it deletes the
real 2024 day 7 solution, lets Claude solve it from scratch, and checks the
answers against the accepted ones without submitting, committing or pushing.
Then read:

- `logs/dryrun/2024_7_report.md`: the report you will get each day
- `logs/2024_7_dryrun.log`: the full run log
- `git branch --list 'dryrun/*'` and `git worktree list`: both should be
  empty, because the run cleans up after itself

Any already-solved day works if you want a second rehearsal (it must be one
where your account has both stars).

### 7. Keep the Mac awake

```bash
sudo pmset -a sleep 0
```

Display sleep is fine. If the Mac does sleep through 05:58, launchd runs the
missed job when it wakes, and the 09:00 and 18:00 runs retry anyway.

### 8. Install the schedule

```bash
automation/install_launchd.sh
```

Then run `automation/preflight.sh` once more. Now it should pass with no
warnings. The job runs at 05:58, 09:00 and 18:00 local time and exits at once
outside December 1 to 25.

## Decide before December 1

- **Reports in the public repo?** By default each day commits
  `reports/YYYY/D.md` (in Claude's own words, no puzzle text or input) and
  pushes to `main`. To keep reports private, change step 10 of
  `solve_prompt.md` and add `reports/` to `.gitignore`.
- **AoC's AI policy.** The AoC FAQ asks people not to use AI to solve the
  puzzles. There is no global leaderboard. If you are on a private
  leaderboard, check that group's rules.
- **Notifications.** Without `NTFY_TOPIC`, the only signal is the commit and
  the files in `logs/`.

## During the event

- Each morning: a commit `2026 day N` on `main` with the solution, tests and
  `reports/2026/N.md`, and a notification if ntfy is set up.
- If a day ends with fewer than 2 stars, the report says why. `mix aoc.submit`
  stops after 3 wrong answers per part. To take over by hand: `iex -S mix`,
  then submit with `mix aoc.submit` so the guard log stays complete.
- Logs: `logs/2026_N.log` per day and `logs/launchd.log` for the scheduler.
- Cookie expired: you get a notification and the run stops. Update `.env`.
  The next scheduled run picks up the day again.
- Re-run a day by hand: `automation/run_day.sh 2026 N`.

## After the event

```bash
automation/install_launchd.sh --uninstall
```

You can turn sleep back on with `sudo pmset -a sleep 1` (or whatever it was before).

## Prompt for Claude Code on the always-on Mac

To have Claude do steps 1 to 6 with you, start Claude Code in the repository
root and paste this:

> Read `automation/HANDOVER.md` and `automation/README.md`. Walk me through
> steps 2 to 6 of the handover on this Mac: run each command, show me the
> result, and stop at any failure to diagnose it with me. Never print or
> commit the contents of `.env`. I will create `.env` myself. Do not run
> `install_launchd.sh` without `--probe`, and do not change sleep settings;
> I will do steps 7 and 8 myself once the dry run looks good.
