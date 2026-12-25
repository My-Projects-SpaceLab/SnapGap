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
##   Web           : CrazyGames or Poki SDK, put in the page by the "Web CrazyGames" / "Web Poki"
##                   export presets (game/web/). Any other web page: the fake ad.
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
	if portal() != "":
		return "web"              # D111: on CrazyGames / Poki the portal shows its own test or real ads
	if MODE == "dev":
		return "dev"
	if (p == "Android" or p == "iOS") and _has_admob() and ad_id("rewarded") != "":
		return "admob"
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
	if not ads_ok():
		return false
	if portal() != "":
		return runs_done >= 1     # D111 portal rule: ask at every new game, the portal decides (it limits them itself)
	return not remove_ads and runs_done >= INTERSTITIAL_FROM_RUN and games_since_ad >= NO_AD_GAMES


func show_interstitial(cb: Callable) -> void:
	part = ""
	_start("interstitial", cb)


func _start(kind: String, cb: Callable) -> void:
	# D129: never two ads at once (a double tap, or an ad still closing): the new request is ignored
	if _cb.is_valid() or showing or _admob_open:
		return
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
	if portal() != "":
		_web_events(delta)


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


# ---------------- web: CrazyGames / Poki (D111) ----------------
## The portal's SDK and a small helper (window.snapPortal) are put in the web page by the export
## preset ("Web CrazyGames" / "Web Poki", files in game/web/). The game only talks to snapPortal.
var _js_start
var _js_done
var _portal := ""
var _ad_mute := false            # sound off while a portal ad plays
var _portal_mute := false        # D114: the portal's own mute button (CrazyGames)
var focus_mute := false          # step 3: the tab / app is in the background (main.gd sets it)
var _mute_poll := 0.0
var _data_checked := false
var _sent_loading := false
var _sent_play := false


var _ads_ok = null


func ads_ok() -> bool:
	## D115: false on a portal that doesn't allow ads (CrazyGames Basic launch): then no ad buttons
	## and no between-games ads at all
	if _ads_ok == null:
		_ads_ok = true
		if portal() != "":
			_ads_ok = bool(JavaScriptBridge.eval("window.snapPortal.adsAllowed !== false")) if OS.has_feature("web") else false
	return _ads_ok


func portal() -> String:
	## "crazygames", "poki" or "" (not on a portal page)
	if _portal == "" and OS.has_feature("web"):
		var n = JavaScriptBridge.eval("window.snapPortal ? window.snapPortal.name : ''")
		_portal = String(n) if n != null else ""
	elif _portal == "" and OS.has_feature("editor") and OS.get_cmdline_user_args().has("--portal=itch"):
		_portal = "itch"          # D182 checking tool: the itch version on the PC
	return _portal


func _apply_mute() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), _ad_mute or _portal_mute or focus_mute)


func set_focus_mute(on: bool) -> void:
	focus_mute = on
	_apply_mute()


func _web_start(_a) -> void:
	## portal rule: the game is silent while an ad plays
	_ad_mute = true
	_apply_mute()


func _web_done(a) -> void:
	_ad_mute = false
	_apply_mute()
	var ok := false
	if a is Array and a.size() > 0:
		ok = bool(a[0])
	_finish(ok)


func _web(kind: String) -> void:
	show_kind = kind
	_js_start = JavaScriptBridge.create_callback(_web_start)
	_js_done = JavaScriptBridge.create_callback(_web_done)
	var sp = JavaScriptBridge.get_interface("snapPortal")
	sp.ad(kind, _js_start, _js_done)


func portal_save(text: String) -> void:
	## D114: CrazyGames Data Module (saved in the player's account); other places: nothing
	if portal() != "" and _data_checked:     # never before the account's save was read (it would be lost)
		JavaScriptBridge.get_interface("snapPortal").setData(text)


func _web_events(delta: float) -> void:
	if not OS.has_feature("web"):
		return
	# D114: the account's save, once the SDK is ready
	if not _data_checked and bool(JavaScriptBridge.eval("!!(window.snapPortal && window.snapPortal.dataReady)")):
		_data_checked = true
		var d = JavaScriptBridge.get_interface("snapPortal").getData()
		get_parent().portal_data(String(d) if d != null else "")
	# D114: the portal's mute button
	_mute_poll -= delta
	if _mute_poll <= 0.0:
		_mute_poll = 0.5
		var mu = bool(JavaScriptBridge.eval("!!(window.snapPortal && window.snapPortal.muted)"))
		if mu != _portal_mute:
			_portal_mute = mu
			_apply_mute()
	## portal rules: say when loading is done, and when gameplay starts / stops (pause, game over, menus)
	var st := String(get_parent().get("state"))
	if not _sent_loading and st != "loading":
		_sent_loading = true
		JavaScriptBridge.eval("window.snapPortal && window.snapPortal.loadingDone()")
	var play := st == "play"
	if play != _sent_play:
		_sent_play = play
		JavaScriptBridge.eval("window.snapPortal && window.snapPortal.gameplay(%s)" % ("true" if play else "false"))


# ---------------- phone: AdMob (Poing Studios plugin) ----------------
## The plugin's classes only exist when the plugin is installed, so they are looked up by name
## (writing them directly would stop the game from starting without the plugin).
var _classes := {}
var _ads := {"rewarded": null, "interstitial": null}       # loaded, ready to show
var _loading := {"rewarded": false, "interstitial": false}
var _earned := false
var _admob_open := false         # an AdMob ad is on screen
var _cur_ad = null               # D127: the ad on screen is kept alive until it is closed (else its
                                 # "reward earned" / "closed" messages are lost when it is freed)
var _wait_t := 0.0               # D127: waiting for an ad to finish loading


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
	# D126 owner: SnapGap asks only for ads up to "T" (Teen) and says it is not a kids' app; the
	# AdMob account itself stays on MA (other apps keep their ads)
	var rc_c = _cls("RequestConfiguration")
	if rc_c != null:
		var rc = rc_c.new()
		rc.max_ad_content_rating = "T"
		rc.tag_for_child_directed_treatment = 0      # FALSE: not directed at children (13+)
		_cls("MobileAds").set_request_configuration(rc)
	_cls("MobileAds").initialize()
	_ask_consent()
	_admob_load("rewarded")
	_admob_load("interstitial")


func _ask_consent() -> void:
	## D123 (Poing AdMob plugin 5.x): Europe / UK need the user's consent before personalised ads
	## (Google's UMP form, shown only where the law asks). Its text is set on the AdMob website.
	var ump = _cls("UserMessagingPlatform")
	var params_c = _cls("ConsentRequestParameters")
	if ump == null or params_c == null:
		return
	ump.consent_information.update(params_c.new(), _consent_ok, _consent_err)


func _consent_ok() -> void:
	var ump = _cls("UserMessagingPlatform")
	if ump.consent_information.get_is_consent_form_available():
		ump.load_consent_form(_consent_form_loaded, _consent_err)


func _consent_form_loaded(form) -> void:
	var ump = _cls("UserMessagingPlatform")
	if ump.consent_information.get_consent_status() == 2:     # ConsentStatus.REQUIRED
		form.show(_consent_err)


func _consent_err(_e = null) -> void:
	pass                          # no form / no internet: ads still work (not personalised where needed)


func privacy_options_needed() -> bool:
	## D123: Settings shows "Privacy options" where the law asks for it (EU / UK)
	if provider() != "admob":
		return false
	var ump = _cls("UserMessagingPlatform")
	return ump != null and ump.consent_information.get_privacy_options_requirement_status() == 2   # REQUIRED


func show_privacy_options() -> void:
	var ump = _cls("UserMessagingPlatform")
	if ump != null:
		ump.show_privacy_options_form(_consent_err)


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
	## the ad was closed (or could not be shown): pay out a watched rewarded ad, go on after a break ad
	if not _admob_open:
		return
	_admob_open = false
	if _cur_ad != null:
		_cur_ad.destroy()
		_cur_ad = null
	_finish(_earned if show_kind == "rewarded" else true)


func _admob_closed_late() -> void:
	# a short wait: the "reward earned" message can arrive just after the ad is closed
	get_tree().create_timer(0.3).timeout.connect(_admob_closed)


func _admob_show(kind: String) -> void:
	show_kind = kind
	var ad = _ads[kind]
	if ad == null:
		_admob_load(kind)
		if kind == "rewarded":
			# D127: the ad may still be loading (the 2nd ad of a 2-ad reward): wait up to 6 s
			_wait_t = 6.0
			_wait_for_ad()
			return
		_finish(true)             # no between-runs ad ready: just go on
		return
	_ads[kind] = null
	_cur_ad = ad
	_earned = false
	_admob_open = true
	# D123 plugin 5.x: the closed / failed callbacks live on the ad's full_screen_content_callback
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = _admob_closed_late
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = _admob_failed_show
	if kind == "rewarded":
		var lis = _cls("OnUserEarnedRewardListener").new()
		lis.on_user_earned_reward = _on_reward
		ad.show(lis)
	else:
		ad.show()
	_admob_load(kind)             # the next one loads while this one plays


func _wait_for_ad() -> void:
	if _ads["rewarded"] != null:
		_admob_show("rewarded")
		return
	_wait_t -= 0.25
	if _wait_t <= 0.0:
		# no ad came: after the 1st ad of a 2-ad reward the player already watched one, so it is
		# given; otherwise there is no reward
		_finish(part.begins_with("2"))
		return
	get_tree().create_timer(0.25).timeout.connect(_wait_for_ad)


func _admob_failed_show(_err = null) -> void:
	_earned = false
	_admob_closed()


func _notification(what: int) -> void:
	## backup: if the "closed" message never arrives, coming back to the game ends the ad
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _admob_open:
		get_tree().create_timer(1.5).timeout.connect(_admob_closed)
