extends Node
## D108 / D110: one ad system for every platform. The game calls show_rewarded(kind, callback) and
## show_interstitial(callback); this file picks the provider for the device and the MODE below.
##
## MODE
##   "dev"  : a fake ad screen inside the game (no internet, no account). For testing on the PC.
##   "test" : the real ad networks with Google's official TEST ads (safe: no money, no ban risk).
##   "live" : your real ad IDs (only after your AdMob account is set up). NEVER tap your own live ads.
## On a PC (Windows / Mac / Linux) every mode shows the fake ad (no ad networks there).
## "live" with an empty ID below also falls back to the fake ad (and prints a warning).
##
## PROVIDERS (chosen by the device)
##   Android / iOS : Google AdMob through the Poing Studios AdMob plugin (Godot Asset Library).
##                   Without the plugin: the fake ad. See docs/ADS_SETUP.md.
##   Web           : CrazyGames or Poki SDK (whichever page the game runs on), via JavaScript.
##   Steam / PC    : no ads (the fake ad only appears while testing).

const MODE := "test"

# Google's official TEST ad unit IDs (public, safe for everybody to use while testing)
const TEST_IDS := {
	"Android": {"rewarded": "ca-app-pub-3940256099942544/5224354917", "interstitial": "ca-app-pub-3940256099942544/1033173712"},
	"iOS": {"rewarded": "ca-app-pub-3940256099942544/1712485313", "interstitial": "ca-app-pub-3940256099942544/4411468910"},
}
# YOUR real ad unit IDs (owner's AdMob account). The App ID goes in the plugin's export settings,
# not here (docs/ADS_SETUP.md). Android App ID: ca-app-pub-1522963200705787~9083529858
const LIVE_IDS := {
	"Android": {"rewarded": "ca-app-pub-1522963200705787/2814469123", "interstitial": "ca-app-pub-1522963200705787/8210266032"},
	"iOS": {"rewarded": "", "interstitial": ""},
}
# D110 owner: between-runs ad on the 4th game, only if no ad at all was watched in the last 3 games
const INTERSTITIAL_FROM_RUN := 4     # never in the player's first games
const NO_AD_GAMES := 3

var showing := false             # the fake ad is on screen (menu.gd draws it)
var show_t := 0.0
var show_kind := ""              # rewarded / interstitial
var show_len := 5.0
var part := ""                   # "1 / 2" when the reward needs two ads
var _cb: Callable
var games_since_ad := 0          # saved by main.gd
var remove_ads := false          # bought "No Ads": no between-runs ads (rewarded stay, they are a choice)


func platform() -> String:
	return OS.get_name()          # Android, iOS, Web, Windows, macOS, Linux


func provider() -> String:
	var p := platform()
	if MODE == "dev":
		return "dev"
	if (p == "Android" or p == "iOS") and _has_admob() and ad_id("rewarded") != "":
		return "admob"
	if p == "Web" and _web_sdk():
		return "web"
	return "dev"


func ad_id(kind: String) -> String:
	var ids: Dictionary = (TEST_IDS if MODE == "test" else LIVE_IDS).get(platform(), {})
	return String(ids.get(kind, ""))


func _ready() -> void:
	if MODE == "live" and (platform() == "Android" or platform() == "iOS") and ad_id("rewarded") == "":
		push_warning("ads.gd: MODE is live but LIVE_IDS are empty: showing the fake ad")
	if provider() == "admob":
		_admob_start()


# ---------------- what the game calls ----------------
func show_rewarded(kind: String, cb: Callable, part_text := "") -> void:
	## kind is a label (extra_life / double_coins / home_coins). cb(true) when the reward is earned.
	part = part_text
	_start("rewarded", cb)


func on_game_end() -> void:
	games_since_ad += 1


func interstitial_due(runs_done: int) -> bool:
	## asked when a new game starts (Play Again / Play)
	return not remove_ads and runs_done >= INTERSTITIAL_FROM_RUN and games_since_ad >= NO_AD_GAMES


func show_interstitial(cb: Callable) -> void:
	part = ""
	_start("interstitial", cb)


func _start(kind: String, cb: Callable) -> void:
	_cb = cb
	match provider():
		"web":
			_web(kind)
		"admob":
			_admob_show(kind)
		_:
			showing = true
			show_t = 0.0
			show_kind = kind
			show_len = 5.0 if kind == "rewarded" else 3.0


func _process(delta: float) -> void:
	if showing:
		show_t += delta


func can_close() -> bool:
	return showing and show_t >= show_len


func close_dev_ad() -> void:
	## the player closed the fake ad after its countdown: a rewarded ad pays out
	if not can_close():
		return
	showing = false
	_finish(true)


func _finish(ok: bool) -> void:
	## any ad watched (rewarded to the end, or a between-runs ad) resets the "games without ads" count
	if ok or show_kind == "interstitial":
		games_since_ad = 0
	var c := _cb
	_cb = Callable()              # cleared first: the callback may start the next ad (2-ad rewards)
	if c.is_valid():
		c.call(ok)


# ---------------- web: CrazyGames / Poki ----------------
var _js_ok
var _js_fail


func _web_sdk() -> bool:
	## the page has the CrazyGames or Poki SDK (their own test ads show while testing on their site)
	return bool(JavaScriptBridge.eval("!!((window.CrazyGames && window.CrazyGames.SDK) || window.PokiSDK)"))


func _web_ok(_a) -> void:
	_finish(true)


func _web_fail(_a) -> void:
	_finish(false)


func _web(kind: String) -> void:
	show_kind = kind
	_js_ok = JavaScriptBridge.create_callback(_web_ok)
	_js_fail = JavaScriptBridge.create_callback(_web_fail)
	var win = JavaScriptBridge.get_interface("window")
	win.snapOk = _js_ok
	win.snapFail = _js_fail
	var t := "rewarded" if kind == "rewarded" else "midgame"
	JavaScriptBridge.eval("""
		(function(){
		  if (window.CrazyGames && window.CrazyGames.SDK) {
		    window.CrazyGames.SDK.ad.requestAd('%s', {adFinished: function(){window.snapOk()}, adError: function(){window.snapFail()}});
		  } else if (window.PokiSDK) {
		    var p = '%s' === 'rewarded' ? window.PokiSDK.rewardedBreak() : window.PokiSDK.commercialBreak();
		    p.then(function(r){ (r === false) ? window.snapFail() : window.snapOk(); });
		  } else { window.snapFail(); }
		})();""" % [t, t])


# ---------------- phone: AdMob (Poing Studios plugin) ----------------
## The plugin's classes only exist when the plugin is installed, so they are looked up by name
## (writing them directly would stop the game from starting without the plugin).
var _classes := {}
var _ads := {"rewarded": null, "interstitial": null}       # loaded, ready to show
var _loading := {"rewarded": false, "interstitial": false}
var _earned := false
var _admob_open := false         # an AdMob ad is on screen


func _cls(name: String):
	if _classes.is_empty():
		for c in ProjectSettings.get_global_class_list():
			_classes[String(c["class"])] = String(c["path"])
	if not _classes.has(name):
		return null
	return load(_classes[name])


func _has_admob() -> bool:
	return _cls("MobileAds") != null and _cls("RewardedAdLoader") != null


func _admob_start() -> void:
	_cls("MobileAds").initialize()
	_ask_consent()
	_admob_load("rewarded")
	_admob_load("interstitial")


func _ask_consent() -> void:
	## Europe / UK need the user's consent before personalised ads (Google's UMP form; shown only
	## where the law asks for it). The form's text is set in the AdMob website (Privacy & messaging).
	var params_c = _cls("ConsentRequestParameters")
	var info = _cls("ConsentInformation")
	var form = _cls("ConsentForm")
	var upd = _cls("OnConsentInfoUpdateListener")
	var dis = _cls("OnConsentFormDismissedListener")
	if params_c == null or info == null or form == null or upd == null or dis == null:
		return
	info.request_consent_info_update(params_c.new(), upd.new(_consent_ok, _consent_err))


func _consent_ok() -> void:
	if _cls("ConsentInformation").is_consent_form_available():
		_cls("ConsentForm").load_and_show_consent_form_if_required(_cls("OnConsentFormDismissedListener").new(_consent_err))


func _consent_err(_e = null) -> void:
	pass                          # no form / no internet: ads still work (not personalised where needed)


func _admob_load(kind: String) -> void:
	if _loading[kind] or _ads[kind] != null:
		return
	var loader = _cls("RewardedAdLoader" if kind == "rewarded" else "InterstitialAdLoader")
	var cb_c = _cls("RewardedAdLoadCallback" if kind == "rewarded" else "InterstitialAdLoadCallback")
	var req = _cls("AdRequest")
	if loader == null or cb_c == null or req == null:
		return
	_loading[kind] = true
	var cb = cb_c.new()
	cb.on_ad_loaded = _on_loaded.bind(kind)
	cb.on_ad_failed_to_load = _on_load_failed.bind(kind)
	loader.new().load(ad_id(kind), req.new(), cb)


func _on_loaded(ad, kind: String) -> void:
	_ads[kind] = ad
	_loading[kind] = false


func _on_load_failed(_err, kind: String) -> void:
	_loading[kind] = false
	get_tree().create_timer(30.0).timeout.connect(_admob_load.bind(kind))   # try again later


func _on_reward(_item = null) -> void:
	_earned = true


func _admob_closed() -> void:
	_finish(_earned if show_kind == "rewarded" else true)


func _admob_show(kind: String) -> void:
	show_kind = kind
	var ad = _ads[kind]
	if ad == null:
		_admob_load(kind)
		_finish(false)            # no ad ready: a reward is not given; a between-runs ad is skipped
		return
	_ads[kind] = null
	_earned = false
	_admob_open = true
	if kind == "rewarded":
		var lis_c = _cls("OnUserEarnedRewardListener")
		ad.show(lis_c.new(_on_reward))
	else:
		ad.show()
	_admob_load(kind)             # the next one loads while this one plays


func _notification(what: int) -> void:
	## the game comes back to the front when the AdMob ad is closed
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _admob_open:
		_admob_open = false
		# a short wait: the "reward earned" message can arrive just after the game is back
		get_tree().create_timer(0.4).timeout.connect(_admob_closed)
