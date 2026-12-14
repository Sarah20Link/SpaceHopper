# Status

**Phase:** M2 vertical slice playable end to end on the emulator (title → intro → dock → Mars Outskirts → dock → routes → flight). Polish pass + review next.
**Last update:** 2026-12-14

## Done
- M0 plan approved. Art: B+ (v3 palette, pilot on foot) in `concepts/bplus/`.
- Godot 4.8 project: input router, touch stick/button, test runner (14 tests pass).
- Flight prototype (scheme A relative drag, B stick + dash) and side-view planet prototype
  (scheme A stick + buttons, B zones + swipe). Greybox.
- Android debug APK builds (export templates 4.8, build-tools 36.1.0 installed) and runs at 60 fps
  on the emulator (Medium_Phone_API_37.0, 1600x720 landscape).

## Known issues / polish list (M2)
- Button text (cream on gold) has low contrast; use dark text on gold buttons.
- Route select: hazard icons missing (empty row), no background; plain.
- Flight HUD: hull/shield bars read as one block; dark-matter zone is a flat rectangle.
- Nebula dimmed and paint tint lightened at runtime (ponytail notes in flight.gd); cleaner art fix later.
- Planet: background layers drift down when the camera climbs (less mesa on the plateau).
- Thermal gate, Rust Warden fight, towed-back path: tested in code/headless only, not yet played by a human.
- Multi-touch unverified (emulator = one finger). No project icon yet.
- SFX not yet listened to.

## Needs user
- Real-device test when a borrowed or test Android phone is available.

## M2 tasks
| # | Task | Owner | Files |
|---|---|---|---|
| 1 | Core: GameState, SaveService, Platform, data defs, balance | Builder | autoload/, data/, tests/test_core_* |
| 2 | Slice art + SFX in B+ v3 + manifest | Artist | tools/art/, assets/generated/, assets/fonts/, assets/manifest.json |
| 3 | Planet slice: Mars Outskirts | Builder | planet/ |
| 4 | Flight slice: route select + flight | Builder | flight/ |
| 5 | Ship screen, builder, menus, intro, settings | Builder | ui/ |
| 6 | Integration, APK, review | Overwatch + Reviewer | project.godot, glue |

## Build APK
GODOT_ANDROID_KEYSTORE_DEBUG_PATH=~/.android/debug.keystore GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android ANDROID_HOME=~/Android/Sdk godot --headless --export-debug Android build/android/spacehopper-debug.apk
