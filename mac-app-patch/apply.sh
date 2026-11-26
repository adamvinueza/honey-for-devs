#!/bin/sh
# Apply the OpenCode v2 scanner fix to the Honey for Mac app bundle.
# Idempotent: re-running on an already patched bundle exits 0.
set -eu

APP="${1:-/Applications/HoneyForMac.app}"
HONEY="$APP/Contents/Resources/honey"
TARGET="$HONEY/bin/usage.js"
PATCH="$(cd "$(dirname "$0")" && pwd)/opencode-v2.patch"
BACKUP_DIR="$HOME/.local/share/honey-backup"

die() { printf '%s\n' "error: $*" >&2; exit 1; }

[ -d "$APP" ] || die "app not found: $APP"
[ -f "$TARGET" ] || die "usage.js not found in $APP"
[ -f "$PATCH" ] || die "patch not found: $PATCH"
command -v node >/dev/null || die "node is required (Honey needs it too)"
command -v sqlite3 >/dev/null || die "sqlite3 is required"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist" 2>/dev/null || echo unknown)
BID=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$APP/Contents/Info.plist" 2>/dev/null || echo "")
printf 'Honey for Mac %s at %s\n' "$VERSION" "$APP"

if grep -q "session_message" "$TARGET"; then
  printf 'already patched, nothing to do\n'
  exit 0
fi

mkdir -p "$BACKUP_DIR"
if [ ! -f "$BACKUP_DIR/usage.js.orig" ]; then
  cp "$TARGET" "$BACKUP_DIR/usage.js.orig"
  printf 'backed up original to %s\n' "$BACKUP_DIR/usage.js.orig"
fi

# Refuse to half-apply: a failed dry run means the bundle changed under us.
if ! patch -p1 --dry-run --forward -d "$HONEY" <"$PATCH" >/dev/null 2>&1; then
  die "patch does not apply to this build (Honey $VERSION). Re-port mac-app-patch/opencode-v2.patch against the new bin/usage.js."
fi
patch -p1 --forward -d "$HONEY" <"$PATCH"
printf 'patched %s\n' "$TARGET"

# The bundle's signature is now stale; ad-hoc sign so macOS still launches it.
if command -v codesign >/dev/null; then
  codesign --force --deep --sign - "$APP" 2>/dev/null || printf 'warning: ad-hoc signing failed; the app may refuse to launch\n'
fi

RUNNING=""
if pgrep -f "$APP/Contents/MacOS/" >/dev/null 2>&1; then
  RUNNING=1
  if [ -n "$BID" ]; then
    osascript -e "quit app id \"$BID\"" >/dev/null 2>&1 || true
    sleep 1
  fi
fi

if node "$HONEY/bin/usage.js" --client opencode --json >/dev/null 2>"$BACKUP_DIR/usage.err"; then
  printf 'verify: scanner ran clean\n'
else
  printf 'verify: scanner failed, see %s\n' "$BACKUP_DIR/usage.err" >&2
fi

if [ -n "$RUNNING" ]; then
  open -a "$APP"
  printf 'restarted Honey\n'
fi

printf 'done — open the menu bar item to refresh the report\n'
