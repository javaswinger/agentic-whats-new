#!/usr/bin/env bash
# One-time local setup: creates the git-ignored config, downloads app icons, and generates
# the Xcode project. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")/.."

CFG=Config/Local.xcconfig
TV_REMOTE_CFG=../agentic-tv-remote/Config/Local.xcconfig

# 1. Local build settings (team ID and the two shared keys come from TV Remote when it's next door)
if [ ! -f "$CFG" ]; then
  cp Config/Local.xcconfig.example "$CFG"
  if [ -f "$TV_REMOTE_CFG" ]; then
    for NAME in DEVELOPMENT_TEAM TMDB_KEY MDBLIST_KEY; do
      VALUE=$(grep -E "^$NAME *=" "$TV_REMOTE_CFG" | head -1 | sed -E "s/^$NAME *= *//" || true)
      if [ -n "$VALUE" ]; then
        sed -E "s|^$NAME *=.*|$NAME = $VALUE|" "$CFG" > "$CFG.tmp" && mv "$CFG.tmp" "$CFG"
        echo "Copied $NAME from TV Remote"
      fi
    done
  fi
  echo "Created $CFG. Add your WATCHMODE_KEY (and anything still empty) to it."
fi

# 2. Streaming app icons (optional; needs the internet)
./scripts/fetch_app_icons.sh || true

# 3. Xcode project
if ! command -v xcodegen >/dev/null; then
  echo "Install XcodeGen first: brew install xcodegen" >&2
  exit 1
fi
xcodegen
echo "Done. Open WhatsNew.xcodeproj"
