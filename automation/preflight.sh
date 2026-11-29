#!/usr/bin/env bash
# Check that this machine can run the AoC automation unattended.
# Run it on the always-on Mac from the repository root:  automation/preflight.sh
# It never prints secrets. The Claude CLI checks only matter for the launchd
# runner (run_day.sh); with the Claude app's scheduled tasks they are skipped.
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO"
export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

FAIL=0
ok()   { printf '  \033[32mOK\033[0m   %s\n' "$1"; }
bad()  { printf '  \033[31mFAIL\033[0m %s\n' "$1"; FAIL=1; }
warn() { printf '  \033[33mWARN\033[0m %s\n' "$1"; }

echo "Toolchain"
command -v mise >/dev/null && ok "mise $(mise --version | cut -d' ' -f1)" || bad "mise not installed"
mise install >/dev/null 2>&1 && ok "mise install (.tool-versions: $(tr '\n' ' ' < .tool-versions))" || bad "mise install failed"
elixir --version 2>/dev/null | grep -q "Elixir $(awk '/elixir/{split($2,a,"-");print a[1]}' .tool-versions)" \
  && ok "elixir matches .tool-versions" || bad "elixir on PATH does not match .tool-versions"
HAVE_CLI=0
if command -v claude >/dev/null; then HAVE_CLI=1; ok "claude CLI $(claude --version 2>/dev/null | head -1)"
else warn "claude CLI not on PATH (fine with Claude app scheduling; needed for run_day.sh)"; fi
command -v perl >/dev/null && ok "perl (used for the run time limit)" || bad "perl missing"
command -v timeout >/dev/null || command -v gtimeout >/dev/null \
  && ok "timeout/gtimeout available" || warn "no timeout command: brew install coreutils"

echo "Project"
mix deps.get >/dev/null 2>&1 && ok "mix deps.get" || bad "mix deps.get failed"
if mix test test/aoc_client_test.exs test/2025 >/tmp/aoc_preflight_test.log 2>&1; then
  ok "tests (client + 2025)"
else
  bad "tests failed: see /tmp/aoc_preflight_test.log"
fi

echo "AoC credentials"
if [[ -f .env ]] && grep -q '^\(export \)\?AOC_TOKEN=.' .env; then
  ok ".env has AOC_TOKEN"
  STATUS="$(mix aoc.status -y 2025 -d 1 2>/dev/null | tail -1)"
  if [[ "$STATUS" == *'"logged_in":true'* ]]; then
    ok "AoC session cookie is valid (logged in)"
    # Proves the solved-page parsing works on the live site (answers found).
    if [[ "$STATUS" == *'"parts_solved":2'* && "$STATUS" =~ \"answers\":\[\"[^\"]+\",\"[^\"]+\"\] ]]; then
      ok "parsed 2025 day 1 as solved with two answers"
    else
      bad "2025 day 1 not parsed as solved with two answers: $STATUS"
    fi
    LAST="$(mix aoc.status -y 2025 -d 12 2>/dev/null | tail -1)"
    if [[ "$LAST" == *'"parts_solved":2'* || ( "$LAST" == *'"parts_solved":1'* && "$LAST" != *'"final_answer":null'* ) ]]; then
      ok "final-day page understood (2025 day 12)"
    else
      bad "final-day page not understood (2025 day 12): $LAST"
    fi
  else
    bad "AoC session cookie rejected: log in at adventofcode.com and copy the 'session' cookie into .env"
  fi
else
  bad ".env with AOC_TOKEN=... missing in $REPO"
fi

echo "Git"
[[ "$(git rev-parse --abbrev-ref HEAD)" == "main" ]] && ok "on main" || warn "not on main (runner checks out main)"
[[ -z "$(git status --porcelain)" ]] && ok "clean working tree" || warn "working tree has changes; git pull --ff-only may fail"
git fetch -q origin && ok "git fetch origin" || bad "git fetch failed (SSH key / network)"
git push --dry-run -q origin main >/dev/null 2>&1 && ok "git push --dry-run origin main" || bad "cannot push to origin main"
[[ "$(git check-ignore input puzzles/x submissions/x logs/x .env | wc -l | tr -d ' ')" == 5 ]] \
  && ok "input/puzzles/submissions/logs/.env are gitignored" || bad "secret or puzzle paths are not gitignored"

if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
  ok "gh is signed in (daily pull requests)"
else
  bad "gh missing or not signed in: the daily run cannot open pull requests"
fi
[[ ! -e .aoc_dry_run ]] && ok "no rehearsal marker in the checkout" || bad ".aoc_dry_run exists here: nothing would be submitted; delete it"

echo "Claude"
if [[ $HAVE_CLI -eq 1 ]]; then
  REPLY="$(perl -e 'alarm 120; exec @ARGV' claude -p "Reply with exactly: READY" --model "${AOC_MODEL:-claude-opus-5-5}" 2>&1 | tail -1)"
  [[ "$REPLY" == *READY* ]] && ok "claude -p answers (logged in, model available)" || bad "claude -p failed: $REPLY"
fi
TASK="$HOME/.claude/scheduled-tasks/aoc-daily-solve/SKILL.md"
if [[ -f "$TASK" ]] && grep -q "automation/daily_task.md" "$TASK"; then
  ok "Claude app task aoc-daily-solve exists (check that it is enabled in the app)"
elif [[ $HAVE_CLI -eq 1 ]]; then
  warn "no Claude app task aoc-daily-solve (fine if launchd runs run_day.sh)"
else
  bad "no Claude app task aoc-daily-solve and no claude CLI: nothing will run the daily solve"
fi

echo "Machine"
SLEEP="$(pmset -g 2>/dev/null | awk '$1=="sleep"{print $2}')"
[[ "$SLEEP" == "0" ]] && ok "system sleep disabled" || warn "system sleep is '$SLEEP' min: set 'sudo pmset -a sleep 0' or keep it awake at 06:00"
if launchctl list 2>/dev/null | awk '$3=="com.github.royveshovda.aoc"{f=1} END{exit !f}'; then
  if [[ -f "$TASK" ]]; then bad "launchd job AND Claude app task are both set up: remove one (install_launchd.sh --uninstall)"
  else ok "launchd job loaded"; fi
elif [[ ! -f "$TASK" ]]; then
  warn "launchd job not loaded yet: automation/install_launchd.sh"
fi

echo
if [[ $FAIL -eq 0 ]]; then echo "Preflight passed."; else echo "Preflight FAILED."; fi
exit $FAIL
