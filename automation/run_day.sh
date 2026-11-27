#!/usr/bin/env bash
# Daily Advent of Code runner: wait for unlock, let Claude Code solve, submit,
# report, commit and push. Safe to re-run: progress is read from the AoC site.
#
#   automation/run_day.sh                     # today's puzzle (AoC time zone)
#   automation/run_day.sh 2026 3              # a specific day
#   automation/run_day.sh --dry-run 2024 7    # rehearsal on a solved day: throwaway
#                                             # worktree, no submit, no commit, no push
#
# Optional environment (put it in .env next to AOC_TOKEN):
#   AOC_MODEL       Claude model (default claude-opus-5-5)
#   AOC_MAX_MINUTES hard stop for the Claude run (default 180)
#   NTFY_TOPIC      if set, send a push notification via ntfy.sh when done
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO"

# launchd/cron start with a bare PATH: add mise shims, Homebrew and ~/.local/bin.
export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1; shift
  [[ $# -eq 2 ]] || { echo "usage: $0 --dry-run YEAR DAY"; exit 2; }
fi

if [[ -f .env ]]; then set -a; source .env; set +a; fi
: "${AOC_TOKEN:?AOC_TOKEN missing - add it to $REPO/.env}"

# AoC day in EST, looking 10 minutes ahead so a 05:58 local start targets the
# puzzle that unlocks at 06:00 (00:00 EST).
aoc_date() { TZ=America/New_York date -v+10M "+$1"; }
YEAR="${1:-$(aoc_date %Y)}"
DAY="${2:-$(aoc_date %-d)}"
MODEL="${AOC_MODEL:-claude-opus-5-5}"
MAX_MINUTES="${AOC_MAX_MINUTES:-180}"

if [[ $# -eq 0 && ( "$(aoc_date %m)" != "12" || "$DAY" -gt 25 ) ]]; then
  echo "Not an Advent day ($YEAR-$DAY); nothing to do."; exit 0
fi

mkdir -p logs
LOG="logs/${YEAR}_${DAY}$([[ $DRY_RUN -eq 1 ]] && echo _dryrun).log"
exec > >(tee -a "$LOG") 2>&1
echo "=== $(date -u +%FT%TZ) run_day $YEAR/$DAY dry_run=$DRY_RUN ==="

notify() {
  echo "NOTIFY: $1"
  if [[ -n "${NTFY_TOPIC:-}" ]]; then
    curl -fsS -m 10 -H "Title: AoC $YEAR day $DAY" -d "$1" "https://ntfy.sh/$NTFY_TOPIC" >/dev/null || true
  fi
}

LOCK="/tmp/aoc_run_day.lock"
if ! mkdir "$LOCK" 2>/dev/null; then echo "Another run is active ($LOCK)"; exit 0; fi
CLEANUP=('rmdir "$LOCK"')
trap 'for c in "${CLEANUP[@]}"; do eval "$c"; done' EXIT

if [[ $DRY_RUN -eq 0 ]]; then
  git checkout -q main
  git pull -q --ff-only
fi
mix deps.get >/dev/null
mix compile >/dev/null 2>&1 || mix compile

# Sleep until 5 s after the unlock (00:00 EST) instead of polling the site early.
UNLOCK="$(TZ=America/New_York date -j -f "%Y-%m-%d %H:%M:%S" "$YEAR-12-$(printf %02d "$DAY") 00:00:05" +%s)"
NOW="$(date +%s)"
if (( UNLOCK > NOW && UNLOCK - NOW < 1800 )); then
  echo "Sleeping $((UNLOCK - NOW))s until unlock"; sleep $((UNLOCK - NOW))
fi

# Read state (polls every 30 s for up to 20 minutes if still locked).
STATUS="$(mix aoc.puzzle -y "$YEAR" -d "$DAY" --wait 20 | tail -1)"
echo "status: $STATUS"

if [[ "$STATUS" == *'"logged_in":false'* ]]; then
  notify "AoC session cookie has expired. Refresh AOC_TOKEN in $REPO/.env"
  exit 1
fi
if [[ $DRY_RUN -eq 0 && "$STATUS" == *'"parts_solved":2'* && -f "reports/$YEAR/$DAY.md" ]]; then
  echo "Already done."; exit 0
fi

PROMPT="$(sed -e "s/{{YEAR}}/$YEAR/g" -e "s/{{DAY}}/$DAY/g" automation/solve_prompt.md)"
EXTRA_DENY=()

if [[ $DRY_RUN -eq 1 ]]; then
  [[ "$STATUS" == *'"parts_solved":2'* ]] || { echo "Dry run needs a day you have already solved."; exit 2; }
  WT="$(mktemp -d)/aoc-dryrun"
  BRANCH="dryrun/$YEAR-$DAY-$(date +%s)"
  git worktree add -q -b "$BRANCH" "$WT" HEAD
  CLEANUP+=("cd '$REPO'; git worktree remove --force '$WT'; git branch -q -D '$BRANCH'")
  ln -s "$REPO/.env" "$WT/.env"
  mkdir -p "$WT/input" && cp "$REPO"/input/"${YEAR}_${DAY}"*.txt "$WT/input/" 2>/dev/null || true
  rm -f "$WT/lib/$YEAR/$DAY.ex" "$WT/test/$YEAR/${DAY}_test.exs" "$WT/reports/$YEAR/$DAY.md"
  cd "$WT"
  mix deps.get >/dev/null
  PROMPT+="

## DRY RUN OVERRIDE (takes precedence over the steps above)

This is a rehearsal on a day that is already solved. Do not run
\`mix aoc.submit\`, \`git commit\` or \`git push\`. Wherever the steps say to
submit, compare your answer with the accepted answer for that part in the
\`answers\` field of \`mix aoc.status\` instead: equal means correct, different
means wrong (and counts toward rule 4). Part 2 is already visible in the
puzzle file. Still write the report, and finish by printing the report path."
  EXTRA_DENY=("Bash(mix aoc.submit:*)" "Bash(git commit:*)" "Bash(git push:*)")
fi

# Hard wall-clock limit without needing GNU coreutils.
run_with_timeout() { perl -e 'alarm shift; exec @ARGV' "$@"; }

set +e
source "$REPO/automation/claude_flags.sh"
run_with_timeout $((MAX_MINUTES * 60)) claude -p "$PROMPT" \
  --model "$MODEL" \
  --permission-mode acceptEdits \
  --allowedTools "${CLAUDE_ALLOW[@]}" \
  --disallowedTools "${CLAUDE_DENY[@]}" ${EXTRA_DENY[@]+"${EXTRA_DENY[@]}"}
CLAUDE_EXIT=$?
set -e

if [[ $DRY_RUN -eq 1 ]]; then
  mkdir -p "$REPO/logs/dryrun"
  [[ -f "reports/$YEAR/$DAY.md" ]] && cp "reports/$YEAR/$DAY.md" "$REPO/logs/dryrun/${YEAR}_${DAY}_report.md"
  [[ -f "lib/$YEAR/$DAY.ex" ]] && cp "lib/$YEAR/$DAY.ex" "$REPO/logs/dryrun/${YEAR}_${DAY}.ex"
  echo "Dry run finished (claude exit $CLAUDE_EXIT). Artifacts in logs/dryrun/."
  exit $CLAUDE_EXIT
fi

FINAL="$(mix aoc.status -y "$YEAR" -d "$DAY" | tail -1)"
echo "final: $FINAL (claude exit $CLAUDE_EXIT)"
STARS="$(sed -E 's/.*"parts_solved":([0-9]).*/\1/' <<<"$FINAL")"
notify "Stars: $STARS/2. Report: https://github.com/royveshovda/aoc/blob/main/reports/$YEAR/$DAY.md"
