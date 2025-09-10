#!/usr/bin/env bash
set -euo pipefail

# Dev helper to run headless_shell with sensible defaults.
# Usage examples:
#   scripts/run_headless_dev.sh                           # opens https://example.com
#   scripts/run_headless_dev.sh https://chromium.org
#   PORT=9333 scripts/run_headless_dev.sh --enable-gpu    # forwards extra flags
#   scripts/run_headless_dev.sh -- http://localhost:3000  # use -- to separate URL/flags

# Resolve repo root (this script may be invoked from subdirs)
ROOT_DIR="$(cd "$(dirname "$0")"/.. && pwd)"
cd "$ROOT_DIR"

OUT_DIR="${OUT_DIR:-out/headless-dev}"
BIN="$OUT_DIR/headless_shell"
PORT="${PORT:-9222}"
PROFILE_DIR="${PROFILE_DIR:-$ROOT_DIR/.headless-profile}"
CRASH_DIR="${CRASH_DIR:-$ROOT_DIR/.headless-crashes}"
WINDOW_SIZE="${WINDOW_SIZE:-1280,800}"

# Basic checks
if [[ ! -x "$BIN" ]]; then
  echo "[!] $BIN not found or not executable."
  echo "    Build it with: autoninja -C $OUT_DIR headless_shell"
  exit 2
fi

# Ensure dirs exist
mkdir -p "$PROFILE_DIR" "$CRASH_DIR"

# If no args, default to example page
DEFAULT_URL="https://example.com"
EXTRA_ARGS=()
URL=""

# Allow "--" to separate flags and URL, or just pass a URL as first arg.
if [[ $# -gt 0 ]]; then
  # If the first arg is '--', skip it and treat the rest as args/URL
  if [[ "$1" == "--" ]]; then
    shift
  fi
  # If any bare token looks like a URL (starts with http or file:), treat first as URL
  for arg in "$@"; do
    if [[ "$arg" == http:* || "$arg" == https:* || "$arg" == file:* ]]; then
      URL="$arg"
      # Remove this arg from the list
      for a in "$@"; do
        [[ "$a" == "$arg" ]] && continue
        EXTRA_ARGS+=("$a")
      done
      break
    fi
  done
  # If no URL discovered, just forward all args as flags and use default URL
  if [[ -z "$URL" ]]; then
    EXTRA_ARGS=("$@")
    URL="$DEFAULT_URL"
  fi
else
  URL="$DEFAULT_URL"
fi

# Print a helpful header
cat <<EOF
[headless-dev] binary      : $BIN
[headless-dev] out dir     : $OUT_DIR
[headless-dev] profile dir : $PROFILE_DIR
[headless-dev] crash dir   : $CRASH_DIR
[headless-dev] port        : $PORT
[headless-dev] window size : $WINDOW_SIZE
[headless-dev] url         : $URL
[headless-dev] extra args  : ${EXTRA_ARGS[*]:-<none>}
EOF

# Warn if port is already in use
if command -v lsof >/dev/null 2>&1; then
  if lsof -iTCP:"$PORT" -sTCP:LISTEN -Pn >/dev/null 2>&1; then
    echo "[!] Port $PORT appears to be in use. Continue in 3s... (Ctrl-C to abort)"
    sleep 3
  fi
fi

# Exec headless_shell
exec "$BIN" \
  --remote-debugging-port="$PORT" \
  --user-data-dir="$PROFILE_DIR" \
  --window-size="$WINDOW_SIZE" \
  --deterministic-mode \
  --crash-dumps-dir="$CRASH_DIR" \
  "${EXTRA_ARGS[@]}" \
  "$URL"

