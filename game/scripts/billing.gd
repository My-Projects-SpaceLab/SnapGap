extends Node
const Tuning = preload("res://scripts/tuning.gd")
## D125: in-app purchases through the official "Godot Google Play Billing" plugin (3.x, BillingClient).
## The plugin's class only exists when the plugin is installed, so it is looked up by name (the game
## still runs without it). In the Godot editor (your PC) "buy" gives the pack at once, for testing.
## All packs are one-time purchases: bought once, acknowledged, restored with Restore Purchases.

signal granted(product_id: String, token: String)   # pay out this pack (main.gd decides what is inside)
signal message(text: String)              # a short line to show the player

var client = null                          # BillingClient (plugin)
var prices := {}                           # product_id -> "₹89.00" (from Google Play, in the player's money)
var ready_ok := false
var _queried := false


func _ready() -> void:
	var cls = _cls("BillingClient")
	if cls == null or OS.get_name() != "Android":
		return
	client = cls.new()
	add_child(client)
	client.connected.connect(_on_connected)
	client.disconnected.connect(_on_disconnected)
	client.connect_error.connect(_on_connect_error)
	client.query_product_details_response.connect(_on_details)
	client.query_purchases_response.connect(_on_query_purchases)
	client.on_purchase_updated.connect(_on_purchase_updated)
	client.acknowledge_purchase_response.connect(_on_acknowledged)
	client.start_connection()


func _cls(name: String):
	for c in ProjectSettings.get_global_class_list():
		if String(c["class"]) == name:
			return load(String(c["path"]))
	return null


func available() -> bool:
	return OS.has_feature("editor") or (client != null and ready_ok)


func price(product_id: String, fallback: String) -> String:
	return String(prices.get(product_id, fallback))


func buy(product_id: String) -> void:
	if OS.has_feature("editor"):
		granted.emit(product_id, "")       # PC test: no money, the pack is given at once
		return
	if OS.get_name() != "Android":
		message.emit("Packs are sold in the Android app on Google Play")   # D146: web/PC builds never give packs free
		return
	if client == null or not ready_ok or not _queried:
		message.emit("Store not ready, try again in a moment")
		if client != null and not ready_ok:
			client.start_connection()
		return
	var r: Dictionary = client.purchase(product_id)
	if int(r.get("response_code", -1)) != 0:
		message.emit("Could not open the store")


func restore() -> void:
	## Restore Purchases: Google Play lists what this account owns; owned packs are given back
	if OS.has_feature("editor"):
		message.emit("Restore works on the phone")
		return
	if client == null or not ready_ok:
		message.emit("Store not ready, try again in a moment")
		return
	client.query_purchases(0)              # ProductType.INAPP


# ---------------- plugin callbacks ----------------
func _on_connected() -> void:
	ready_ok = true
	client.query_product_details(PackedStringArray(Tuning.PACK_IDS), 0)   # INAPP
	client.query_purchases(0)              # finish anything bought while the game was closed


func _on_disconnected() -> void:
	ready_ok = false


func _on_connect_error(_code: int, _msg: String) -> void:
	ready_ok = false


func _on_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != 0:
		return
	_queried = true
	for d in r.get("product_details", []):
		var offers = d.get("one_time_purchase_offer_details_list", null)
		if offers is Array and offers.size() > 0:
			prices[String(d.get("product_id", ""))] = String(offers[0].get("formatted_price", ""))


func _on_query_purchases(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) == 0:
		for p in r.get("purchases", []):
			_handle(p)


func _on_purchase_updated(r: Dictionary) -> void:
	var code := int(r.get("response_code", -1))
	if code == 0:
		for p in r.get("purchases", []):
			_handle(p)
	elif code == 1:
		pass                               # the player cancelled
	elif code == 7:
		message.emit("Already owned: use Restore Purchases")
	else:
		message.emit("Purchase did not go through")


func _handle(p: Dictionary) -> void:
	var state := int(p.get("purchase_state", 0))
	if state == 2:                         # PENDING: pay out later, when it is paid
		message.emit("Purchase pending: it arrives when the payment is done")
		return
	if state != 1:                         # not PURCHASED
		return
	var token := String(p.get("purchase_token", ""))
	var consumable := false
	for id in p.get("product_ids", []):
		granted.emit(String(id), token)    # main.gd pays each pack (or each crystal purchase) once
		for cp in Tuning.CRYSTAL_PACKS:
			if cp["id"] == String(id):
				consumable = true
	if consumable:
		client.consume_purchase(token)     # D130: crystal packs can be bought again (also acknowledges)
	elif not bool(p.get("is_acknowledged", false)):
		client.acknowledge_purchase(token) # else Google refunds it


func _on_acknowledged(_r: Dictionary) -> void:
	pass
