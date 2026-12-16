extends Node
## MOCK optional rewarded ads. No SDK, no network, nothing leaves the device.
## Callers apply the reward on reward_granted; counts/ad_free live in GameState (saved there).

signal reward_granted(kind: StringName)
signal reward_skipped(kind: StringName)

const Provider := preload("res://autoload/ad_provider_mock.gd")
## One place for the price; real price comes from the store later (RevenueCat).
const AD_FREE_PRICE := "$2.99"

## Tests set a fixed "YYYY-MM-DD"; empty = system date.
var date_override := ""
## msec (Time.get_ticks_msec) of the last interstitial; -1 = none yet this session.
var last_interstitial_ms := -1
var _p: Node
var _kind: StringName
var _rewarded_arrival := false  # an arrival ad was just watched: skip this arrival's interstitial


func _ready() -> void:
	if OS.get_name() == "Android" and Engine.has_singleton("PoingGodotAdMob"):
		_p = load("res://autoload/ad_provider_admob.gd").new()
	else:
		_p = Provider.new()  # desktop, editor, tests
	add_child(_p)
	_p.finished.connect(_on_done)


func today() -> String:
	return date_override if date_override != "" else Time.get_date_string_from_system()


func cap(kind: StringName) -> int:
	var v: Variant = GameState.balance.get("ad_cap_" + kind)
	return int(v) if v != null else 0


## Rewards granted today for `kind`. A new date starts at zero.
## ponytail: trusts the device clock; a clock change resets caps (local mock, nothing at stake).
func used(kind: StringName) -> int:
	if GameState.ad_day != today():
		GameState.ad_day = today()
		GameState.ad_counts = {}
	return int(GameState.ad_counts.get(String(kind), 0))


func can_offer(kind: StringName) -> bool:
	return String(kind) in GameState.AD_KINDS and not _p.is_busy() and (not _p.has_method("can_show") or _p.can_show(kind)) and used(kind) < cap(kind)


func set_ad_free(on: bool) -> void:
	GameState.ad_free = on
	if on:
		_p.hide_banner()
	GameState.changed.emit()


## Mock ad (or instant grant when ad_free). Emits reward_granted or reward_skipped; nothing if capped.
func show_rewarded(kind: StringName) -> void:
	if kind == &"interstitial" or not can_offer(kind):
		return
	if GameState.ad_free:
		_grant(kind)
		return
	_kind = kind
	_p.show_rewarded()


func _on_done(completed: bool) -> void:
	if _kind == &"interstitial":
		return  # counted when shown, nothing to grant
	if completed:
		_grant(_kind)
	else:
		reward_skipped.emit(_kind)


## Call when a mission ends (flight arrival, boss claim), before leaving for the dock.
## Awaitable: returns when no interstitial is showing. Rules: never the first mission, never ad_free,
## not right after a rewarded arrival ad, min interval + daily cap from balance.
func mission_done() -> void:
	var n: int = int(GameState.get_flag(&"ad_missions")) + 1
	GameState.set_flag(&"ad_missions", n)
	var skip := _rewarded_arrival
	_rewarded_arrival = false
	var gap: float = GameState.balance.ad_interstitial_interval * 1000.0
	if skip or n <= 1 or GameState.ad_free or not can_offer(&"interstitial"):
		return
	if last_interstitial_ms >= 0 and Time.get_ticks_msec() - last_interstitial_ms < gap:
		return
	last_interstitial_ms = Time.get_ticks_msec()
	GameState.ad_counts["interstitial"] = used(&"interstitial") + 1
	_kind = &"interstitial"
	_p.show_interstitial()
	await _p.finished


## Menu screens: reserves bottom space in `box` and shows the banner until `box` leaves the tree.
## No banner (and no space) when ad_free.
func banner_for(box: MarginContainer) -> void:
	if GameState.ad_free:
		return
	box.add_theme_constant_override("margin_bottom", box.get_theme_constant("margin_bottom") + int(ceilf(_p.BANNER.y)) + 2)
	_p.show_banner()
	box.tree_exiting.connect(_p.hide_banner)


## True only on the real provider when UMP says a privacy-options entry is required.
func privacy_options_required() -> bool:
	return _p.has_method("privacy_options_required") and _p.privacy_options_required()


func show_privacy_options() -> void:
	if privacy_options_required():
		_p.show_privacy_options()


## "mock" off-Android (desktop, tests), "admob" on device.
func provider_name() -> String:
	return "admob" if _p.has_method("show_privacy_options") else "mock"


func _grant(kind: StringName) -> void:
	GameState.ad_counts[String(kind)] = used(kind) + 1
	_rewarded_arrival = kind == &"arrival"
	reward_granted.emit(kind)
