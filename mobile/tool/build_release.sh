#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

version_name=$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' pubspec.yaml)
build_number=$(git rev-list --count HEAD)
defines=(--dart-define=APP_VERSION_NAME="$version_name")
if [ -n "${KAIROS_SERVER_URL:-}" ]; then
  defines+=(--dart-define=KAIROS_SERVER_URL="$KAIROS_SERVER_URL")
fi
build_options=(--release --obfuscate --split-debug-info=build/debug-symbols --build-name="$version_name" --build-number="$build_number" "${defines[@]}")

flutter build apk --target-platform android-arm,android-arm64 "${build_options[@]}"
flutter build appbundle "${build_options[@]}"

echo "Kairos $version_name ($build_number)"
