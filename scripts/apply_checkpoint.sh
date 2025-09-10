#!/usr/bin/env bash
set -euo pipefail

# Apply the saved checkpoint patches and regenerate GN for headless_shell.
# Usage:
#   ./scripts/apply_checkpoint.sh </path/to/chromium/src>
# Example:
#   ./scripts/apply_checkpoint.sh ~/dev/chromium/src

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 </path/to/chromium/src>" >&2
  exit 2
fi

SRC_DIR="$1"
if [[ ! -d "$SRC_DIR/.git" ]]; then
  echo "error: $SRC_DIR does not look like a Chromium 'src' git checkout" >&2
  exit 2
fi

# Print the upstream commit this checkpoint was taken from, if available.
if [[ -f CHECKPOINT_SRC_COMMIT.txt ]]; then
  echo "Checkpoint upstream src commit: $(cat CHECKPOINT_SRC_COMMIT.txt)"
fi

# Apply patches
for p in patches/*.patch; do
  [[ -e "$p" ]] || continue
  echo "Applying $p ..."
  git -C "$SRC_DIR" apply --index "$p"
  echo "Applied $p"
done

echo "Writing GN args (build/args.gn) to out/Default/args.gn ..."
mkdir -p "$SRC_DIR/out/Default"
cp build/args.gn "$SRC_DIR/out/Default/args.gn"

echo "Generating build files with gn ..."
( cd "$SRC_DIR" && gn gen out/Default )

echo "Done. To build headless_shell:"
cat <<'EOF'
  cd "$SRC_DIR"
  autoninja -C out/Default headless_shell
  ./out/Default/headless_shell --disable-gpu --no-sandbox --dump-dom https://example.com
EOF

