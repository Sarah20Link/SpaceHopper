extends Node
## Real AdMob provider (Poing Studios plugin, Android only). Same members as ad_provider_mock.gd.
## Order: UMP consent -> MobileAds.initialize -> preload interstitial + rewarded. Never blocks the game:
## any failure just leaves ads unavailable (can_show false, interstitial skipped silently).

signal finished(completed: bool)

# TODO(release): these are Google's official TEST ids. Replace with the real ids from the AdMob console,
# and the App ID (project setting admob/general/android/app_id) too, before release.
const IDS := {
	"banner": "ca-app-pub-3940256099942544/6300978111",
	"interstitial": "ca-app-pub-3940256099942544/1033173712",
	"rewarded": "ca-app-pub-3940256099942544/5224354917",
}
const VIEW_W := 480.0  # project viewport (stretch base)
const VIEW_H := 270.0

## Banner height in viewport px (320x50 dp), read by Monetization to reserve layout space.
var BANNER := Vector2(200, 24)
var _ready_ads := false
var _busy := false
var _interstitial: InterstitialAd
var _rewarded: RewardedAd
var _earned := false
var _view: AdView
var _want_banner := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var win := Vector2(DisplayServer.window_get_size())
	var stretch := minf(win.x / VIEW_W, win.y / VIEW_H)  # expand aspect: scale from the tighter axis
	var density := maxf(DisplayServer.screen_get_dpi(), 160) / 160.0  # dp -> screen px
	BANNER = Vector2(320.0, ceilf(50.0 * density / stretch))


func _ready() -> void:
	var p := ConsentRequestParameters.new()
	p.tag_for_under_age_of_consent = false
	UserMessagingPlatform.consent_information.update(p, _consent_updated, func(_e: FormError) -> void: _init_ads())


func _consent_updated() -> void:
	var ci := UserMessagingPlatform.consent_information
	if ci.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED and ci.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(
			func(f: ConsentForm) -> void: f.show(func(_e: FormError) -> void: _init_ads()),
			func(_e: FormError) -> void: _init_ads())
	else:
		_init_ads()


func _init_ads() -> void:
	if _ready_ads or not UserMessagingPlatform.consent_information.get_consent_status() in [ConsentInformation.ConsentStatus.NOT_REQUIRED, ConsentInformation.ConsentStatus.OBTAINED]:
		return  # no consent decision: ads stay unavailable
	_ready_ads = true
	var rc := RequestConfiguration.new()
	rc.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_T  # 12+
	rc.tag_for_child_directed_treatment = RequestConfiguration.TagForChildDirectedTreatment.FALSE
	rc.tag_for_under_age_of_consent = RequestConfiguration.TagForUnderAgeOfConsent.FALSE
	MobileAds.set_request_configuration(rc)
	var l := OnInitializationCompleteListener.new()
	l.on_initialization_complete = func(_s: InitializationStatus) -> void:
		_load_interstitial()
		_load_rewarded()
		if _want_banner:
			show_banner()
	MobileAds.initialize(l)


func _load_interstitial() -> void:
	_interstitial = null
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd) -> void: _interstitial = ad
	InterstitialAdLoader.new().load(IDS.interstitial, AdRequest.new(), cb)


func _load_rewarded() -> void:
	_rewarded = null
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void: _rewarded = ad
	RewardedAdLoader.new().load(IDS.rewarded, AdRequest.new(), cb)


func is_busy() -> bool:
	return _busy


## Is a fullscreen ad of this kind loaded? (Monetization hides offers when not.)
func can_show(kind: StringName) -> bool:
	return (_interstitial if kind == &"interstitial" else _rewarded) != null


func show_interstitial() -> void:
	var ad := _interstitial
	if ad == null:
		_end.call_deferred(false)
		return
	_begin(ad.full_screen_content_callback, false)
	ad.show()


func show_rewarded() -> void:
	var ad := _rewarded
	if ad == null:
		_end.call_deferred(false)
		return
	_earned = false
	_begin(ad.full_screen_content_callback, true)
	var l := OnUserEarnedRewardListener.new()
	l.on_user_earned_reward = func(_i: RewardedItem) -> void: _earned = true
	ad.show(l)


func _begin(cb: FullScreenContentCallback, rewarded: bool) -> void:
	_busy = true
	get_tree().paused = true
	cb.on_ad_dismissed_full_screen_content = func() -> void: _end(_earned if rewarded else true, rewarded)
	cb.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void: _end(false, rewarded)


func _end(completed: bool, rewarded := false) -> void:
	var was_busy := _busy
	_busy = false
	if was_busy:
		get_tree().paused = false
		if rewarded:
			_rewarded.destroy()
			_load_rewarded()
		else:
			_interstitial.destroy()
			_load_interstitial()
	finished.emit(completed)


func show_banner() -> void:
	_want_banner = true
	if not _ready_ads:
		return  # shown after init
	if _view == null:
		_view = AdView.new(IDS.banner, AdSize.BANNER, AdPosition.BOTTOM)
		_view.load_ad(AdRequest.new())
	_view.show()


func hide_banner() -> void:
	_want_banner = false
	if _view != null:
		_view.hide()


## UMP requires a way to reopen consent choices where the user's region demands it.
func privacy_options_required() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy_options() -> void:
	UserMessagingPlatform.show_privacy_options_form()
