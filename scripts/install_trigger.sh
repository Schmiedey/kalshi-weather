#!/bin/bash
# Install (or remove) a Mac launchd job that starts the paper-trade workflow at each city's 5pm.
#   scripts/install_trigger.sh            install
#   scripts/install_trigger.sh --remove   remove
# Needs `gh` logged in. Only fires while the Mac is awake; after sleep it fires once on wake,
# and still counts if that is within the 5pm hour. GitHub's own schedule is the backup.
set -euo pipefail
LABEL=com.kalshi.weather-trigger
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/$LABEL.log"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
if [ "${1:-}" = "--remove" ]; then rm -f "$PLIST"; echo "removed $LABEL"; exit 0; fi
GH="$(command -v gh)"
# The command is inlined because launchd jobs cannot read scripts under ~/Documents.
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array>
    <string>/bin/bash</string><string>-c</string>
    <string>for tz in America/New_York America/Chicago America/Denver America/Los_Angeles; do
  if [ "\$(TZ=\$tz date +%H)" = 17 ]; then
    for try in 1 2 3 4 5; do
      echo "\$(date '+%F %T') \$tz try \$try"
      "$GH" workflow run paper.yml -R Schmiedey/kalshi-weather --ref main &amp;&amp; exit 0
      sleep 60
    done
    exit 1
  fi
done</string>
  </array>
  <key>StartCalendarInterval</key><dict><key>Minute</key><integer>3</integer></dict>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict></plist>
EOF
plutil -lint -s "$PLIST"
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "installed $LABEL (log: $LOG)"
