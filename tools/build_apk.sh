#!/bin/bash
# Build the Android debug APK. Clears Godot's export cache first: it can keep stale
# converted .tres files when only their script changed (seen with RouteData.hazards).
set -e
cd "$(dirname "$0")/.."
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH=${GODOT_ANDROID_KEYSTORE_DEBUG_PATH:-$HOME/.android/debug.keystore}
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=${GODOT_ANDROID_KEYSTORE_DEBUG_USER:-androiddebugkey}
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=${GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD:-android}
export ANDROID_HOME=${ANDROID_HOME:-$HOME/Android/Sdk}
export JAVA_HOME=${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}
rm -rf .godot/exported
if [ ! -f android/.build_version ]; then  # Gradle build template (needed by the AdMob plugin)
  mkdir -p android/build
  unzip -qo "$HOME/.local/share/godot/export_templates/4.8.stable/android_source.zip" -d android/build
  echo "4.8.stable" > android/.build_version
  touch android/build/.gdignore
fi
mkdir -p build/android
if [ "$1" = "ac" ]; then  # style-comparison build (A+C art pack), installs next to the main app
  godot --headless --export-debug "Android AC" build/android/spacehopper-ac-debug.apk
else
  godot --headless --export-debug "Android" build/android/spacehopper-debug.apk
fi
