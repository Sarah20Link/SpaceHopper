# Status

**Phase:** M2 vertical slice complete (v0.2.0-m2): feedback round 1 done (animated title/intro, double jump, icon, dark-matter clarity). Style taste test B+ vs A+C pending user decision; then playtest (docs/playtest.md).
**Last update:** 2026-12-14

## Done
- M0 plan approved. Art: B+ (v3 palette, pilot on foot) in `concepts/bplus/`.
- Godot 4.8 project: input router, touch stick/button, test runner (14 tests pass).
- Flight prototype (scheme A relative drag, B stick + dash) and side-view planet prototype
  (scheme A stick + buttons, B zones + swipe). Greybox.
- Android debug APK builds (export templates 4.8, build-tools 36.1.0 installed) and runs at 60 fps
  on the emulator (Medium_Phone_API_37.0, 1600x720 landscape).

## Known issues / open items
- Not yet played by a human on a real phone: multi-touch, thermal gate, Rust Warden, towed-back path. The user has no Android phone; the playtest covers this.
- Balance numbers are first guesses; tune after the playtest.
- Tileset has no ceiling tiles; only 1 hull (scope: 2). Both are M4.
- Engines and weapons have no visual parts on the ship (only paint shows); see docs/ideas.md.
- Pickup ids come from map cell coordinates; must become stable names before the first public release (docs/decisions.md).
- Flight runtime dimming of the nebula and the light paint tint are ponytail shortcuts in flight.gd.
- Art style: B+ vs A+C taste test pending; the user decides with their partner. The A+C pack is in assets/style_ac (build: `tools/build_apk.sh ac`).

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
`tools/build_apk.sh` (clears Godot's export cache first; stale cache once dropped route hazards).
