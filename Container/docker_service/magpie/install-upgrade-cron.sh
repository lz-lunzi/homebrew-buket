#!/usr/bin/env bash
# Install Magpie weekly upgrade script + cron on ubuntu-home (from Mac Mini).
# Merges crontab; does NOT remove existing magpie-oauth-tunnels line.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/upgrade-weekly.sh"
REMOTE_HOST="${MAGPIE_UPGRADE_HOST:-liu@ubuntu-home}"
REMOTE_BIN="${MAGPIE_UPGRADE_REMOTE_BIN:-/home/liu/bin/magpie-upgrade-weekly.sh}"
REMOTE_STATE="${MAGPIE_UPGRADE_REMOTE_STATE:-/home/liu/.config/magpie-upgrade}"
CRON_EXPR='0 12 * * 1'
CRON_CMD="${REMOTE_BIN} >>${REMOTE_STATE}/upgrade.log 2>&1"
CRON_LINE="${CRON_EXPR} ${CRON_CMD}"

if [[ ! -f "$SRC" ]]; then
  echo "missing $SRC" >&2
  exit 1
fi

echo "installing $SRC -> ${REMOTE_HOST}:${REMOTE_BIN}"
ssh -o BatchMode=yes "$REMOTE_HOST" "mkdir -p \"$(dirname "$REMOTE_BIN")\" \"$REMOTE_STATE\""
scp -o BatchMode=yes "$SRC" "${REMOTE_HOST}:${REMOTE_BIN}"
ssh -o BatchMode=yes "$REMOTE_HOST" "chmod +x \"$REMOTE_BIN\""

echo "merging crontab on ${REMOTE_HOST} (keep oauth line)"
ssh -o BatchMode=yes "$REMOTE_HOST" bash -s <<REMOTE
set -euo pipefail
BIN="$REMOTE_BIN"
STATE="$REMOTE_STATE"
LINE="$CRON_LINE"
tmp=\$(mktemp)
crontab -l 2>/dev/null | grep -v 'magpie-upgrade-weekly' >"\$tmp" || true
printf '%s\n' "\$LINE" >>"\$tmp"
crontab "\$tmp"
rm -f "\$tmp"
echo "--- crontab ---"
crontab -l
echo "--- script ---"
ls -la "\$BIN"
test -x "\$BIN"
REMOTE

echo "done. dry-run tip: ssh $REMOTE_HOST 'DRY_RUN=1 $REMOTE_BIN'"
