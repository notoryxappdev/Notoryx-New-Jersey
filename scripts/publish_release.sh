#!/usr/bin/env bash
# Publish an already-built APK to the public Releases repo.
# Requires: gh, and RELEASES_REPO_TOKEN with contents:write on
# notoryxappdev/Notoryx-New-Jersey-Releases.
#
# This script does not run unless you invoke it. John approves the first release.
set -euo pipefail
cd "$(dirname "$0")/.."

TAG="${1:-}"
APK="${2:-build/app/outputs/flutter-apk/app-release.apk}"
REPO="notoryxappdev/Notoryx-New-Jersey-Releases"

if [ -z "$TAG" ]; then
  echo "Usage: RELEASES_REPO_TOKEN=... $0 v1.0.0 [path-to.apk]"
  exit 1
fi
if [ -z "${RELEASES_REPO_TOKEN:-}" ]; then
  echo "Set RELEASES_REPO_TOKEN to a PAT that can write releases on $REPO"
  exit 1
fi
if [ ! -f "$APK" ]; then
  echo "APK not found: $APK"
  exit 1
fi

export GH_TOKEN="$RELEASES_REPO_TOKEN"
gh release create "$TAG" "$APK" \
  --repo "$REPO" \
  --title "Notoryx New Jersey $TAG" \
  --notes "Android APK for Notoryx New Jersey $TAG."
