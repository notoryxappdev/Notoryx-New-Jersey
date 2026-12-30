#!/usr/bin/env bash
# Build a release APK. Uses android/key.properties when present.
# For a debug-signed test APK:
#   NOTORYX_ALLOW_DEBUG_SIGNED_RELEASE=true ./scripts/build_release_apk.sh
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
flutter build apk --release
echo "APK: build/app/outputs/flutter-apk/app-release.apk"
