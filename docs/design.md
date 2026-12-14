# Game Design — SpaceHopper (draft, pending approval)

Items marked *(proposed)* wait for the decisions in `docs/plan.md` §5.

## Pillars
1. Planets are the heart (~70% of play): explore, fight, gather, unlock.
2. Flights are short (2–3 min) arcade runs that connect planets.
3. Fair free-to-play: everything is completable without ads or purchases.
4. Handcrafted look: limited palette, readable silhouettes.

## Core loop
Choose route → fly (earn RP, risk shields) → land (hull restored) → explore planet
(materials, abilities, secrets) → build/repair ship → choose next route.
Abilities found later reopen sealed areas on earlier planets.

## Flights: short scrolling shooters (not endless runners)
- Pick a route, then fly a fixed run to a defined destination. Free movement, shooting, dodging.
- Controls: relative drag (ship follows finger movement), auto-fire, double-tap to dash (brief invulnerability, cooldown).
- Horizontal, vertical and mixed scrolling. Vertical stretches are short, with a zoomed-out camera *(proposed)*.
- Hazards: asteroids, debris fields, dark-matter clouds (slow + drain shield), black holes (pull).
- Enemies with distinct patterns (rusher, turret, weaver, swarm).
- Route select shows the hazard icons and reward range before launch.
- RP from kills, asteroids and the arrival bonus.
- Death: towed back to the start; keep the RP collected, lose the arrival bonus *(proposed)*.

## Planets: side-view Metroidvania
- The player explores as a **pilot on foot**; the ship stays parked at the landing site (save/repair/builder point).
- Side-view 2D map that connects in all directions: rooms, shafts, loops back, shortcuts.
- Path: landing site → exploration, combat, environmental puzzles → ability gates → **boss**. Defeating the boss claims the planet (colony established).
- Each planet: its own palette, 1 main material, 2–3 enemy types, 1 hazard, 3–4 connected areas, 1–2 secrets, 1 boss with distinct attacks and mechanics.
- Controls: player picks a scheme in settings: A) stick + jump/attack/ability buttons (default), B) hold zones to walk, tap to attack, swipe up to jump, swipe down to drop.
- Controls forgive mistakes: coyote time, jump buffer, soft auto-aim, few precision jumps. The challenge is combat, puzzles and exploration.
- Ability gates, e.g. Thermal plating (heat vents), Grapple (chasms), Ion key (sealed doors).
- Death: respawn at the last beacon, keep everything *(proposed)*.

## Ship
- Hull HP: fully restored on successful arrival. Shields: persist between flights.
- Repair: materials (normal) or RP (expensive alternative). No timers.
- Builder slots: Hull (HP, size, weapon slots), Engine (speed/handling), Weapon (pattern/damage),
  Shield (strength/repair cost), Paint/decals (cosmetic).
- Hulls + weapons cost RP + materials. Other parts cost mainly materials. Swapping parts you own is free.
- Parts are trade-offs (e.g. heavy shield = slower turn), never strict upgrades.
- Free ships unlock one at a time with RP. The player can pick which ship to fly.

## Economy *(proposed)*
- Currencies: RP + 3 materials (one per planet). No premium currency.
- Balanced as if no ads or purchases exist. Values live in `data/balance.tres`.

## Monetization (mock only until approved)
- Optional rewarded ads: +RP after a flight, partial shield repair, reward multiplier. Daily caps.
- One-time ad-free purchase: same rewards, same caps, no video.
- Cosmetics; side-grade equipment packs.
- Banned: loot boxes, pay-to-win, energy, timers, pressure prompts, interstitials.

## Initial scope
3 planets (3 bosses) · 4 flights · 2 hulls · ~10 parts · short intro story (leaving Mars).

## Vertical slice (M2) flow
New game → 3 intro cards → **Mars Colony dock** (ship screen: repair, builder, explore, launch).
- Explore → **Mars Outskirts** (side-view area): crawler enemies, heat-vent hazard, iron ore + data cores,
  side room with **Thermal Plating** (ability: heat vents no longer hurt) → heat curtain gate opens the way to
  the **Rust Warden** mini-boss arena. Back to the dock via the landing pad.
- Launch → route select (2 routes: Safe / Risky) → flight → **Phobos Relay** dock (ship screen only; no exploration in
  the slice) → can fly back to Mars.
- Pilot base moves: run, jump (+ one air jump / double jump), blaster, dash. Ability found: Thermal Plating.
