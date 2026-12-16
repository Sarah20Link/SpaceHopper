# Core API (autoloads: InputRouter, GameState, SaveService, Platform)
Ids are StringName. Never edit state directly from scenes except via the functions below.

## GameState (autoload)
Signal: `changed()` - emitted on any change.
Fields (read-only for callers): rp:int, materials:Dictionary{&"iron":int}, shield:float (persists; hull is NOT stored,
full each flight), owned_parts:Array[StringName], loadout:Dictionary (keys "hull","engine","weapon","shield","paint"),
abilities:Array[StringName], flags:Dictionary, location:StringName (&"mars_dock"|&"phobos_dock"|&"ice_dock"|&"verdant_dock"),
settings:Dictionary (planet_scheme:int = InputRouter.PlanetScheme, sfx_volume:float, left_handed:bool = mirror planet touch layout, show_fps:bool = Platform FPS overlay; bools default false, non-bool loads as false), balance:Balance, in_progress:bool.
Functions:
- new_game() -> void            (starters owned+equipped, iron 0, shield full, in_progress=true)
- add_rp(n:int) / add_material(id:StringName, n:int) -> void
- can_afford(cost:Dictionary) -> bool      cost like {"rp":20,"iron":5}
- spend(cost:Dictionary) -> bool           false and no change if short
- has_ability(id) -> bool / grant_ability(id) -> void   (e.g. &"thermal_plating")
- claim_planet(id) / is_claimed(id) / is_charted(dest_dock) -> bool   claimed:Array[StringName] (&"mars"|&"kryo"|&"verdance", saved, validated in from_dict). Charted: mars_dock+phobos_dock always, ice_dock after mars claimed, verdant_dock after kryo claimed
- set_flag(id, value=true) -> void / get_flag(id) -> Variant   (unset = false; e.g. &"boss_rust_warden_defeated")
- buy_part(id) -> bool       false if unknown, already owned or unaffordable
- equip(id) -> bool          free swap; false if not owned. Clamps shield to new shield_max
- part(slot:PartData.Slot) -> PartData      equipped part
- get_part(id) -> PartData / all_parts() -> Array   (every PartData in data/parts/, for the builder UI)
- ship_stats() -> Dictionary: hull_max, shield_max, speed_mult, handling_mult, fire_interval, damage,
  pattern, weapon_slots, repair_cost_mult, paint_color
- ship_art(parked:bool) -> StringName   art id for the equipped hull (ship_player|ship_parked|ship_hauler|ship_hauler_parked)
- all_claimed() -> bool   flag `ending_seen` (set by the dock when it plays ui/ending.gd)
- shield_repair_cost(points:float, use_rp:bool) -> Dictionary   {"iron":n} or {"rp":n}
- repair_shield(points:float, use_rp:bool) -> bool   points clamped to missing shield; pays cost; false if short/full
- to_dict() -> Dictionary / from_dict(d) -> bool   (false + state untouched on wrong field types; bad location/loadout fall back, numbers clamp >= 0)
Flight routes: `RouteData.LEGS` legs Mars-Phobos, Phobos-Kryo, Phobos-Verdance (Phobos hub); `RouteData.DECOR` = unreachable uncharted map dots; `RouteData.routes_for(a, b)` -> route ids for a leg (either direction), `neighbors(dock)`, `dest_for(from, to)` (falls back to first neighbour). Route .tres flags: weaver_interval, dark_matter, black_hole (+black_interval). Black hole: `Flight.hole_pull()`, tuned by hole_* exports in flight.gd. Dock names in `RouteData.DOCK_NAMES`; dock sky in `Dock.SKIES`.
Flight code: set `GameState.shield` directly when it takes damage, then call SaveService.save_game() on arrival.

## Monetization (autoload, MOCK, see docs/monetization.md)
`can_offer(kind) -> bool` (kind &"arrival"|&"repair": known, today's count < cap, no ad open), `show_rewarded(kind)` (mock overlay, or instant when ad_free; nothing if capped), signals `reward_granted(kind)` / `reward_skipped(kind)` (callers apply the reward, then save), `set_ad_free(on)`, `used(kind)`, `cap(kind)`, `date_override` (tests). Saved in GameState: `ad_free:bool`, `ad_day:String`, `ad_counts:Dictionary`; kept across new_game(), sanitised in from_dict. `GameState.restore_shield(fraction)`. Balance: ad_cap_arrival, ad_cap_repair, ad_arrival_mult, ad_repair_fraction, ad_mock_seconds, ad_cap_interstitial, ad_interstitial_interval, ad_interstitial_seconds.
`await mission_done()` (flight arrival, boss claim): counts the mission (flag `ad_missions`) and may show a fullscreen interstitial (never mission 1, never ad_free, not after a rewarded arrival ad, min interval, daily cap kind &"interstitial"). `banner_for(box: MarginContainer)`: menu screens only; reserves bottom space + shows the banner until box exits the tree; no-op when ad_free. `AD_FREE_PRICE` const. All showing goes through `autoload/ad_provider_mock.gd` (is_busy, show_rewarded, show_interstitial, show_banner, hide_banner, signal finished(completed)): the seam. On Android Monetization uses `autoload/ad_provider_admob.gd` instead (adds can_show(kind), BANNER, privacy_options_required, show_privacy_options); also `Monetization.privacy_options_required()`, `show_privacy_options()`, `provider_name()` ("mock"|"admob").

## SaveService (autoload)
save_game() -> bool; load_game() -> bool (main, then .bak; false = caller calls GameState.new_game());
has_save() -> bool; delete_save() -> void; migrate(d) -> Dictionary ({} if saved by a newer build: load_game then returns false, files kept). Failed writes delete the .tmp, keep old files, return false. File: user://save.json (+.bak).

## Platform (autoload)
safe_area() -> Rect2 in 480x270-based viewport coords. Auto-saves on pause/focus-out/close while GameState.in_progress.
Signal `suspended()` - app paused or lost focus (after save; all input actions, touch_move and drag delta already released). Gameplay scenes connect it to open their pause menu.

## PartData (Resource, data/part_data.gd)
id, display_name, slot (PartData.Slot: HULL, ENGINE, WEAPON, SHIELD, PAINT), cost:Dictionary, hull_max, weapon_slots,
speed_mult, handling_mult, fire_interval, damage, pattern (&"single"|&"spread"|&"pierce"), shield_max, repair_cost_mult, paint_color.

## Part ids (data/parts/*.tres; starters marked *)
hull_scout*, hull_hauler (100 HP, x0.85 speed+handling; rp+iron+ice), engine_std*, engine_ion, weapon_pulse*, weapon_scatter, weapon_beam (piercing, bio), shield_std*, shield_heavy, paint_rust*, paint_teal

## Balance (data/balance.tres, via GameState.balance)
rp_asteroid, rp_enemy, rp_arrival_bonus, iron_per_ore, rp_per_data_core, rp_boss,
shield_repair_iron_per_point, shield_repair_rp_per_point, pilot_max_hp

## Art (core/art.gd, static)
play(node:Node, id:StringName) -> void   one-shot SFX: AudioStreamPlayer added to node, frees itself on finish. No per-player volume: SFX volume is the Master bus (UiUtil.apply_settings).

## PlanetData (Resource, planet/planet_data.gd; instances in planet/planets/*.tres)
id, display_name, dock_id, map_path, tileset_id, backdrop (sky, far, near... Art ids), tint, clear_color, material (&"iron"|&"ice"|&"bio"),
ability_id + module_art + ability_text (marker `M`), gates (glyph -> ability id; `G` heat curtain, `I` Ion door needs &"ion_key"),
boss:BossData, boss_script, boss_name, enemies / hazards (glyph -> Script or PackedScene).
`PlanetData.for_dock(dock)` -> PlanetData or null (Explore button hidden on null). planet/planet.tscn builds GameState.location's planet; beating its boss sets flag boss_<id>_defeated and claims it.
