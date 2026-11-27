# Sourced by run_day.sh (and usable for smoke tests): the tool policy for the
# unattended Claude run. Deny rules win over allow rules.
CLAUDE_ALLOW=(
  "Read" "Edit" "Write" "Glob" "Grep"
  "Bash(mix:*)" "Bash(timeout:*)" "Bash(gtimeout:*)" "Bash(sleep:*)"
  "Bash(ls:*)" "Bash(cat:*)" "Bash(head:*)" "Bash(tail:*)" "Bash(wc:*)"
  "Bash(grep:*)" "Bash(sed:*)" "Bash(echo:*)" "Bash(mkdir:*)" "Bash(sort:*)" "Bash(uniq:*)"
  "Bash(git status:*)" "Bash(git diff:*)" "Bash(git log:*)"
  "Bash(git add:*)" "Bash(git commit:*)" "Bash(git push)"
)
CLAUDE_DENY=(
  "Read(./.env)" "Bash(cat .env:*)" "Bash(env:*)" "Bash(printenv:*)"
  "Bash(curl:*)" "Bash(wget:*)" "Bash(git add -A:*)" "Bash(git add .:*)"
  "WebFetch" "WebSearch"
)
