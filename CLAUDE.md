# SpaceHopper — agent instructions

Free-to-play 2D space game: scrolling-shooter flights + side-view Metroidvania planets (boss claims each), Godot 4.8 + GDScript, Android/iOS landscape.
Read `docs/status.md` first; design in `docs/design.md`; decisions in `docs/decisions.md`.

## Rules
- Scope is fixed (3 planets + 3 bosses, 4 flights, 2 hulls, ~10 parts). New ideas go to `docs/ideas.md`, not the code.
- Fair F2P: no loot boxes, energy, timers, pay-to-win. Ads never during play: interstitials only after mission completion (capped), banners only on menu screens (docs/decisions.md 2026-12-16).
- No real SDKs, analytics, tracking or external services without explicit user approval.
- Do not install software or addons without approval.
- Never overwrite or delete `assets/custom/`. Generated art goes to `assets/generated/` via scripts in `tools/art/`.
- Every asset is listed in `assets/manifest.json` (id, file, size, frames, fps, pivot, source, license).
- Collision shapes are separate nodes from sprites.

## Code
- Gameplay reads input actions via `input/input_router.gd`, never raw touch events.
- Global state only in autoloads: GameState, SaveService, Platform, Monetization.
- Economy numbers (rewards, costs, repair, HP pools) live in `data/balance.tres`. Per-entity combat tuning may be `@export` vars at the top of that entity's script.
- Signals up, calls down. No sideways node-path reaching.
- Static typing in GDScript. Small scripts, no frameworks.
- Smallest complete change (Ponytail).

## Check before "done"
- `godot --headless -s tests/run_tests.gd` passes.
- `godot --headless --quit` shows no errors/warnings for touched scripts.
- Mobile-relevant changes: tested on Android device/emulator.
- If a fix fails twice, stop and rethink; report to overwatch.

## Agents
Builder/Reviewer/Runner/Artist in `.claude/agents/`. One writer per file set. Reports ≤10 lines.
