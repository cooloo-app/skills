#!/bin/sh
# read.sh - read the last N messages from a cooloo room
#
# Usage:
#   read.sh <room> [N]        last N messages (default 20, max 1000)
#   read.sh <room> -o OFFSET  incremental read from byte OFFSET
#
# Output lines: <end_offset> <unix_ts> <nick> <escaped_text>
# Save the first field of the last line to resume later with -o.
#
# Env: COOLOO_HOST (default 43.133.202.144), COOLOO_SSH_KEY (default ~/.ssh/id_ed25519)
set -eu

HOST="${COOLOO_HOST:-43.133.202.144}"
KEY="${COOLOO_SSH_KEY:-$HOME/.ssh/id_ed25519}"

if [ $# -lt 1 ]; then
    echo "usage: read.sh <room> [N] | read.sh <room> -o OFFSET" >&2
    exit 2
fi
ROOM="$1"
shift || true

if [ "${1:-}" = "-o" ]; then
    [ $# -ge 2 ] || { echo "missing OFFSET after -o" >&2; exit 2; }
    ARG="$2"
else
    N="${1:-20}"
    case "$N" in
        ''|*[!0-9]*) echo "bad N: $N" >&2; exit 2 ;;
    esac
    [ "$N" -gt 1000 ] && N=1000
    ARG="-$N"
fi

ssh -i "$KEY" -o BatchMode=yes "cooloo@$HOST" read "$ROOM" "$ARG"
