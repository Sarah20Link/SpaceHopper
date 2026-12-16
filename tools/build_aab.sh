#!/bin/bash
# Build the signed Play Store release AAB. Needs the release keystore env vars (never stored in the repo).
set -e
cd "$(dirname "$0")/.."
for v in GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD; do
  [ -n "${!v}" ] || { echo "ERROR: $v is not set. See docs/release.md (keystore step)." >&2; exit 1; }
done
[ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ] || { echo "ERROR: keystore file not found: $GODOT_ANDROID_KEYSTORE_RELEASE_PATH" >&2; exit 1; }
export ANDROID_HOME=${ANDROID_HOME:-$HOME/Android/Sdk}
export JAVA_HOME=${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}
rm -rf .godot/exported
if [ ! -f android/.build_version ]; then
  mkdir -p android/build
  unzip -qo "$HOME/.local/share/godot/export_templates/4.8.stable/android_source.zip" -d android/build
  echo "4.8.stable" > android/.build_version
  touch android/build/.gdignore
fi
mkdir -p build/android
godot --headless --export-release "Android Release" build/android/spacehopper-release.aab
