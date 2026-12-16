# Status

**Phase:** M7 Android store prep done (release AAB preset, store docs, graphics in store/android). Real AdMob with test ids. Waiting on user: Play account, keystore, AdMob ids, privacy-policy hosting, playtest (docs/release.md).
**Last update:** 2026-12-15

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
- Tilesets have no ceiling tiles; Kryo/Verdance reuse Mars tile shapes (recoloured).
- Glacier Maw, Bloom Tyrant, frost drone, black hole, Hauler and Spore Lance numbers are untuned.
- Minor: duplicated `_add_shape` in new enemies; `iron_per_ore` also used for ice/bio.
- Engines and weapons have no visual parts on the ship (only paint shows); see docs/ideas.md.
- Pickup ids come from map cell coordinates; must become stable names before the first public release (docs/decisions.md).
- Flight runtime dimming of the nebula and the light paint tint are ponytail shortcuts in flight.gd.
- Art style: B+ vs A+C taste test pending; the user decides with their partner. The A+C pack is in assets/style_ac (build: `tools/build_apk.sh ac`).

## Needs user
- Real-device test when a borrowed or test Android phone is available.
- Store release (see docs/release.md): Play developer account, release keystore, real AdMob ids, hosted privacy policy URL, 12-tester closed test.

## Feedback round 2 (2026-12-15)
Easier Rust Warden, bigger arena, Mars Outskirts map doubled, galaxy map on Launch.

## M4 plan (user asked for it before the playtest, 2026-12-15)
Galaxy: Mars ↔ Phobos Relay (safe + risky, exist) · Phobos → **Kryo** ice moon (debris + weavers) · Kryo → **Verdance** jungle world (black-hole pull). 4 flights.
Claiming: beating a planet's boss claims it and charts the next destination on the galaxy map.
| Planet | Material | Hazard | Ability found | Boss |
|---|---|---|---|---|
| Mars | iron | heat vents | Thermal Plating | Rust Warden |
| Kryo | ice | thin ice / freezing water | Ion Key (opens sealed doors, also one on Mars) | Glacier Maw: burrows, ice-spike rain |
| Verdance | spores→bio | spore clouds | Spore Filter | Bloom Tyrant: rooted, spore volleys, vine sweeps |
Hull 2 "Hauler" (more HP, slower). Parts reach ~10. Ending card after the third claim.
| # | Task | Owner |
|---|---|---|
| 1 | Planet scene from data (PlanetData: map, palette, boss, ability), Mars ported | Builder |
| 2 | Kryo + Verdance tiles, enemies, bosses, Hauler, SFX + manifest | Artist |
| 3 | Kryo map, enemies, Glacier Maw | Builder |
| 4 | Verdance map, enemies, Bloom Tyrant | Builder |
| 5 | Routes, docks, galaxy unlocks, claim state, save | Builder |
| 6 | Hauler + parts, dock shows claims, ending | Builder |
| 7 | Review, APK, emulator pass | Reviewer + Runner |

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
