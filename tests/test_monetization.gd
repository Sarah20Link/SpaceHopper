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
	runner.check(Monetization._p._ad != null and log.is_empty(), "overlay shown, no reward yet")
	runner.check(not Monetization.can_offer(&"repair"), "no second ad while one is open")
	Monetization._p._ad.done.emit(false)
	runner.check(log == ["srepair"] and GameState.ad_counts.is_empty(), "skip: no reward, no count")
	Monetization.show_rewarded(&"repair")
	Monetization._p._ad.done.emit(true)
	runner.check(log == ["srepair", "grepair"] and GameState.ad_counts["repair"] == 1, "finish: reward and count")
	_reset("")
	for c in Monetization.reward_granted.get_connections():
		Monetization.reward_granted.disconnect(c.callable)
	for c in Monetization.reward_skipped.get_connections():
		Monetization.reward_skipped.disconnect(c.callable)


func _quiet() -> void:
	_reset("")
	GameState.flags.erase(&"ad_missions")
	Monetization.last_interstitial_ms = -1
	Monetization._rewarded_arrival = false
	if Monetization._p._ad != null:
		Monetization._p._ad.free()
		Monetization._p._ad = null


func test_interstitial_rules() -> void:
	_reset("2030-01-01")
	_quiet()
	Monetization.date_override = "2030-01-01"
	Monetization.mission_done()
	runner.check(not Monetization._p.is_busy(), "never on the first mission")
	Monetization.mission_done()
	runner.check(Monetization._p.is_busy() and Monetization._p._ad.interstitial, "second mission shows one")
	runner.check(GameState.ad_counts["interstitial"] == 1, "counted")
	runner.check(not Monetization.can_offer(&"arrival"), "no rewarded on top of it")
	Monetization._p._ad.done.emit(true)
	Monetization.mission_done()
	runner.check(not Monetization._p.is_busy(), "min interval blocks the next")
	Monetization.last_interstitial_ms = Time.get_ticks_msec() - int(GameState.balance.ad_interstitial_interval * 1000.0) - 1
	Monetization.mission_done()
	runner.check(Monetization._p.is_busy(), "interval passed: shows again")
	Monetization._p._ad.done.emit(true)
	GameState.ad_counts["interstitial"] = GameState.balance.ad_cap_interstitial
	Monetization.last_interstitial_ms = -1
	Monetization.mission_done()
	runner.check(not Monetization._p.is_busy(), "daily cap blocks")
	_quiet()


func test_interstitial_skips() -> void:
	_reset("2030-01-01")
	_quiet()
	Monetization.date_override = "2030-01-01"
	GameState.set_flag(&"ad_missions", 5)
	Monetization._rewarded_arrival = true  # rewarded arrival ad just watched
	Monetization.mission_done()
	runner.check(not Monetization._p.is_busy() and not Monetization._rewarded_arrival, "rewarded just watched: skip once")
	GameState.ad_free = true
	Monetization.mission_done()
	runner.check(not Monetization._p.is_busy(), "ad_free: no interstitial")
	var box := MarginContainer.new()
	Monetization.banner_for(box)
	runner.check(box.get_theme_constant("margin_bottom") == 0 and not Monetization._p._banner, "ad_free: no banner, no reserved space")
	GameState.ad_free = false
	Monetization.banner_for(box)
	runner.check(Monetization._p._banner.visible and box.get_theme_constant("margin_bottom") > 0, "banner shown + space reserved")
	Monetization.set_ad_free(true)
	runner.check(not Monetization._p._banner.visible, "ad_free hides banner")
	box.free()
	_quiet()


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


func test_provider_is_mock_off_android() -> void:
	runner.check(Monetization.provider_name() == "mock", "mock provider off-Android")
	runner.check(not Monetization.privacy_options_required(), "no privacy button on mock")
