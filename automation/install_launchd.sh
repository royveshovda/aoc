#!/usr/bin/env bash
# Install the launchd job that runs automation/run_day.sh in December.
# Run ONLY on the always-on Mac.
#
#   automation/install_launchd.sh                      install the daily job
#   automation/install_launchd.sh --uninstall          remove it
#   automation/install_launchd.sh --probe              run preflight.sh under launchd
#   automation/install_launchd.sh --probe --dry-run 2024 7
#                                                      run a dry run under launchd
#
# The probe proves that PATH, the claude login and the git SSH key also work
# in launchd's bare environment, not just in your terminal.
#
# Times are local (Europe/Oslo = UTC+1 in December). The 05:58 run sleeps until
# 06:00:05 (00:00:05 EST, the unlock). The 09:00 and 18:00 runs pick up anything
# unfinished. run_day.sh exits at once outside December.
set -euo pipefail

LABEL="com.github.royveshovda.aoc"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
AGENTS="$HOME/Library/LaunchAgents"
DOMAIN="gui/$(id -u)"
mkdir -p "$AGENTS" "$REPO/logs"

xml_args() { for a in "$@"; do printf '    <string>%s</string>\n' "$a"; done; }
interval() { printf '    <dict><key>Hour</key><integer>%d</integer><key>Minute</key><integer>%d</integer></dict>\n' "$1" "$2"; }

# write_plist LABEL PLIST SCHEDULE_XML OUT_LOG CMD...
write_plist() {
  local label="$1" plist="$2" schedule="$3" out="$4"; shift 4
  cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key>
  <array>
$(xml_args "$@")
  </array>
  <key>WorkingDirectory</key><string>$REPO</string>
$schedule
  <key>StandardOutPath</key><string>$out</string>
  <key>StandardErrorPath</key><string>$out</string>
</dict>
</plist>
EOF
  plutil -lint -s "$plist"
}

case "${1:-}" in
  --uninstall)
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    rm -f "$AGENTS/$LABEL.plist"
    echo "Removed $LABEL"
    ;;

  --probe)
    shift
    PLABEL="$LABEL.probe"
    PLIST="$AGENTS/$PLABEL.plist"
    OUT="$REPO/logs/launchd_probe.log"
    if [[ "${1:-}" == "--dry-run" ]]; then
      CMD=(/bin/bash "$REPO/automation/run_day.sh" "$@")
    else
      CMD=(/bin/bash "$REPO/automation/preflight.sh")
    fi
    : > "$OUT"
    write_plist "$PLABEL" "$PLIST" "  <key>RunAtLoad</key><true/>" "$OUT" "${CMD[@]}"
    launchctl bootout "$DOMAIN/$PLABEL" 2>/dev/null || true
    launchctl bootstrap "$DOMAIN" "$PLIST"
    echo "Probe started under launchd: ${CMD[*]}"
    # Wait for the job to finish (launchctl print shows "state = running" while active).
    sleep 2
    while launchctl print "$DOMAIN/$PLABEL" 2>/dev/null | grep -q "state = running"; do sleep 5; done
    STATUS="$(launchctl print "$DOMAIN/$PLABEL" 2>/dev/null | awk -F'= ' '/last exit code/{print $2; exit}')"
    launchctl bootout "$DOMAIN/$PLABEL" 2>/dev/null || true
    rm -f "$PLIST"
    cat "$OUT"
    echo "Probe exit code: ${STATUS:-unknown} (log: $OUT)"
    ;;

  "")
    PLIST="$AGENTS/$LABEL.plist"
    SCHEDULE="  <key>StartCalendarInterval</key>
  <array>
$(interval 5 58)$(interval 9 0)$(interval 18 0)
  </array>"
    write_plist "$LABEL" "$PLIST" "$SCHEDULE" "$REPO/logs/launchd.log" /bin/bash "$REPO/automation/run_day.sh"
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    launchctl bootstrap "$DOMAIN" "$PLIST"
    echo "Installed $LABEL -> $PLIST (05:58, 09:00, 18:00 local; active only in December)"
    ;;

  *)
    echo "usage: $0 [--uninstall | --probe [--dry-run YEAR DAY]]"; exit 2
    ;;
esac
