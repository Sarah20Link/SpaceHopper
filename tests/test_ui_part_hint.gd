extends RefCounted
## PartHint text: pure function checks.

var runner: SceneTree


func test_engine_hint() -> void:
	var std: PartData = load("res://data/parts/engine_std.tres")
	var ion: PartData = load("res://data/parts/engine_ion.tres")
	runner.check(PartHint.hint(std, ion) == "+25% speed, −20% handling", "ion vs std: " + PartHint.hint(std, ion))
	runner.check(PartHint.hint(ion, std) == "−20% speed, +25% handling", "std vs ion: " + PartHint.hint(ion, std))
	runner.check(PartHint.hint(std, std) == "", "equipped part has no hint")


func test_weapon_shield_paint_hint() -> void:
	var pulse: PartData = load("res://data/parts/weapon_pulse.tres")
	var scatter: PartData = load("res://data/parts/weapon_scatter.tres")
	runner.check(PartHint.hint(pulse, scatter) == "−33% fire rate, −50% damage, spread shot", "weapon: " + PartHint.hint(pulse, scatter))
	var std: PartData = load("res://data/parts/shield_std.tres")
	var heavy: PartData = load("res://data/parts/shield_heavy.tres")
	runner.check(PartHint.hint(std, heavy) == "+75% shield, +50% repair cost", "shield: " + PartHint.hint(std, heavy))
	var rust: PartData = load("res://data/parts/paint_rust.tres")
	var teal: PartData = load("res://data/parts/paint_teal.tres")
	runner.check(PartHint.hint(rust, teal) == "Cosmetic only", "paint")
	runner.check(PartHint.stat_line(pulse) == "10 damage, 0.30s, single shot", "stat line: " + PartHint.stat_line(pulse))
