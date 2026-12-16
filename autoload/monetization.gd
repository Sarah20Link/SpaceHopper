extends Node
## MOCK optional rewarded ads. No SDK, no network, nothing leaves the device.
## Callers apply the reward on reward_granted; counts/ad_free live in GameState (saved there).

signal reward_granted(kind: StringName)
signal reward_skipped(kind: StringName)

const AdMock := preload("res://ui/ad_mock.gd")

## Tests set a fixed "YYYY-MM-DD"; empty = system date.
var date_override := ""
var _layer: CanvasLayer
var _ad: Control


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
	return String(kind) in GameState.AD_KINDS and _ad == null and used(kind) < cap(kind)


func set_ad_free(on: bool) -> void:
	GameState.ad_free = on
	GameState.changed.emit()


## Mock ad (or instant grant when ad_free). Emits reward_granted or reward_skipped; nothing if capped.
func show_rewarded(kind: StringName) -> void:
	if not can_offer(kind):
		return
	if GameState.ad_free:
		_grant(kind)
		return
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 100
		_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_layer)
	_ad = AdMock.new()
	_ad.done.connect(_on_done.bind(kind))
	_layer.add_child(_ad)


func _on_done(completed: bool, kind: StringName) -> void:
	_ad.queue_free()
	_ad = null
	if completed:
		_grant(kind)
	else:
		reward_skipped.emit(kind)


func _grant(kind: StringName) -> void:
	GameState.ad_counts[String(kind)] = used(kind) + 1
	reward_granted.emit(kind)
