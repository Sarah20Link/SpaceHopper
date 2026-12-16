extends RefCounted

var runner


func _reset(day: String) -> void:
	GameState.ad_free = false
	GameState.ad_day = ""
	GameState.ad_counts = {}
	Monetization.date_override = day


func _spy() -> Array:
	var log: Array = []
	Monetization.reward_granted.connect(func(k: StringName) -> void: log.append("g" + k))
	Monetization.reward_skipped.connect(func(k: StringName) -> void: log.append("s" + k))
	return log


func test_caps_and_date_reset() -> void:
	_reset("2030-01-01")
	Monetization.date_override = "2030-01-01"
	GameState.ad_free = true  # instant path: no overlay
	var log := _spy()
	for i in 6:
		Monetization.show_rewarded(&"arrival")
	runner.check(log.size() == 5 and not Monetization.can_offer(&"arrival"), "arrival capped at 5/day")
	runner.check(Monetization.can_offer(&"repair"), "kinds capped separately")
	Monetization.date_override = "2030-01-02"
	runner.check(Monetization.can_offer(&"arrival") and GameState.ad_counts.is_empty(), "new date resets counts")
	runner.check(not Monetization.can_offer(&"bogus"), "unknown kind refused")
	_reset("")
	for c in Monetization.reward_granted.get_connections():
		Monetization.reward_granted.disconnect(c.callable)
	for c in Monetization.reward_skipped.get_connections():
		Monetization.reward_skipped.disconnect(c.callable)


func test_mock_ad_skip_and_complete() -> void:
	_reset("2030-01-01")
	var log := _spy()
	Monetization.show_rewarded(&"repair")
	runner.check(Monetization._ad != null and log.is_empty(), "overlay shown, no reward yet")
	runner.check(not Monetization.can_offer(&"repair"), "no second ad while one is open")
	Monetization._ad.done.emit(false)
	runner.check(log == ["srepair"] and GameState.ad_counts.is_empty(), "skip: no reward, no count")
	Monetization.show_rewarded(&"repair")
	Monetization._ad.done.emit(true)
	runner.check(log == ["srepair", "grepair"] and GameState.ad_counts["repair"] == 1, "finish: reward and count")
	_reset("")
	for c in Monetization.reward_granted.get_connections():
		Monetization.reward_granted.disconnect(c.callable)
	for c in Monetization.reward_skipped.get_connections():
		Monetization.reward_skipped.disconnect(c.callable)


func test_restore_shield() -> void:
	GameState.new_game()
	GameState.shield = 0.0
	GameState.restore_shield(GameState.balance.ad_repair_fraction)
	var mx: float = GameState.ship_stats().shield_max
	runner.check(is_equal_approx(GameState.shield, mx * 0.5), "restores 50% of max")
	GameState.restore_shield(1.0)
	runner.check(is_equal_approx(GameState.shield, mx), "capped at max")


func test_save_fields_validated() -> void:
	GameState.new_game()
	var d := GameState.to_dict()
	d.ad_free = true
	d.ad_day = "2030-01-01"
	d.ad_counts = {"arrival": 2.0, "repair": -4, "junk": 9}
	runner.check(GameState.from_dict(d) and GameState.ad_free and GameState.ad_day == "2030-01-01", "round trip")
	runner.check(GameState.ad_counts == {"arrival": 2, "repair": 0}, "counts clamped, unknown kinds dropped")
	d.ad_free = "yes"
	d.ad_day = 5
	d.ad_counts = [1]
	runner.check(GameState.from_dict(d) and not GameState.ad_free and GameState.ad_day == "" and GameState.ad_counts.is_empty(), "bad types fall back")
	d.erase("ad_free")
	runner.check(GameState.from_dict(d) and not GameState.ad_free, "old saves load")
	GameState.new_game()
	GameState.ad_free = false
	GameState.ad_day = ""
	GameState.ad_counts = {}
