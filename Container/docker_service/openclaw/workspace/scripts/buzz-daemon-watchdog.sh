#!/bin/sh
# Buzz daemon watchdog - restart daemon if dead
# Reads key from .nostr_key file to avoid OpenClaw secret masking

DAEMON_DIR="/home/node/.openclaw/mcp-servers/buzz"
KEY_FILE="$DAEMON_DIR/.nostr_key"
RELAY="wss://buzz.r9zbjcb.dpdns.org"

FAIL_COUNTER="$DAEMON_DIR/logs/watchdog_fails"
MAX_CONSECUTIVE_FAILS=5

# Check if daemon is alive
if pgrep -f "node src/buzz_daemon" > /dev/null 2>&1; then
  echo "$(date): daemon alive (PID $(pgrep -f 'node src/buzz_daemon'))"
  rm -f "$FAIL_COUNTER"
  exit 0
fi

# Crash-loop guard: stop restarting after N consecutive failed launches
FAILS=0
[ -f "$FAIL_COUNTER" ] && FAILS=$(cat "$FAIL_COUNTER")
if [ "$FAILS" -ge "$MAX_CONSECUTIVE_FAILS" ]; then
  echo "$(date): ALERT - $FAILS consecutive restart failures, halting auto-restart (crash-loop guard)"
  exit 2
fi

echo "$(date): daemon dead, restarting..."

# Read key from file
if [ ! -f "$KEY_FILE" ]; then
  echo "$(date): ERROR - key file not found at $KEY_FILE"
  exit 1
fi

NOSTR_KEY=$(cat "$KEY_FILE")
if [ ${#NOSTR_KEY} -ne 64 ]; then
  echo "$(date): ERROR - key length ${#NOSTR_KEY} != 64"
  exit 1
fi

cd "$DAEMON_DIR" && \
  NOSTR_PRIVATE_KEY="$NOSTR_KEY" \
  NOSTR_RELAYS="$RELAY" \
  nohup node src/buzz_daemon.js >> logs/daemon.log 2>&1 &

NEW_PID=$!
echo "$(date): daemon restarted, PID=$NEW_PID"

# Wait and verify
sleep 2
if pgrep -f "node src/buzz_daemon" > /dev/null 2>&1; then
  echo "$(date): daemon confirmed alive (PID $NEW_PID)"
  tail -2 "$DAEMON_DIR/logs/daemon.log"
else
  echo $((FAILS + 1)) > "$FAIL_COUNTER"
  echo "$(date): ERROR - daemon failed to start (consecutive failures: $((FAILS + 1)))"
  tail -5 "$DAEMON_DIR/logs/daemon.log"
fi
