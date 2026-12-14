# Status

**Phase:** M1 done (provisional, emulator only). Flight: drag + double-tap dash. Planet: both schemes as a setting. Next: M2 vertical slice.
**Last update:** 2026-12-14

## Done
- M0 plan approved. Art: B+ (v3 palette, pilot on foot) in `concepts/bplus/`.
- Godot 4.8 project: input router, touch stick/button, test runner (14 tests pass).
- Flight prototype (scheme A relative drag, B stick + dash) and side-view planet prototype
  (scheme A stick + buttons, B zones + swipe). Greybox.
- Android debug APK builds (export templates 4.8, build-tools 36.1.0 installed) and runs at 60 fps
  on the emulator (Medium_Phone_API_37.0, 1600x720 landscape).

## Known issues
- Pilot spawns close to the left wall (planet proto).
- No project icon yet (export warning only).
- Multi-touch (stick + jump at once) not verifiable on the emulator; needs a real phone.
- Pilot run frames need a hand-polish pass later (3 px legs).

## Needs user
- Real-device test when a borrowed or test Android phone is available.

## Next
- M2 vertical slice with the chosen schemes.

## Build APK
GODOT_ANDROID_KEYSTORE_DEBUG_PATH=~/.android/debug.keystore GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android ANDROID_HOME=~/Android/Sdk godot --headless --export-debug Android build/android/spacehopper-debug.apk
