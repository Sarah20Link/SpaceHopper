# Decisions

Format: date — decision — why. (P) = proposed, awaiting approval.

- 2026-12-14 — Engine: Godot 4.8 stable + GDScript — installed stable release, mandated by brief.
- 2026-12-14 — Graphify not used — it has no GDScript parser (`.gd` unclassified).
- 2026-12-14 — No Blender/TextureCraft/MaterialCraft for now — all candidate styles are 2D.
- 2026-12-14 — AniCraft via headless CLI, not MCP — tested working, fewer tokens; Python fallback kept.
- 2026-12-14 (P) — No test-framework dependency; own headless test runner — avoids an install, enough for logic tests.
- 2026-12-14 (P) — Four autoloads only (GameState, SaveService, Platform, Monetization) — keeps global state small and clear.
- 2026-12-14 (P) — Save: versioned JSON, temp-file + rename, backup fallback — survives interrupted saves.
- 2026-12-14 (P) — Free external agents (Codex, Antigravity) for simple self-contained tasks via prompts in `docs/external-tasks.md`; output reviewed before merge.
- 2026-12-14 — Art direction: **B+** (pixel art, refined). Pixel sprites + limited master palette; important characters larger
  (ship ~48x32, enemies ~32x32), not locked to 16x16; layered parallax planet backgrounds; smoother animation;
  crisp non-pixel UI font (Lato, OFL); selective subtle lighting only. Colours: vivid, saturated, hue-shifted ramps
  (galaxy/planet-photo liveliness), not pastel; purple only as shadow hue / nebula accent. Native 480x270, integer 4x.
  — user choice; pending final OK on the B+ concept sheet (concepts/bplus/).
- 2026-12-14 — Planets are **side-view Metroidvania** (interconnected map, ability gates, environmental puzzles) — user choice: fits exploration and gating plus B+ pixel art. Accepted risk: touch jumping; mitigated by forgiving jump design and phone-tested control prototypes in M1.
- 2026-12-14 — **One boss per planet**; beating it claims the planet. Scope addition approved by user (3 bosses). One shared boss setup (data-driven phases), unique attacks and art per boss.
- 2026-12-14 — Flights are **short scrolling shooters** with route select and a destination, not endless runners.
- 2026-12-14 — Vertical slice adds **one mini-boss / representative boss encounter**.
- 2026-12-14 — UI text is exempt from the 'every pixel in palette' rule (Godot anti-aliases fonts); all sprites and tiles stay palette-only. Planets need 2–3 fill-tile variants to avoid visible repetition.
- 2026-12-14 — B+ concept approved by user. Palette toned down ~5–10% (less bright/neon, same hues and liveliness).
- 2026-12-14 — On planets the player is a **pilot on foot** (runs, jumps, fights); the ship stays at the landing site.
- 2026-12-14 — Flight controls: **relative drag** (ship follows finger movement) + **double-tap to dash** (≤0.3 s, ≤24 px apart; dashes in last drag direction). Stick scheme removed. Provisional until tested on a real phone.
- 2026-12-14 — Planet controls: **both schemes kept as a player setting** (A: stick + buttons, default; B: zones + swipe). Choice saved with settings (M2). Provisional until real-phone test.
- 2026-12-14 — User has no Android phone. Real-device testing via a borrowed phone (sideloaded APK) or a cheap test phone later (spend needs approval); emulator meanwhile. Multi-touch unverified until then.
- 2026-12-14 — Tuning rule refined: economy values in `data/balance.tres`; per-entity combat tuning as `@export` on its script (inspector-editable, no refactor).
- 2026-12-14 — **Before first public release:** pickup ids must become stable names in the map (not cell coordinates), or the map frozen, so saves don't re-collect after map edits.
- 2026-12-14 — Style taste test: A+C pack in assets/style_ac (same ids/paths as generated, so no manifest entries), only used by the 'Android AC' build. Delete the pack if B+ stays.

## 2026-12-15 — Pickup and gate flags are per planet
Flags are `pickup_<planet>_<marker>_<x>_<y>` and `gate_<planet>_<glyph>_<x>_<y>` (Kryo and Verdance shared cells). Old pre-M4 saves re-spawn pickups once and the heat curtain re-opens on touch: accepted before release. Stable pickup names are still needed before the first public release.

## 2026-12-16 — Monetization: ads for revenue (user decision)
- Fullscreen (interstitial) video ads after mission completion only (flight arrival, boss claim), never during play, frequency-capped. Banners on menu screens (dock, galaxy map), never in flight or on planets.
- Optional rewarded ads stay. "Remove ads" one-time purchase, $2.99 (common price for this tier); it removes interstitials and banners.
- Age rating target 12+ (keeps out of Families-policy ad rules).
- Purchases later via RevenueCat + Supabase backend (not now). Real ad SDK needs user approval + their ad account before install.
- Replaces "optional rewarded ads only" from the original brief.

## 2026-12-16 — AdMob plugin installed (user approved)
Poing Studios godot-admob-plugin v5.1.0 (MIT, addons/admob/LICENSE), Android libs from its android-template-v4.8.0 (Google Mobile Ads Next-Gen SDK via Gradle). C# and mediation parts left out. iOS binaries not installed (placeholder addons/admob/ios/bin/package.gd stops headless auto-download). Android export now uses the Gradle build template (android/, gitignored, installed by tools/build_apk.sh). Test App ID + test ad unit ids until the user's AdMob account exists.
