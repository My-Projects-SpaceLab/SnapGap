extends Node
## D108: one ad system for every platform. The game calls show_rewarded(kind, callback) and
## show_interstitial(); this file picks the provider for the device and the MODE below.
##
## MODE
##   "dev"  : a fake ad screen inside the game (no internet, no account). For testing on the PC.
##   "test" : the real ad networks with their official TEST ads (safe: no money, no ban risk).
##   "live" : your real ad IDs (only after your accounts are set up). NEVER tap your own live ads.
## On a PC (Windows / Mac / Linux) "test" and "live" fall back to "dev" (no ad networks there).
##
## PROVIDERS (chosen by the device)
##   Android / iOS : Google AdMob (with mediation later). Needs the AdMob plugin for Godot in the
##                   Android / iOS export (see docs/ADS_SETUP.md). Until it is installed: "dev".
##   Web           : CrazyGames or Poki SDK (whichever page the game runs on), via JavaScript.
##   Steam / PC    : no ads.

const MODE := "dev"

# Google's official TEST ad unit IDs (public, safe for everybody to use while testing)
const TEST_IDS := {
	"Android": {"rewarded": "ca-app-pub-3940256099942544/5224354917", "interstitial": "ca-app-pub-3940256099942544/1033173712"},
	"iOS": {"rewarded": "ca-app-pub-3940256099942544/1712485313", "interstitial": "ca-app-pub-3940256099942544/4411468910"},
}
# YOUR real IDs go here when the AdMob account exists (owner)
const LIVE_IDS := {
	"Android": {"rewarded": "", "interstitial": ""},
	"iOS": {"rewarded": "", "interstitial": ""},
}
# between-runs ads: never in the first runs, then at most one every N crashes
const INTERSTITIAL_FROM_RUN := 4
const INTERSTITIAL_EVERY := 4

var showing := false             # a dev ad is on screen (menu.gd draws it)
var show_t := 0.0
var show_kind := ""              # rewarded / interstitial
var show_len := 5.0
var _cb: Callable
var crashes_since_ad := 0
var remove_ads := false          # bought "remove ads": no between-runs ads (rewarded stay optional)


func platform() -> String:
	return OS.get_name()          # Android, iOS, Web, Windows, macOS, Linux


func provider() -> String:
	var p := platform()
	if MODE == "dev":
		return "dev"
	if p == "Android" or p == "iOS":
		return "admob" if Engine.has_singleton("PoingGodotAdMob") or Engine.has_singleton("GodotAdMob") else "dev"
	if p == "Web":
		return "web"
	return "dev"                  # PC: no ad network


func ad_id(kind: String) -> String:
	var ids: Dictionary = (TEST_IDS if MODE == "test" else LIVE_IDS).get(platform(), {})
	return String(ids.get(kind, ""))


func show_rewarded(kind: String, cb: Callable) -> void:
	## kind is just a label (extra_life / double_coins). cb(true) when the reward is earned.
	_start("rewarded", cb)


func on_crash() -> void:
	crashes_since_ad += 1


func interstitial_due(runs_done: int) -> bool:
	## a between-runs ad is shown when the player presses Play Again (never early, never if bought)
	return not remove_ads and runs_done >= INTERSTITIAL_FROM_RUN and crashes_since_ad >= INTERSTITIAL_EVERY


func show_interstitial(cb: Callable) -> void:
	crashes_since_ad = 0
	_start("interstitial", cb)


func _start(kind: String, cb: Callable) -> void:
	_cb = cb
	match provider():
		"web":
			_web(kind)
		"admob":
			_admob(kind)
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
	## the player closed the fake ad: a rewarded ad watched to the end pays out; a between-runs ad
	## just continues
	if not can_close():
		return
	showing = false
	_finish(true)


func _finish(ok: bool) -> void:
	if _cb.is_valid():
		_cb.call(ok)
	_cb = Callable()


# ---------------- web: CrazyGames / Poki ----------------
var _js_ok
var _js_fail


func _web(kind: String) -> void:
	_js_ok = JavaScriptBridge.create_callback(func(_a): _finish(true))
	_js_fail = JavaScriptBridge.create_callback(func(_a): _finish(false))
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


# ---------------- phone: AdMob ----------------
func _admob(kind: String) -> void:
	## The exact calls depend on the AdMob plugin version installed in the export (docs/ADS_SETUP.md).
	## Until it is installed and checked on a phone, the fake ad is used so nothing breaks.
	push_warning("AdMob %s ad (%s): plugin calls are set up when the plugin is installed" % [kind, ad_id(kind)])
	showing = true
	show_t = 0.0
	show_kind = kind
	show_len = 5.0 if kind == "rewarded" else 3.0
