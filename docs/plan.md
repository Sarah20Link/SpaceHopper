# SpaceHopper — Planning Proposal (M0)

Status: **awaiting approval**. Nothing outside `docs/`, `concepts/`, `.claude/agents/` has been created.

## 1. Environment findings (2026-12-14)

| Item | Result |
|---|---|
| OS | Ubuntu 26.04.1 LTS, x86_64 |
| Repo | git, `main`, clean, tracks `origin/main`; one file: `MOBILE_GAME_DEVELOPMENT_LESSONS.md` (kept, used as guidance) |
| Godot | **4.8.stable.official** (`~/.local/bin/godot`): stable 4.x ✅ |
| Godot MCP | registered globally, responds (`get_godot_version` → 4.8.stable) ✅ |
| Export templates | **missing** (`~/.local/share/godot/export_templates/` is empty), so Android/iOS export is blocked. Needs a download; I'm asking permission |
| Android | SDK at `~/Android/Sdk` (platforms 35/36/37, build-tools 36, NDK 28), adb, JDK 21 ✅. AVDs: `Medium_Phone_API_37.0` and 2 others. **No physical device attached** |
| iOS | Not possible on this machine. Needs a Mac with Xcode plus an Apple Developer account (99 USD/yr) |
| Python | 3.14.4, with Pillow + pycairo (used for the concept generator) ✅ |
| AniCraft | 0.3.0 alpha. Headless `anicraft-cli` works: SVG import → sprite sheet PNG + JSON frame map tested ✅. Its MCP is registered only for another project, not this one |
| Blender | 5.3.1 headless works ✅. No Blender MCP registered |
| TextureCraft / MaterialCraft | 0.7.3 / 0.5.0 present. **Not needed** (all three concepts are 2D) |
| Unity | installed; **not used** (as instructed) |
| Ponytail | plugin enabled ✅ (`ponytail:ponytail` skill) |
| Graphify | CLI installed, but **cannot parse GDScript**: `.gd` is not in its code extensions and it has no GDScript tree-sitter grammar (`classify_file(test.gd) → None`). It could only graph `docs/`. **Will not rely on it.** |
| `CLAUDE_CODE_EFFORT_LEVEL` | unset ✅ |
| Agent tooling | custom agents in `.claude/agents/` with `model` + `effort` frontmatter are supported ✅ |
| Note | `~/.claude/settings.json` sets `"model": "sonnet"` globally, so a new session would run overwatch on Sonnet. Pick Opus when starting overwatch sessions (or add a project-level setting, after approval) |

## 2. Architecture

Plain Godot, no framework. Scenes plus small scripts, data in `Resource` files, and four autoloads.

**Autoloads (singletons): the only global state**
- `GameState`: the run's data: resources, research points (RP), unlocks, ship loadout, shield value, story flags. Plain data plus signals (`resources_changed`, `unlocked`). No scene references.
- `SaveService`: versioned JSON in `user://save.json`. It writes to a temp file, then renames, so an interrupted save never corrupts the file. Loading a missing or broken file falls back to the backup, then to a new game. Migrations are applied by `version`.
- `Platform`: lifecycle (pause on focus loss/background, save on suspend), safe-area rect, haptics. Holds all OS-specific code.
- `Monetization`: interface `request_reward(kind) -> signal granted/unavailable`. Only `MockRewardProvider` for now. Caps live here, not in gameplay.

**Content as data (`.tres` resources, editable in the inspector)**
`PartData` (slot, stats, cost), `HullData`, `ShipData`, `EnemyData`, `PlanetData` (areas, gates), `FlightData` (route, hazards, rewards), `AbilityData`, `BossData` (phases: HP threshold → attack-pattern list).

**Reusable components (child nodes)**
`Health`, `Shield`, `Hitbox`/`Hurtbox` (collision shapes only, separate from sprites), `Weapon` (reads `PartData`), `Pickup`, `AbilityGate` (blocks until `GameState` has ability X).

**Input**: an `InputRouter` maps touch, keyboard and gamepad to the same Godot input actions (`move`, `aim`, `fire`, `ability_1`…). Gameplay reads only actions or a `Vector2` from the router, never touch events. This keeps desktop and console ports possible.

**Layers never reach sideways**: gameplay emits signals → `GameState` updates → UI listens. The economy (costs, rewards) is in `data/balance.tres`, one file, so balancing never touches code.

**Testing**: a small headless test runner (`godot --headless -s tests/run_tests.gd`) with plain assert scripts for save/load, economy and repair maths. No dependency. GUT is an option later if we outgrow it (it needs installation, so I'd ask first).

## 3. Folder structure

```
project.godot
CLAUDE.md
autoload/          game_state.gd save_service.gd platform.gd monetization/
core/              components (health, shield, hitbox, weapon, pickup, ability_gate)
input/             input_router.gd, touch_controls.tscn
flight/            flight_level.tscn, scrolling, hazards/, enemies/
planet/            planet_area.tscn, mars/, <planet2>/, <planet3>/
ship/              ship.tscn, builder UI logic
ui/                hud, menus, route_select, repair, builder screens, theme.tres
data/              parts/ hulls/ enemies/ planets/ flights/ balance.tres
assets/generated/  script output only (regenerable)
assets/custom/     hand-made/edited, never overwritten by scripts
assets/manifest.json   id, file, size, frames, fps, pivot, source, license
tools/art/         generation scripts (Python/AniCraft scripts) → assets/generated
tests/             run_tests.gd + test_*.gd
docs/              design, status, decisions, plan
concepts/          art direction samples (this phase)
export_presets.cfg
```

The asset loader checks `assets/custom/<id>` before `assets/generated/<id>`, so custom always wins.

## 4. Milestones

| # | Milestone | Done when |
|---|---|---|
| M0 | Plan + art direction (this) | You approve the plan and pick a concept |
| M1 | Touch prototype (greybox) | Flight movement/shooting plus planet movement/combat in greybox. **2 control schemes each**, switchable in a debug menu. Runs on an Android device or emulator. You pick the schemes |
| M2 | Vertical slice | 1 flight (short scrolling shooter: route select, free movement, shooting, dodging, destination) → 1 side-view Mars area, 1 enemy, 1 hazard, 1 ability-gated area, **1 mini-boss** (built on the reusable boss setup), resources + progression, shield damage + repair, basic builder, save/load. Approved art style. Android APK. Tests pass. Planet content is only expanded after side-view controls feel good on a phone |
| M3 | Playtest | APK to 10–15 testers, short feedback form, findings in `docs/playtest-1.md`. **Stop for direction** |
| M4 | Content to initial scope | 3 planets (each ending in a boss that claims it), 4 flights, 2 hulls, ~10 parts, intro story, full loop |
| M5 | Mobile hardening | Aspect ratios, safe areas, lifecycle, perf on a low-end device, accessibility basics |
| M6 | Monetization | Mock → real SDK **only with your approval**; privacy/consent/age-rating review |
| M7 | Store prep | Store assets, iOS build on Mac hardware, closed testing tracks |

Rough effort: M1 is a few sessions. M2 is the largest step. M4 depends on M3's findings.

## 5. Design questions for you

The ones that change the architecture come first.

1. ~~Planet view~~ **Decided: side-view Metroidvania** with one boss per planet (see `docs/decisions.md`).
2. **Death.** Proposal:
   - *Flight death:* the ship is towed back to the launch point. You keep the RP you picked up, but not the arrival bonus. Shields stay as they were, and you retry at once. No material loss.
   - *Planet death:* you respawn at the last beacon (checkpoint) with everything you carried. No corpse-runs.
3. **Upward flights (landscape).** Proposal: vertical stretches are short (≤30 s, like launches and descents) and use a zoomed-out camera so the player sees enough ahead. Controls stay identical in every direction (relative to the ship).
4. **Resources.** Proposal:
   - **RP** (from flights, discoveries) for hulls, weapons, new free ships, and the expensive repair option.
   - **3 materials, one main material per planet** (e.g. Mars iron, ice, a third), for shields, engines, repairs and parts.
   - **Abilities are found on planets, not bought**, so exploration is the progression driver.
5. **Flight controls.** I'll prototype A) relative drag (the ship follows your finger offset) plus auto-fire, and B) floating left stick plus auto-fire plus a right-thumb special button. My guess is that A feels best.
6. **Planet controls (side-view).** I'll prototype A) a left floating stick or d-pad zone for movement, with right buttons for jump, attack (soft auto-aim) and ability. B) Left/right thumb zones for movement, right-side swipe-up to jump and tap to attack. Both get coyote time, a jump buffer, variable jump height and no pixel-perfect jumps.
7. **Orientation.** Landscape for both modes (agreed default). Portrait would only suit vertical flights.
8. **Name.** Is "SpaceHopper" the working title or the final title?
9. **Audio.** Who makes sound effects and music? The Artist agent can generate simple SFX procedurally (e.g. a jsfxr-style script). Music needs a licensed source or a composer.
10. **Android test device.** Which phone? It needs USB debugging on.

## 6. Art direction concepts

Look at `concepts/board.png`. The generator is `concepts/make_concepts.py` and is reproducible.

- **A: Mission Patch.** Flat vector with one 3 px ink line and 7 colours (rust/sand/teal). Reads like a space-agency patch and stays crisp at any resolution. The art pipeline is the easiest of the three (SVG → AniCraft → sprite sheets). Risk: the outlined look is common, so it needs character in its shapes.
- **B: Pixel Survey.** 16–32 px pixel art, 8-colour master palette and integer scaling. Most "handcrafted" feel and cheap to animate by frames. Risk: small sprites on big tablets, plus touch hitboxes and UI text need care. Pixel art is crowded in indie space.
- **C: Cut Paper.** Layered flat shapes with no lines and hard paper shadows, a muted dusk palette. The most distinctive, and it fits a "galaxy as handmade map" theme. Risk: it depends on composition and is harder to keep consistent across many assets. Readability in fast flight needs testing.

**Chosen: B+** (see `docs/decisions.md`): B's pixel art with larger key sprites, layered backgrounds, smoother animation, a crisp UI font, selective lighting and a vivid palette. Concept sheet: `concepts/bplus/`.

## 7. Agent and tooling setup

| Role | Model / effort | Used for | Not used for |
|---|---|---|---|
| Overwatch (me) | Opus 5.5 / high | planning, small edits, integration, decisions | bulk implementation |
| Builder | Sonnet 5.5 / medium | one scoped feature per task, with tests | design decisions, art |
| Reviewer | Sonnet 5.5 / high | read-only review at milestones (M1, M2, M4…) | per-commit review |
| Runner | Haiku 5.5 / low | headless tests, exports, adb install, log summary | editing code |
| Artist | Opus 5.5 / high | all art, UI, SFX scripts → `assets/generated` + manifest | gameplay code |

Defined in `.claude/agents/`. Rules:
- one writer per file set at a time
- reports ≤10 lines
- every task brief states goal, files, done-when and do-not-touch
- Ponytail is used by Builder for minimal changes

**Free external agents (Codex free tier, Google Antigravity), run manually by you.** They save Claude tokens on simple, self-contained jobs. I'll write paste-ready prompts in `docs/external-tasks.md` (goal, exact file contents to start from, expected output, constraints). Good fits:
- boilerplate data files (`.tres` stat entries, balance tables)
- one-off Python helpers
- research lookups (Godot API questions, Play Store policy summaries)
- first drafts of story text
- test-case lists

Not for: anything touching shared core scripts, or art (style consistency).

Rules for their output: paste it back or commit it on a separate branch. I or the Reviewer check it before merging. They don't edit the repo while a Claude agent is working on the same files. Their output must be original, like all other assets.

**MCP/tool registration (after approval):**
- Godot MCP: already global, keep it.
- AniCraft: use the `anicraft-cli` headless CLI instead of the MCP. It's cheaper in tokens and already tested. Add the MCP only if live editing is needed.
- Blender, TextureCraft, MaterialCraft: not needed for any of the 2D concepts, so not registered.
- Graphify: not used (no GDScript).

## 8. Risks and unknowns

1. **Touch controls feel** (top risk; higher with side-view jumping). Mitigation: M1 prototypes 2 schemes per mode on a real device before any content. Forgiving jumps, and the challenge comes from combat and exploration.
1b. **Boss cost.** 3 bosses share one small boss setup (phases and attack patterns as data, a health bar, an arena lock). Each boss's attacks, mechanics and art stay unique.
2. **No export templates / no device yet.** Blocks real-device testing. Needs a download (your OK) and a phone.
3. **iOS needs Apple hardware and an account.** See `docs/ios-export-plan.md` in M2. Everything up to signing can be prepared on Linux, nothing more.
4. **AniCraft is alpha.** Fallback: sprite sheets generated directly by Python (cairo/Pillow), which is the same approach as the concept script.
5. **Godot 4.8 is new.** Some plugins/addons may lag; the plan uses none.
6. **Scope creep across 3 planets.** Each planet is planned at ~3–4 areas. Content beyond that goes to `docs/ideas.md`.
7. **Economy balance without ads.** Balance in one data file, with a small sim script in tests to check the RP/material curve over the planned path.
8. **Privacy/age ratings for ad SDKs** later. Families-policy implications if the game is rated for kids. Decided at M6.
9. **Godot MCP scope.** It can create scenes, add nodes, run the project and read debug output. That's useful for run/debug, but most editing will be file-based.

## 9. Approvals I need

1. Plan and milestones OK?
2. ~~Art concept~~ B+ chosen; final OK on the `concepts/bplus/` sheet.
3. Answers (or "use your defaults") for questions 1–6 in §5.
4. Permission to download the **Godot 4.8 export templates** (official, ~1 GB) when M1 starts.
5. Permission to create `CLAUDE.md` (draft: `docs/CLAUDE.draft.md`) and the Godot project in the repo root.
6. Is an Android phone available for testing?
