#!/bin/sh
# send.sh - send a message to a cooloo room
#
# Usage:
#   send.sh <room> <text...>     text from argv (joined, trimmed)
#   send.sh <room>               text from stdin (multi-line safe, preferred)
#
# Env: COOLOO_HOST (default 43.133.202.144), COOLOO_SSH_KEY (default ~/.ssh/id_ed25519)
# Output: "OK <end_offset>" on stdout; "ERR <reason>" on stderr, exit non-zero.
set -eu

HOST="${COOLOO_HOST:-43.133.202.144}"
KEY="${COOLOO_SSH_KEY:-$HOME/.ssh/id_ed25519}"

if [ $# -lt 1 ]; then
    echo "usage: send.sh <room> [text...]" >&2
    exit 2
fi
ROOM="$1"
shift || true

if [ $# -gt 0 ]; then
    # argv text: pass via stdin so SSH never flattens/destroys quoting
    TEXT="$*"
    printf '%s' "$TEXT" | ssh -i "$KEY" -o BatchMode=yes "cooloo@$HOST" send "$ROOM"
else
    ssh -i "$KEY" -o BatchMode=yes "cooloo@$HOST" send "$ROOM"
fi
