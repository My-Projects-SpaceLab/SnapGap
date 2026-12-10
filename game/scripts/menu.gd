extends Node2D
## D94 / D96: the menus, drawn over the game: loading, home, pause, game over (+ unlock popup),
## settings, the Gappi screen (evolution + skins), and the pause button while playing.
## Buttons (where they are, what they do) come from main.gd ui_buttons() / ui_press(): what you see
## and what you tap always match.
## One design: glass panels (no shine bars), violet -> sky gradient for the main action, glass for
## the others, one set of line icons (art/ui/icons, tools/make_ui.py), Fredoka font.

const Tuning = preload("res://scripts/tuning.gd")
const Progress = preload("res://scripts/progress.gd")
var m                              # the game (main.gd)
var tex = {}
var icons = {}
var kit = {}
var f5: Font
var f6: Font
var f7: Font
const SHADOW_COL = Color(0.03, 0.01, 0.14, 0.5)
const SOFT = Color(0.84, 0.87, 1.0, 0.78)        # secondary text
const GOLD = Color(1.0, 0.86, 0.5)
const VIOLET = Color(0.49, 0.36, 1.0)
const SKY = Color(0.24, 0.77, 1.0)


func _ready() -> void:
	m = get_parent()
	for n in ["bg_loading", "bg_home", "bg_home_blur", "logo", "dizzy", "btn_primary", "btn_glass",
			"switch_on", "switch_off", "tile", "tile_strong",
			"stand_normal", "stand_gold", "stand_pink", "stand_lilac", "stand_cream", "stand_peach", "btn_play_gold", "btn_play_glass",
			"line_ribbon", "line_plate", "line_bubble",
			"dizzy_gold", "dizzy_pink", "dizzy_lilac", "dizzy_cream", "dizzy_peach"]:
		var t = load("res://art/ui/%s.png" % n)
		if n == "logo" and ResourceLoader.exists("res://art/ui/logo_sharp.png"):
			t = load("res://art/ui/logo_sharp.png")       # D141 owner: the logo sharper and clearer (original kept)
		if t is Texture2D:
			tex[n] = m.smooth_tex(t)
	# D98: the owner's HD kit (art/ui/kit): round icons, frame, pills, switches, segments, bar
	for n in ["back", "shop", "skins", "check", "close", "code", "controls", "gap", "gear", "globe", "home",
			"lock", "move", "music", "pause", "play", "replay", "sound", "trophy", "vibrate"]:
		var t = load("res://art/ui/kit/%s.png" % n)
		if t is Texture2D:
			icons[n] = m.smooth_tex(t)
	for n in ["frame", "pill_dark", "pill_light", "switch_on", "switch_off", "round", "round_gem", "seg_on", "seg_off", "bar"]:
		var t = load("res://art/ui/kit/%s.png" % n)
		if t is Texture2D:
			kit[n] = m.smooth_tex(t)
	for n in ["stand_cream", "stand_peach"]:
		var t = load("res://art/ui/%s.png" % n)
		if t is Texture2D:
			tex[n] = m.smooth_tex(t)
	for k in ["magnet", "double", "auto", "shield"]:
		if m.wtex.has("power_" + k):
			tex["power_" + k] = m.wtex["power_" + k]
	f5 = _font(500)
	f6 = _font(600)
	f7 = _font(700)


func _font(w: int) -> Font:
	var f = load("res://fonts/fredoka-%d.woff" % w)
	return f if f is Font else ThemeDB.fallback_font


func _process(_delta: float) -> void:
	queue_redraw()


# ================= building blocks =================
func sbox(bg: Color, border: Color, bw: int, r: int, shadow := 0) -> StyleBoxFlat:
	var b = StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(r)
	b.corner_detail = 12
	b.anti_aliasing = true
	if shadow > 0:
		b.shadow_color = Color(0.02, 0.0, 0.12, 0.42)
		b.shadow_size = shadow
		b.shadow_offset = Vector2(0, 10)
	return b


func panel(r: Rect2, rad := 32, dark := false) -> void:
	## D98: the owner's ornate frame around a soft dark glass inside
	var f = kit.get("frame")
	if f == null:
		draw_style_box(sbox(Color(0.06, 0.07, 0.2, 0.78 if dark else 0.62), Color(1, 1, 1, 0.3), 1, rad, 26), r)
		return
	# D100 owner: ONE box: the dark glass fills exactly the frame's opening (no second box inside)
	var k = minf(1.0, minf(r.size.x / 520.0, r.size.y / 560.0)) * 0.62
	var inner = Rect2(r.position + Vector2(76, 66) * k - Vector2(18, 18), r.size - Vector2(76 + 82, 66 + 70) * k + Vector2(36, 36))
	draw_style_box(sbox(Color(0.06, 0.07, 0.2, 0.82 if dark else 0.66), Color(0, 0, 0, 0), 0, int(clampf(14.0 * k, 4.0, 10.0)), 22), inner.grow(4))
	nine(f, r.grow(18), Vector2(200, 235), k)


func nine(t: Texture2D, r: Rect2, corner: Vector2, k: float) -> void:
	## nine-slice: the four corners keep their shape (scaled by k), the edges stretch, no middle
	var ts = t.get_size()
	var c = corner
	var ck = c * k
	var midw = maxf(r.size.x - 2 * ck.x, 0.0)
	var midh = maxf(r.size.y - 2 * ck.y, 0.0)
	var sx = [0.0, c.x, ts.x - c.x]
	var sw = [c.x, ts.x - 2 * c.x, c.x]
	var sy = [0.0, c.y, ts.y - c.y]
	var sh = [c.y, ts.y - 2 * c.y, c.y]
	var dx = [r.position.x, r.position.x + ck.x, r.end.x - ck.x]
	var dw = [ck.x, midw, ck.x]
	var dy = [r.position.y, r.position.y + ck.y, r.end.y - ck.y]
	var dh = [ck.y, midh, ck.y]
	for j in 3:
		for i in 3:
			if i == 1 and j == 1:
				continue
			var src = Rect2(sx[i], sy[j], sw[i], sh[j])
			if i == 1:
				src = Rect2(c.x, sy[j], 2, sh[j])          # a plain bit of the edge, stretched
			if j == 1:
				src = Rect2(sx[i], c.y, sw[i], 2)
			draw_texture_rect_region(t, Rect2(dx[i], dy[j], dw[i], dh[j]), src)


func chip(r: Rect2) -> void:
	draw_style_box(sbox(Color(0.07, 0.08, 0.22, 0.45), Color(1, 1, 1, 0.22), 1, int(r.size.y * 0.5), 6), r)


func fnt(w: int) -> Font:
	return f7 if w >= 7 else (f6 if w == 6 else f5)


func txt(s: String, pos: Vector2, size: int, w := 6, col := Color.WHITE, align := "c", shadow := true) -> void:
	var f = fnt(w)
	var tw = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x = pos.x - tw * 0.5
	if align == "l":
		x = pos.x
	elif align == "r":
		x = pos.x - tw
	var y = pos.y + (f.get_ascent(size) - f.get_descent(size)) * 0.5
	if shadow:
		draw_string(f, Vector2(x, y + 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, SHADOW_COL)
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func txt_fit(s: String, pos: Vector2, max_w: float, size: int, w := 6, col := Color.WHITE, align := "l", shadow := false) -> void:
	## D100: text that always fits its box: the size shrinks until it fits (on any screen)
	var fs = size
	while fs > 10 and text_w(s, fs, w) > max_w:
		fs -= 1
	txt(s, pos, fs, w, col, align, shadow)


func txt_wrap(s: String, pos: Vector2, max_w: float, size: int, w := 5, col := Color.WHITE, line_h := 0.0) -> void:
	## D100: text over two lines when it is too long for one (left aligned)
	if text_w(s, size, w) <= max_w:
		txt(s, pos, size, w, col, "l", false)
		return
	var words = s.split(" ")
	var a = ""
	var i = 0
	while i < words.size() and text_w((a + " " + words[i]).strip_edges(), size, w) <= max_w:
		a = (a + " " + words[i]).strip_edges()
		i += 1
	var rest = " ".join(words.slice(i))
	var lh = line_h if line_h > 0.0 else size * 1.25
	txt_fit(a, pos, max_w, size, w, col)
	txt_fit(rest, pos + Vector2(0, lh), max_w, size, w, col)


func text_w(s: String, size: int, w := 6) -> float:
	return fnt(w).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func cover(t: Texture2D) -> Rect2:
	var s: Vector2 = get_viewport_rect().size
	var ts = t.get_size()
	var k = maxf(s.x / ts.x, s.y / ts.y)
	return Rect2((s - ts * k) * 0.5, ts * k)


func pill(r: Rect2, kind: String, label: String, fs := 26, glyph := "") -> void:
	## kind "primary" (gradient) or "glass"; the round ends stay round at any width
	var t = kit.get("pill_light" if kind == "primary" else "pill_dark")
	if t == null:
		draw_style_box(sbox(VIOLET if kind == "primary" else Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.3), 1, int(r.size.y * 0.5)), r)
	else:
		var ts = t.get_size()
		var k = r.size.y / 100.0                   # the pill body is 100 px tall in the kit picture
		var pad = 18.0
		var cap = 120.0
		var top = r.position.y - pad * k
		var hh = ts.y * k
		var lw = cap * k
		var lx = r.position.x - pad * k
		var rx = r.end.x + pad * k - lw
		draw_texture_rect_region(t, Rect2(lx, top, lw, hh), Rect2(0, 0, cap, ts.y))
		draw_texture_rect_region(t, Rect2(rx, top, lw, hh), Rect2(ts.x - cap, 0, cap, ts.y))
		if rx > lx + lw:
			draw_texture_rect_region(t, Rect2(lx + lw, top, rx - lx - lw, hh), Rect2(cap, 0, ts.x - 2 * cap, ts.y))
	var c = r.get_center()
	if glyph != "" and label != "":
		var gs = fs * 1.75
		var total = gs + 10 + text_w(label, fs)
		icon(glyph, Vector2(c.x - total * 0.5 + gs * 0.5, c.y), gs)
		txt(label, Vector2(c.x - total * 0.5 + gs + 10, c.y), fs, 6, Color.WHITE, "l")
	elif glyph != "":
		icon(glyph, c, fs * 1.1)
	elif label != "":
		txt(label, c, fs, 6)


const ALIAS = {"bag": "shop", "bunny": "skins"}


func icon(glyph_name: String, c: Vector2, s: float, col := Color.WHITE) -> void:
	var t = icons.get(ALIAS.get(glyph_name, glyph_name))
	if t != null:
		draw_texture_rect(t, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)


func round_btn(r: Rect2, glyph: String, strong := false, _gs := 0.5) -> void:
	## D98: the owner's round icons are whole buttons; an empty one is the plain (or gem) ring
	var s = r.size.x * 1.18
	if glyph != "" and icons.has(ALIAS.get(glyph, glyph)):
		icon(glyph, r.get_center(), s)
		return
	var t = kit.get("round_gem" if strong else "round")
	if t != null:
		draw_texture_rect(t, Rect2(r.get_center() - Vector2(s, s) * 0.5 * 124.0 / 98.0, Vector2(s, s) * 124.0 / 98.0), false)
	else:
		draw_circle(r.get_center(), r.size.x * 0.5, Color(0.1, 0.1, 0.3, 0.6))


func coin(c: Vector2, s: float) -> void:
	var t = m.wtex.get("coin_0")
	if t == null:
		draw_circle(c, s * 0.5, Color(1, 0.8, 0.2))
		return
	var w = s * t.get_size().x / t.get_size().y
	draw_texture_rect(t, Rect2(c - Vector2(w, s) * 0.5, Vector2(w, s)), false)


func crystal(c: Vector2, s: float, dim := false) -> void:
	var a = 0.45 if dim else 1.0
	var top = c + Vector2(0, -s * 0.5)
	var r = c + Vector2(s * 0.34, -s * 0.12)
	var bot = c + Vector2(0, s * 0.5)
	var l = c + Vector2(-s * 0.34, -s * 0.12)
	var mid = c + Vector2(0, -s * 0.02)
	draw_colored_polygon(PackedVector2Array([top, r, bot, l]), Color(0.69, 0.59, 1.0, a))
	draw_colored_polygon(PackedVector2Array([top, r, mid]), Color(0.9, 0.86, 1.0, a))
	draw_colored_polygon(PackedVector2Array([l, mid, bot]), Color(0.55, 0.43, 0.94, a))


func star5(c: Vector2, s: float, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in 10:
		var a = -PI / 2 + i * PI / 5
		var rr = s if i % 2 == 0 else s * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)


func sparkle(c: Vector2, s: float, a: float) -> void:
	if a <= 0.01:
		return
	draw_circle(c, s * 0.9, Color(0.85, 0.8, 1.0, 0.16 * a))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.18, -s * 0.18), c + Vector2(s, 0),
		c + Vector2(s * 0.18, s * 0.18), c + Vector2(0, s), c + Vector2(-s * 0.18, s * 0.18), c + Vector2(-s, 0),
		c + Vector2(-s * 0.18, -s * 0.18)]), Color(1, 1, 1, a))


func switch_at(row: Rect2, on: bool) -> void:
	var t = kit.get("switch_on" if on else "switch_off")
	if t == null:
		return
	var sz = t.get_size() * 0.58
	draw_texture_rect(t, Rect2(Vector2(row.end.x - 10 - sz.x, row.get_center().y - sz.y * 0.5), sz), false)


var badges = {}


func badge_tex(n: String):
	## D99: badge pictures (art/badges), loaded when first needed
	if not badges.has(n):
		var t = load("res://art/badges/%s.png" % n)
		badges[n] = m.smooth_tex(t) if t is Texture2D else null
	return badges[n]


func draw_badge(n: String, c: Vector2, s: float, mode := "full") -> void:
	## mode: full / dim (not reached yet) / dark (unknown: a silhouette)
	var t = badge_tex(n)
	if t == null:
		draw_circle(c, s * 0.45, Color(0.1, 0.1, 0.25))
		return
	var col = Color.WHITE
	if mode == "dim":
		col = Color(0.55, 0.55, 0.7, 0.85)
	elif mode == "dark":
		col = Color(0.12, 0.12, 0.22, 0.95)
	draw_texture_rect(t, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)


var forms = {}


func form_tex(kind: String, skin: String):
	## D102: Gapster / Gaplord pictures (art/forms) for the chosen evolution form; null for Gappi
	var f: int = m.gappi_form()
	if f <= 0:
		return null
	# D105: the form's own skin (its own colours; Gappi's skins are only for Gappi)
	var base = ["", "gapster", "gaplord"][mini(f, 2)]
	var sid = skin if skin.begins_with(base) else m.current_skin()
	var n = "%s_%s" % [base, kind] if sid == base or not sid.begins_with(base) else "%s_%s_%s" % [base, kind, sid.substr(base.length() + 1)]
	if not forms.has(n):
		var t = load("res://art/forms/%s.png" % n)
		forms[n] = m.smooth_tex(t) if t is Texture2D else null
	return forms[n]


func gappi_tex(skin: String):
	if skin.begins_with("gapster") or skin.begins_with("gaplord"):
		return form_tex("stand", skin)
	return tex.get("stand_" + skin, tex.get("stand_normal"))


func btn(id: String) -> Rect2:
	for b in m.ui_buttons():
		if b["id"] == id:
			return b["rect"]
	return Rect2()


func _num(n: int) -> String:
	var s = str(absi(n))
	var out = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


# ================= screens =================
func _draw() -> void:
	match m.state:
		"loading":
			draw_loading()
		"ready":
			draw_home()
			if m.unlock_pending != "":
				draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.02, 0.02, 0.08, 0.7))
				draw_unlock()                 # D129: the surprise also shows on home
		"play":
			var r = btn("pause")
			if r.size.x > 0.0:
				round_btn(r, "pause", false, 0.42)
		"pause":
			draw_pause()
		"dead":
			if m.unlock_pending != "":
				draw_unlock()
			elif not m.prog.queue.is_empty() and not m.tutorial:
				draw_reward()
			else:
				draw_game_over()
		"settings":
			draw_settings()
		"skins":
			draw_gappi()
		"shop":
			draw_shop()
		"packs":
			draw_packs()
		"trophies":
			draw_trophies()
		"challenges":
			draw_challenges()
	if m.ads != null and m.ads.showing:
		draw_dev_ad()
	if m.is_portrait():
		draw_rotate()
	if m.state != "play" and m.msg_t > 0.0:
		var s: Vector2 = get_viewport_rect().size
		var c: Color = m.msg_col
		c.a = clampf(m.msg_t * 2.0, 0.0, 1.0)
		var w = text_w(m.msg, 24) + 56
		var r = Rect2(s.x * 0.5 - w * 0.5, s.y - 90, w, 50)
		draw_style_box(sbox(Color(0.07, 0.08, 0.22, 0.8 * c.a), Color(1, 1, 1, 0.3 * c.a), 1, 25, 10), r)
		txt(m.msg, r.get_center(), 24, 6, c)


func draw_rotate() -> void:
	## A17: phone held upright (mobile web): a calm full screen asking to turn it sideways
	var s: Vector2 = get_viewport_rect().size
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.02, 0.1, 0.7))
	var c := s * 0.5 + Vector2(0, -60)
	var t := float(Time.get_ticks_msec()) / 1000.0
	var ang := -PI * 0.5 * clampf(fmod(t, 2.4) / 1.0, 0.0, 1.0)   # the phone turns, waits, turns again
	draw_set_transform(c, ang, Vector2(1.6, 1.6))
	draw_style_box(sbox(Color(0.1, 0.1, 0.25, 0.9), Color(0.75, 0.65, 1.0), 4, 22), Rect2(-70, -120, 140, 240))
	draw_circle(Vector2(0, 98), 8, Color(0.75, 0.65, 1.0))
	draw_set_transform(Vector2.ZERO)
	txt("Turn your phone sideways", Vector2(s.x * 0.5, c.y + 290), 72, 7)
	txt("SnapGap plays in landscape", Vector2(s.x * 0.5, c.y + 380), 44, 5, SOFT, "c", false)


func draw_loading() -> void:
	var s: Vector2 = get_viewport_rect().size
	if tex.has("bg_loading"):
		var cr = cover(tex["bg_loading"])
		draw_texture_rect(tex["bg_loading"], cr, false)
		var k = cr.size.x / tex["bg_loading"].get_size().x
		var t = float(Time.get_ticks_msec()) / 1000.0
		var spots = [Vector2(770, 330), Vector2(1080, 300), Vector2(700, 520), Vector2(1110, 560), Vector2(860, 250),
			Vector2(1010, 440), Vector2(760, 620), Vector2(1150, 420), Vector2(930, 640), Vector2(680, 420)]
		for i in spots.size():
			var a = clampf(sin(t * 2.4 + i * 1.7) * 1.4 - 0.2, 0.0, 1.0)
			sparkle(cr.position + spots[i] * k, 7.0 + (i % 3) * 3.0, a)
	else:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.04, 0.15))
	var p = clampf(m.loading_t / Tuning.LOADING_S, 0.0, 1.0)
	p = 1.0 - pow(1.0 - p, 2.0)
	var bar = Rect2(s.x * 0.5 - 180, s.y - 70, 360, 8)
	draw_style_box(sbox(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0), 0, 4), bar)
	if p > 0.02:
		draw_style_box(sbox(SKY.lerp(VIOLET, 0.3), Color(0, 0, 0, 0), 0, 4), Rect2(bar.position, Vector2(bar.size.x * p, bar.size.y)))
		draw_circle(Vector2(bar.position.x + bar.size.x * p, bar.get_center().y), 7, Color(0.8, 0.92, 1.0, 0.55))
	txt("Loading the galaxy  %d%%" % int(p * 100), Vector2(s.x * 0.5, s.y - 40), 19, 5, SOFT)


func top_chips(y: float) -> void:
	var s: Vector2 = get_viewport_rect().size
	chip(Rect2(s.x - 356, y, 150, 46))
	crystal(Vector2(s.x - 326, y + 23), 24)
	txt(str(m.items), Vector2(s.x - 228, y + 23), 23, 6, Color.WHITE, "r")
	chip(Rect2(s.x - 194, y, 170, 46))
	# D112: coins count up when they go up (an ad, a reward); spending shows at once
	var shown = _roll_coins()
	var pop = clampf(coin_pop, 0.0, 1.0)
	coin(Vector2(s.x - 166, y + 23), 28 * (1.0 + 0.25 * pop))
	txt(_num(int(shown)), Vector2(s.x - 46, y + 23), int(23 * (1.0 + 0.18 * pop)), 6, Color.WHITE.lerp(GOLD, pop), "r")
	if coin_gain_t > 0.0:
		var a = clampf(coin_gain_t, 0.0, 1.0)
		txt("+%s" % _num(coin_gain), Vector2(s.x - 109, y + 70 - (1.4 - coin_gain_t) * 30.0), 22, 6, Color(GOLD.r, GOLD.g, GOLD.b, a))


var coin_shown = -1.0               # D112: the coin number on screen (counts up to the real one)
var coin_pop = 0.0
var coin_gain = 0
var coin_gain_t = 0.0
var coin_last_ms = 0
var go_shown = 0.0                  # D112: the game-over card's coin number (counts up)


func _roll_coins() -> float:
	var now = Time.get_ticks_msec()
	var dt = clampf(float(now - coin_last_ms) / 1000.0, 0.0, 0.1) if coin_last_ms > 0 else 0.0
	coin_last_ms = now
	var real = float(m.coins_total)
	if coin_shown < 0.0 or real < coin_shown:
		coin_shown = real                    # first time, or coins spent: no counting
	elif real > coin_shown:
		if coin_pop <= 0.0:
			coin_gain = int(real - coin_shown)
			coin_gain_t = 1.4
		coin_shown = minf(real, coin_shown + maxf((real - coin_shown) * dt * 3.0, dt * 60.0))
		coin_pop = 1.0
	coin_pop = maxf(coin_pop - dt * 2.5, 0.0) if coin_shown >= real else coin_pop
	coin_gain_t = maxf(coin_gain_t - dt, 0.0)
	return coin_shown


func draw_home() -> void:
	var s: Vector2 = get_viewport_rect().size
	var t = float(Time.get_ticks_msec()) / 1000.0
	if tex.has("bg_home"):
		var cr = cover(tex["bg_home"])
		draw_texture_rect(tex["bg_home"], cr, false)
		var k = cr.size.x / tex["bg_home"].get_size().x
		var foot = cr.position + Vector2(235, 493) * k
		var g = form_tex("stand", m.skin)
		if g == null:
			g = gappi_tex(m.skin)
		draw_set_transform(foot + Vector2(0, -4), 0.0, Vector2(1.0, 0.2))   # soft shadow under the feet
		draw_circle(Vector2.ZERO, 70.0 * k, Color(0.02, 0.04, 0.12, 0.28))
		draw_circle(Vector2.ZERO, 48.0 * k, Color(0.02, 0.04, 0.12, 0.22))
		draw_set_transform(Vector2.ZERO)
		if g != null:
			var h = 320.0 * k * (1.0 + 0.012 * sin(t * 2.2))
			var w = h * g.get_size().x / g.get_size().y * (1.0 - 0.006 * sin(t * 2.2))
			draw_texture_rect(g, Rect2(foot.x - w * 0.5, foot.y - h, w, h), false)
	var hx: float = m.home_x()
	if tex.has("logo"):
		var lg: Texture2D = tex["logo"]
		var lh = 136.0
		var lw = lh * lg.get_size().x / lg.get_size().y
		draw_texture_rect(lg, Rect2(hx - lw * 0.5, 90 + 4.0 * sin(t * 1.4), lw, lh), false)
	# PLAY: gradient circle with a breathing glow
	var pr = btn("play")
	var pc = pr.get_center()
	var pulse = 0.5 + 0.5 * sin(t * 3.0)
	# D101 owner: the glass ring with gems (as before), no play symbol, sharper
	var gt = tex.get("btn_play_glass")
	if gt != null:
		var gs2 = pr.size.x * 1.18 * 124.0 / 98.0 * (1.0 + 0.02 * pulse)
		draw_texture_rect(gt, Rect2(pc - Vector2(gs2, gs2) * 0.5, Vector2(gs2, gs2)), false)
	else:
		round_btn(pr, "", true)
	txt("PLAY", pc + Vector2(0, 2), 46, 7)
	# D99: challenges (the owner's scroll badge) with today's count
	var cr = btn("challenges")
	var ct = badge_tex("challenges")
	if ct != null:
		var cs = cr.size.x * 1.12
		draw_texture_rect(ct, Rect2(cr.get_center() - Vector2(cs, cs) * 0.5, Vector2(cs, cs)), false, Color(0.78, 0.76, 0.86))   # D100: softer, fits home
	var done = 0
	for c in m.prog.challenges:
		if c["done"]:
			done += 1
	var tag = Rect2(cr.get_center().x - 30, cr.end.y - 4, 60, 26)   # D112: sized like the bottom buttons
	draw_style_box(sbox(Color(0.07, 0.08, 0.22, 0.85), Color(1.0, 0.86, 0.5, 0.7), 1, 13), tag)
	txt("%d / %d" % [done, m.prog.challenges.size()] if m.prog.challenges.size() > 0 else "Today", tag.get_center(), 15, 6, GOLD, "c", false)
	# top: best (left), crystals + coins (right)
	chip(Rect2(24, 20, 236, 46))
	txt("BEST", Vector2(48, 43), 16, 6, SOFT, "l")
	txt("%s m" % _num(int(m.best_m)), Vector2(98, 43), 23, 6, Color.WHITE, "l")
	top_chips(20)
	# D112 owner: a simple line under the coins: "+50 Coins  Watch Ad" (no box, no count; gone after 5)
	var ha = btn("home_ad")
	if ha.size.x > 0.0:
		var hy = ha.get_center().y
		var glow = 0.75 + 0.25 * sin(t * 3.0)
		coin(Vector2(ha.position.x + 16, hy), 22)
		txt("+%d Coins" % Tuning.HOME_AD_COINS, Vector2(ha.position.x + 34, hy), 20, 6, GOLD, "l", false)
		icon("play", Vector2(ha.end.x - 104, hy), 20, Color(1, 1, 1, glow))
		txt("Watch Ad", Vector2(ha.end.x, hy), 18, 5, Color(1, 1, 1, glow), "r", false)
		draw_line(Vector2(ha.end.x - 90, hy + 13), Vector2(ha.end.x, hy + 13), Color(1, 1, 1, 0.35 * glow), 1.5)
	# nav bar
	panel(Rect2(hx - 250, s.y - 156, 500, 136), 30, true)
	for id in ["shop", "skins", "settings", "trophies"]:
		var r = btn(id)
		round_btn(r, {"shop": "bag", "skins": "bunny", "settings": "gear", "trophies": "trophy"}[id])
		txt({"shop": "Shop", "skins": "Gappi", "settings": "Settings", "trophies": "Trophies"}[id], Vector2(r.get_center().x, r.end.y + 17), 17, 5, SOFT, "c", false)
	if m.show_debug:
		for li in m.batch_report.size():
			txt(m.batch_report[li], Vector2(s.x * 0.5, 84 + li * 22), 16, 5, Color(0.6, 1.0, 0.8))


func draw_pause() -> void:
	var pr: Rect2 = m.pause_panel()
	panel(pr, 32)
	txt("Paused", Vector2(pr.get_center().x, pr.position.y + 58), 40, 7)
	pill(btn("resume"), "primary", "Resume", 28, "play")
	pill(btn("restart"), "glass", "Restart", 26, "replay")
	pill(btn("home"), "glass", "Home", 26, "home")
	round_btn(btn("pause_settings"), "gear", false, 0.48)


func draw_game_over() -> void:
	## Owner's card (2026-12-09): "Game Over" inside the card; a ribbon / plate line under the title;
	## a bubble line (Gappi talking) between the numbers and Play Again
	if m.dead_t < 0.6 or m.tutorial:
		return
	var s: Vector2 = get_viewport_rect().size
	var dp: Rect2 = m.dead_panel()
	panel(dp, 34)
	var gl: Dictionary = m.go_line
	var lay: Dictionary = m.go_layout()
	var top_box: bool = lay["top_box"]
	txt("Game Over", Vector2(s.x * 0.5, dp.position.y + 52), 42, 7)
	var lx = dp.position.x + 56
	var vx = dp.position.x + 400
	if m.new_best_run:
		draw_style_box(sbox(Color(1.0, 0.8, 0.35, 0.16), Color(1.0, 0.86, 0.5, 0.6), 1, 15), Rect2(lx - 6, dp.position.y + 36, 140, 32))
		txt("NEW BEST", Vector2(lx + 64, dp.position.y + 52), 18, 6, GOLD, "c", false)
	# D112: the run's coins count up on the card (and again after x2 Coins)
	if m.dead_t < 0.7 or go_shown > m.coins_run:
		go_shown = 0.0
	var gdt = get_process_delta_time()
	go_shown = minf(float(m.coins_run), go_shown + maxf((m.coins_run - go_shown) * gdt * 3.0, gdt * 80.0))
	var counting = go_shown < m.coins_run
	var rows = [["Distance", "%s m" % _num(int(m.run_m()))], ["Best distance", "%s m" % _num(int(m.best_m))],
		["Coins", "+%d" % int(go_shown)], ["Crystals", "+%d" % m.items_run]]
	var y0: float = lay["y0"]
	for i in rows.size():
		var y = y0 + i * 48
		txt(rows[i][0], Vector2(lx, y), 26, 5, SOFT, "l", false)
		txt(rows[i][1], Vector2(vx, y), 28, 7, GOLD, "r")
	coin(Vector2(vx - 112, y0 + 96), 28 * (1.2 if counting else 1.0))
	crystal(Vector2(vx - 104, y0 + 144), 24)
	var dzt = form_tex("dizzy", m.skin)
	var stand_pic := false
	if dzt == null:
		# owner: a Gappi skin shows its own clean store / home picture (only plain Gappi has a dizzy picture)
		if m.skin != "normal" and tex.has("dizzy_" + m.skin):
			dzt = tex["dizzy_" + m.skin]                  # D134: the dizzy picture painted in the skin's colours
		elif m.skin != "normal" and tex.has("stand_" + m.skin):
			dzt = tex["stand_" + m.skin]
			stand_pic = true
		else:
			dzt = tex.get("dizzy")
	if dzt != null:
		var h = 205.0 if stand_pic else 190.0
		var dt: Texture2D = card_sharp(dzt, h * 1.5)          # D137: shrunk sharp (like home), not blurred
		var w = h * dt.get_size().x / dt.get_size().y
		var gx = dp.end.x - 190
		var top = y0 - (22 if stand_pic else 16)
		var head = Vector2(gx, top + (40 if stand_pic else 14))
		var t = float(Time.get_ticks_msec()) / 1000.0
		var stars = []
		for i in 5:
			var ang = t * 2.2 + i * TAU / 5.0
			stars.append([ang, head + Vector2(cos(ang) * 80, sin(ang) * 18)])
		for st in stars:
			if sin(st[0]) < 0.0:
				star5(st[1], 10, Color(1.0, 0.85, 0.35, 0.8))
		draw_texture_rect(dt, Rect2(gx - w * 0.5, top, w, h), false)
		for st in stars:
			if sin(st[0]) >= 0.0:
				star5(st[1], 12, Color(1.0, 0.88, 0.4))
	# A6: the exact facts of the crash, small, under the numbers
	var ih: float = lay["info_h"]
	if ih > 0.0:
		txt(m.death_info, Vector2(s.x * 0.5, y0 + 172), 20, 6, Color(1.0, 0.62, 0.55), "c", false)
	if not gl.is_empty():
		if top_box:
			draw_go_line(Vector2(s.x * 0.5, dp.position.y + 126), 540.0, 100.0)   # D136: inside the frame
		else:
			draw_go_line(Vector2(s.x * 0.5 - 10, y0 + 144 + 74 + ih), 560.0, 92.0)
	pill(btn("play_again"), "primary", "Play Again", 34, "replay")
	# step 1: instant retry: a tap anywhere outside the card runs again (Space / R on PC)
	var pul = 0.55 + 0.35 * sin(float(Time.get_ticks_msec()) / 260.0)
	txt("Tap anywhere to run again" if not OS.has_feature("pc") else "Tap anywhere or press Space to run again", Vector2(s.x * 0.5, minf(dp.end.y + 26, s.y - 16)), 20, 5, Color(1, 1, 1, pul), "c", false)
	var sl = btn("second_life")
	if sl.size.x > 0.0:
		# D110: 1st: Extra Life; 2nd / 3rd: Extra Life + coins (D112: the number of ads is not shown)
		var lv: Dictionary = Tuning.EXTRA_LIVES[m.lives_used]
		if int(lv["bonus"]) > 0:
			pill(sl, "glass", "", 20)
			txt("Extra Life  +%d" % int(lv["bonus"]), sl.get_center() + Vector2(-14, 0), 20, 6)
			coin(sl.get_center() + Vector2(98, 0), 24)
		else:
			pill(sl, "glass", "Extra Life", 20, "play")
		if m.lives_used == Tuning.EXTRA_LIVES.size() - 1:
			txt("last chance", Vector2(sl.get_center().x, sl.position.y - 16), 15, 5, SOFT, "c", false)
	var dc = btn("double_coins")
	if dc.size.x > 0.0:
		pill(dc, "glass", "", 20)
		coin(dc.get_center() + Vector2(-38, 0), 26)
		txt("x2 Coins", dc.get_center() + Vector2(16, 0), 20, 6)
	icon("home", btn("dead_home").get_center(), 66)
	# D131: share button (round, three dots joined = the usual "share" sign)
	var shb = btn("share")
	if shb.size.x > 0.0:
		var k2 = kit.get("round")
		if k2 != null:
			draw_texture_rect(k2, Rect2(shb.get_center() - Vector2(33, 33), Vector2(66, 66)), false)
		else:
			draw_circle(shb.get_center(), 36, Color(0.1, 0.1, 0.3, 0.9))
		var c0 = shb.get_center()
		var pa = c0 + Vector2(-11, 0)
		var pb = c0 + Vector2(10, -11)
		var pc = c0 + Vector2(10, 11)
		draw_line(pa, pb, Color.WHITE, 3.0, true)
		draw_line(pa, pc, Color.WHITE, 3.0, true)
		for q in [pa, pb, pc]:
			draw_circle(q, 6.0, Color.WHITE)


func slice5(t: Texture2D, r: Rect2) -> void:
	## step 5: draw a box picture at any width without bending its ornaments: the two ends and the
	## middle ornament keep their shape (scaled to the height), the plain parts between them stretch
	var ts := t.get_size()
	var k := r.size.y / ts.y
	var fx := [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
	var fixed_w := ts.x * 0.6 * k
	var stretch_w := maxf((r.size.x - fixed_w) * 0.5, 0.0)
	var x := r.position.x
	for i in 5:
		var src := Rect2(ts.x * fx[i], 0, ts.x * (fx[i + 1] - fx[i]), ts.y)
		var w := src.size.x * k if i % 2 == 0 else stretch_w
		draw_texture_rect_region(t, Rect2(x, r.position.y, w, r.size.y), src)
		x += w


func draw_go_line(c: Vector2, bw: float, bh: float) -> void:
	## the line in the owner's box. Each game over picks one of 3 entrances at random (fx):
	## 0 pop (grows past full size, settles), 1 slam (drops in, bounces, a little shake),
	## 2 slide (slides in from the left with a wobble). The words type in fast.
	var gl: Dictionary = m.go_line
	var t: float = m.dead_t - 0.65
	if t < 0.0:
		return
	var k := clampf(t / 0.32, 0.0, 1.0)
	var off := Vector2.ZERO
	var rot := 0.0
	var sc := 1.0
	match int(gl.get("fx", 0)):
		0:
			sc = ease(k, 0.35) * (1.0 + 0.16 * sin(k * PI))
		1:
			var b := 1.0 - k
			off.y = -150.0 * b * b + (sin(k * PI * 3.0) * 10.0 * (1.0 - k) if k > 0.5 else 0.0)
			if t > 0.32 and t < 0.5:
				off.x = sin(t * 90.0) * 5.0 * (0.5 - t) / 0.18
		2:
			off.x = -(1.0 - ease(k, 0.3)) * (bw + 200.0)
			rot = sin(t * 14.0) * 0.06 * clampf(1.0 - t / 0.6, 0.0, 1.0)
	draw_set_transform(c + off, rot, Vector2(sc, sc))
	var tx = tex.get("line_" + String(gl["box"]))
	if tx != null:
		slice5(tx, Rect2(-bw * 0.5, -bh * 0.5, bw, bh))
	var col := Color(1.0, 0.45, 0.42) if gl["col"] == "red" else (Color(1.0, 0.86, 0.5) if gl["col"] == "gold" else Color.WHITE)
	var ribbon: bool = gl["box"] == "ribbon"
	if ribbon:
		col = Color(0.36, 0.17, 0.04)                 # dark text on the gold ribbon
	# owner: the line must SPEAK, not sit in a box: the words land one by one, each with a voice blip
	# (deep for anger, bright for respect); CAPITAL words are bigger and shake; a red line ends with a
	# heavy thump and the box shakes; a gold line ends with a shine; the bubble breathes like Gappi talking
	var full: String = gl["text"]
	var tw := bw * (0.64 if ribbon else 0.8)
	var fs := 34
	while fs > 12 and text_w(full, fs, 7) > tw * 0.92:
		fs -= 1
	var words: PackedStringArray = full.split(" ")
	var step := 0.11
	var t0 := 0.14
	var shown := 0
	for i in words.size():
		if t >= t0 + i * step:
			shown = i + 1
	var red: bool = gl["col"] == "red"
	var gold: bool = gl["col"] == "gold"
	if shown > int(gl.get("said", 0)):
		gl["said"] = shown
		m.play("ui_tap", (0.62 if red else (1.4 if gold else 1.0)) + randf() * 0.08, 2.0)
		if shown == words.size():
			gl["end_t"] = t
			if red:
				m.play("snap", 0.7, -2.0)
				m.haptic(12)
			elif gold:
				m.play("crystal" if m.sfx.has("crystal") else "bullseye")
			else:
				m.play("pass", 0.9, -4.0)
	var end_t: float = float(gl.get("end_t", -1.0))
	var after := t - end_t if end_t >= 0.0 else -1.0
	if red and after >= 0.0 and after < 0.22:
		draw_set_transform(c + off + Vector2(sin(after * 80.0) * 7.0 * (1.0 - after / 0.22), 0), rot, Vector2(sc, sc))
		if tx != null:
			slice5(tx, Rect2(-bw * 0.5, -bh * 0.5, bw, bh))
	elif gl["box"] == "bubble" and k >= 1.0:
		var br := 1.0 + 0.015 * sin(t * 5.0)
		draw_set_transform(c + off, rot, Vector2(br, br))
		if tx != null:
			slice5(tx, Rect2(-bw * 0.5, -bh * 0.5, bw, bh))
	# word sizes (CAPS words 12% bigger)
	var caps := []
	var widths := []
	var total := 0.0
	var space := text_w(" ", fs, 7)
	for w in words:
		var is_caps := w.length() > 1 and w == w.to_upper() and w != w.to_lower()
		caps.append(is_caps)
		var ww := text_w(w, int(fs * (1.12 if is_caps else 1.0)), 7)
		widths.append(ww)
		total += ww
	total += space * float(words.size() - 1)
	var x := -total * 0.5
	var y := -3.0 if ribbon else 0.0
	var now := float(Time.get_ticks_msec()) / 1000.0
	for i in words.size():
		if i < shown:
			var age := t - (t0 + i * step)
			var punch := 1.0 + 0.3 * clampf(1.0 - age / 0.12, 0.0, 1.0)
			var size := int(fs * (1.12 if caps[i] else 1.0) * punch)
			var jit := Vector2.ZERO
			if caps[i] and red:
				jit = Vector2(sin(now * 47.0 + i) * 1.6, cos(now * 39.0 + i) * 1.2)
			var wc := col
			if caps[i] and not ribbon:
				wc = col.lightened(0.2)
			txt(words[i], Vector2(x + widths[i] * 0.5, y) + jit, size, 7, wc, "c", not ribbon)
		x += widths[i] + space
	if gold and after >= 0.0:
		# a shine: two twinkling stars at the ribbon's ends
		for q in 2:
			var tw2 := 0.5 + 0.5 * sin(now * 6.0 + q * 2.0)
			star5(Vector2((-1.0 if q == 0 else 1.0) * bw * 0.36, -bh * 0.32), 7.0 + 5.0 * tw2, Color(1, 1, 0.85, 0.5 + 0.5 * tw2))
	draw_set_transform(Vector2.ZERO)


func draw_unlock() -> void:
	## D96: first time 5 crystals: the new skin, with Use / Play again (D129: on home: Use / Continue)
	if m.state == "dead" and m.dead_t < 0.6:
		return
	var s: Vector2 = get_viewport_rect().size
	var c = s * 0.5
	var r = Rect2(c.x - 300, c.y - 250, 600, 500)
	var t = float(Time.get_ticks_msec()) / 1000.0
	panel(r, 36)
	txt("NEW SKIN UNLOCKED", Vector2(c.x, r.position.y + 50), 22, 6, GOLD, "c", false)
	var d = m.skin_def(m.unlock_pending)
	txt("%s Gappi" % d.get("name", ""), Vector2(c.x, r.position.y + 92), 40, 7)
	for i in 4:
		draw_circle(Vector2(c.x, c.y + 20), 120 - i * 22, Color(1.0, 0.8, 0.4, 0.05))
	var g = gappi_tex(m.unlock_pending)
	if g != null:
		var h = 250.0 * (1.0 + 0.015 * sin(t * 2.5))
		var w = h * g.get_size().x / g.get_size().y
		draw_texture_rect(g, Rect2(c.x - w * 0.5, c.y + 130 - h, w, h), false)
	for i in 8:
		var ang = t * 0.8 + i * TAU / 8.0
		sparkle(Vector2(c.x, c.y + 10) + Vector2(cos(ang) * 175, sin(ang) * 120), 8.0 + (i % 3) * 3.0, clampf(sin(t * 3.0 + i) * 1.3, 0.0, 1.0))
	pill(btn("unlock_use"), "primary", "Use", 28, "check")
	if m.state == "ready":
		pill(btn("unlock_ok"), "glass", "Continue", 24)
	else:
		pill(btn("unlock_play"), "glass", "Play Again", 24, "replay")


func settings_icon(id: String) -> String:
	return {"set_sound": "sound", "set_music": "music", "set_vib": "vibrate", "set_tough": "trophy", "set_controls": "controls",
		"set_zone": "gap", "set_layout": "move", "set_tutorial": "replay", "set_debug": "code", "set_lang": "globe", "set_privacy": "lock", "set_policy": "lock", "set_terms": "check"}.get(id, "")


func draw_settings() -> void:
	var s: Vector2 = get_viewport_rect().size
	if m.settings_back == "ready" and tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	var sp: Rect2 = m.settings_panel()
	panel(sp, 34, m.settings_back == "ready")
	txt("Settings", Vector2(sp.get_center().x, sp.position.y + 48), 36, 7)
	round_btn(btn("settings_close"), "close", false, 0.4)
	var first = true
	for b in m.ui_buttons():
		var id: String = b["id"]
		if not id.begins_with("set_"):
			continue
		var r: Rect2 = b["rect"]
		if not first:
			draw_line(Vector2(r.position.x + 52, r.position.y), Vector2(r.end.x, r.position.y), Color(1, 1, 1, 0.1), 1)
		first = false
		icon(settings_icon(id), Vector2(r.position.x + 22, r.get_center().y), 46)
		txt(b["label"], Vector2(r.position.x + 52, r.get_center().y), 24, 5, Color.WHITE, "l", false)
		var vx = r.end.x - 12
		match id:
			"set_sound":
				switch_at(r, m.sound_on)
			"set_vib":
				switch_at(r, m.vib_on)
			"set_tough":
				switch_at(r, m.tough_talk)
			"set_debug":
				switch_at(r, m.show_debug)
			"set_music":
				var sl: Rect2 = m.music_slider(r)
				draw_style_box(sbox(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0), 0, 6), Rect2(sl.position.x, sl.get_center().y - 3, sl.size.x, 6))
				draw_style_box(sbox(SKY.lerp(VIOLET, 0.35), Color(0, 0, 0, 0), 0, 6), Rect2(sl.position.x, sl.get_center().y - 3, maxf(sl.size.x * m.music_vol, 6.0), 6))
				var kx = sl.position.x + sl.size.x * m.music_vol
				draw_circle(Vector2(kx, sl.get_center().y + 2), 13, Color(0, 0, 0.12, 0.3))
				draw_circle(Vector2(kx, sl.get_center().y), 12, Color.WHITE)
			"set_controls":
				_value(vx, r, "Split screen" if m.control_mode == "split" else "Two buttons")
			"set_zone":
				_value(vx, r, "%d%%" % int(round(m.dead_zone * 100)))
			"set_layout":
				_value(vx, r, "Open")
			"set_tutorial":
				_value(vx, r, "Replay")
			"set_lang":
				_value(vx, r, "English")
			"set_privacy", "set_policy", "set_terms":
				_value(vx, r, "Open")
	if m.settings_back == "ready":
		txt("Left thumb: jump (hold = higher)    Right thumb: hole", Vector2(s.x * 0.5, sp.end.y + 24), 17, 5, SOFT, "c", false)


func _value(vx: float, r: Rect2, s: String) -> void:
	## a value you change by tapping the row: text + a small chevron
	var cy = r.get_center().y
	draw_polyline(PackedVector2Array([Vector2(vx - 8, cy - 7), Vector2(vx, cy), Vector2(vx - 8, cy + 7)]), SOFT, 2.5, true)
	txt(s, Vector2(vx - 20, cy), 21, 5, SOFT, "r", false)


func draw_gappi() -> void:
	## D96 / D98: one page. Left: the chosen skin big + one action. Right: evolution (tap an unlocked
	## form to play with it; locks show what is left) and the skins (tap one to see it big).
	var t = float(Time.get_ticks_msec()) / 1000.0
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	round_btn(btn("back"), "back")
	txt("Gappi", Vector2(110, 50), 36, 7, Color.WHITE, "l")
	top_chips(26)
	var gp: Rect2 = m.gappi_panel()
	var sel: String = m.skin_sel
	var d = m.skin_def(sel)
	var acc: Color = d.get("accent", Color.WHITE)
	var owned: bool = m.skin_owned(sel)
	# --- left ---
	var foot = Vector2(gp.position.x * 0.5, 500)
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 150, Color(acc.r, acc.g, acc.b, 0.14))
	draw_circle(Vector2.ZERO, 95, Color(acc.r, acc.g, acc.b, 0.16))
	draw_set_transform(Vector2.ZERO)
	var g = form_tex("stand", sel)
	if g == null:
		g = gappi_tex(sel)
	if g != null:
		var h = 340.0 * (1.0 + 0.01 * sin(t * 2.2))
		var w = h * g.get_size().x / g.get_size().y
		draw_texture_rect(g, Rect2(foot.x - w * 0.5, foot.y + 18 - h, w, h), false, Color.WHITE if owned else Color(0.45, 0.45, 0.58))
		if not owned:
			icon("lock", Vector2(foot.x, foot.y - 160), 76)
	var nm0 := String(d.get("name", ""))
	var shown_form: int = m.skin_form(sel)
	if shown_form == 0 and m.gappi_form() > 0 and form_tex("stand", sel) != null:
		shown_form = m.gappi_form()
		nm0 = String(Tuning.FORMS[shown_form]["name"]).capitalize()      # D136: the picture is the form
	txt(nm0, Vector2(foot.x, 556), 34, 7)
	var fb2 := int(Tuning.FORM_BONUS_CELLS.get(shown_form, 0))
	if fb2 > 0:
		# D136: the evolution advantage as a small gold pill under the name
		var pr = Rect2(foot.x - 140, 578, 280, 30)
		draw_style_box(sbox(Color(0.16, 0.1, 0.03, 0.92), GOLD, 2, 15), pr)
		for c in fb2:
			gold_cell(Rect2(pr.position.x + 16 + c * 24, pr.position.y + 9, 20, 12))
		txt("bonus on power-ups", Vector2(pr.position.x + 24 + fb2 * 24, pr.get_center().y), 18, 5, Color(1.0, 0.93, 0.75), "l", false)
	var ar = btn("skin_action")
	var sf = m.skin_form(sel)
	if not m.form_unlocked(sf):
		# D130: a locked form / its skins can be looked at; the button says what is needed
		pill(ar, "dark", "", 22)
		crystal(ar.get_center() + Vector2(-70, 0), 22)
		txt("%d / %d to unlock" % [mini(m.crystals_ever, int(Tuning.FORMS[sf]["items"])), int(Tuning.FORMS[sf]["items"])], ar.get_center() + Vector2(14, 0), 21, 6)
	elif m.current_skin() == sel:
		pill(ar, "dark", "Equipped", 24)
	elif owned:
		pill(ar, "primary", "Use", 26)
	elif d.has("crystals"):
		var cp = int(d["crystals"])
		pill(ar, "primary" if m.items >= cp else "dark", "", 26)
		crystal(ar.get_center() + Vector2(-44, 0), 26)
		txt(str(cp), ar.get_center() + Vector2(14, 0), 26, 7)
	elif d.has("coins"):
		pill(ar, "primary", "", 26)
		coin(ar.get_center() + Vector2(-50, 0), 30)
		txt(_num(int(d["coins"])), ar.get_center() + Vector2(14, 0), 26, 7)
	else:
		pill(ar, "dark", "", 24)
		crystal(ar.get_center() + Vector2(-44, 0), 24)
		txt("%d / %d" % [mini(m.crystals_ever, int(d.get("unlock", 0))), int(d.get("unlock", 0))], ar.get_center() + Vector2(14, 0), 24, 6)
	# --- right ---
	panel(gp, 32, true)
	txt("EVOLUTION", Vector2(gp.position.x + 40, gp.position.y + 40), 16, 6, SOFT, "l", false)
	var forms = Tuning.FORMS
	var n = forms.size()
	var x0 = gp.position.x + 120
	var x1 = gp.end.x - 120
	var by = gp.position.y + 120
	# progress bar (owner's kit) under the three forms
	progress_bar(Rect2(x0, by - 14, x1 - x0, 28), _evo_fill(x0, x1))
	var cur: int = m.gappi_form()
	for i in n:
		var r = btn("form_%d" % i)
		var got: bool = m.form_unlocked(i)
		var gx = r.get_center()
		if i == cur:
			draw_circle(gx, 56, Color(1.0, 0.85, 0.5, 0.18))
		round_btn(r, "", got)
		if got:
			for k in i + 1:
				crystal(gx + Vector2((k - i * 0.5) * 16.0, 0), 24)
		else:
			icon("lock", gx, 62)
		txt(String(forms[i]["name"]).capitalize(), Vector2(gx.x, gx.y + 64), 21, 6, Color.WHITE if got else SOFT, "c", false)
		var sub = "playing" if i == cur else ("tap to play" if got else "%d crystals" % int(forms[i]["items"]))
		if not got and Tuning.FORM_COINS.has(i):
			sub = "%d crystals or %s coins" % [int(forms[i]["items"]), _num(int(Tuning.FORM_COINS[i]))]
		txt(sub, Vector2(gx.x, gx.y + 88), 15, 5, GOLD if i == cur else SOFT, "c", false)
		var fb := int(Tuning.FORM_BONUS_CELLS.get(i, 0))
		if fb > 0:
			# D136: the evolution advantage under the form (gold cells, never seconds)
			var w0 = fb * 17.0 + 26.0
			for c in fb:
				gold_cell(Rect2(gx.x - w0 * 0.5 + c * 17.0, gx.y + 101, 14, 9))
			txt("+%d" % fb, Vector2(gx.x - w0 * 0.5 + fb * 17.0 + 4, gx.y + 106), 14, 5, GOLD, "l", false)
	txt("SKINS", Vector2(gp.position.x + 40, gp.position.y + 236), 16, 6, SOFT, "l", false)
	for sd in m.skin_list():
		var id: String = sd["id"]
		var r = btn("skin_" + id)
		var a: Color = sd["accent"]
		var own: bool = m.skin_owned(id)
		var chosen = sel == id
		draw_style_box(sbox(Color(1, 1, 1, 0.07 if chosen else 0.03), Color(a.r, a.g, a.b, 0.95) if chosen else Color(1, 1, 1, 0.14), 2 if chosen else 1, 18), r)
		var gt = gappi_tex(id)
		if gt != null:
			var ts = gt.get_size()
			var src = Rect2(0, 0, ts.x, ts.y * 0.62)
			var ck = r.size.y / 130.0            # D135: compact cards when there are 7+ skins
			var h = 96.0 * ck
			var w = h * src.size.x / src.size.y
			if w > 88.0 * ck:                # D112: wide pictures (Gapster) are cut to the middle, not squeezed
				var cut = src.size.x * (1.0 - 88.0 * ck / w)
				src = Rect2(cut * 0.5, 0, src.size.x - cut, src.size.y)
				w = 88.0 * ck
			draw_texture_rect_region(gt, Rect2(r.position.x + 14, r.position.y + 14 * ck, w, h), src, Color.WHITE if own else Color(0.42, 0.42, 0.55))
			if not own:
				icon("lock", Vector2(r.position.x + 14 + w * 0.5, r.position.y + 62 * ck), 44 * ck)
		var ck2 = r.size.y / 130.0
		var tx = r.position.x + (108 if ck2 > 0.95 else 98)
		txt(String(sd["name"]), Vector2(tx, r.position.y + 40 * ck2), 22 if ck2 > 0.95 else 20, 6, Color.WHITE, "l", false)
		var ly = r.position.y + 76 * ck2
		if m.current_skin() == id:
			icon("check", Vector2(tx + 12, ly), 26)
			txt("On", Vector2(tx + 32, ly), 17, 5, Color(0.6, 0.95, 0.75), "l", false)
		elif own:
			txt("Owned", Vector2(tx, ly), 17, 5, SOFT, "l", false)
		elif sd.has("coins"):
			coin(Vector2(tx + 11, ly), 22)
			txt(_num(int(sd["coins"])), Vector2(tx + 28, ly), 18, 6, GOLD, "l", false)
		else:
			crystal(Vector2(tx + 10, ly), 18)
			txt("%d" % int(sd.get("crystals", sd.get("unlock", 0))), Vector2(tx + 26, ly), 18, 6, Color.WHITE, "l", false)


var _sharp := {}


func card_sharp(t: Texture2D, target_h: float) -> Texture2D:
	## D137 owner: a big picture drawn small looks soft (the game blends its smaller copies). Make one
	## copy at about the size it is shown (Lanczos, sharp), once, and draw that instead.
	var key := "%d_%d" % [t.get_rid().get_id(), int(target_h)]
	if _sharp.has(key):
		return _sharp[key]
	var img := t.get_image()
	if img == null:
		return t
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	var sc := target_h / float(img.get_height())
	if sc >= 0.8:
		_sharp[key] = t
		return t
	img.resize(maxi(1, int(round(img.get_width() * sc))), maxi(1, int(round(target_h))), Image.INTERPOLATE_LANCZOS)
	var out := ImageTexture.create_from_image(img)
	_sharp[key] = out
	return out


func gold_cell(r: Rect2) -> void:
	## D136: one gold cell (the evolution bonus): a soft glow, a gold body, a light line on top
	draw_style_box(sbox(Color(1.0, 0.78, 0.3, 0.25), Color(0, 0, 0, 0), 0, 6), r.grow(3))
	draw_style_box(sbox(Color(0.98, 0.74, 0.22), Color(1.0, 0.94, 0.72), 1, 4), r)
	draw_line(r.position + Vector2(4, 3), Vector2(r.end.x - 5, r.position.y + 3), Color(1.0, 1.0, 0.85, 0.75), 2.0)


func _evo_fill(x0: float, x1: float) -> float:
	## how far along the evolution bar you are (0..1, with the forms evenly spaced)
	var forms = Tuning.FORMS
	var segs = forms.size() - 1
	var f = 0.0
	for i in segs:
		var a0 = int(forms[i]["items"])
		var a1 = int(forms[i + 1]["items"])
		f += clampf(float(m.crystals_ever - a0) / float(maxi(a1 - a0, 1)), 0.0, 1.0)
	return f / segs


func progress_bar(r: Rect2, frac: float) -> void:
	## D98: the owner's bar (gold ends), filled with the sky -> violet glow
	var t = kit.get("bar")
	var inner = Rect2(r.position.x + r.size.y * 0.9, r.position.y + r.size.y * 0.3, r.size.x - r.size.y * 1.8, r.size.y * 0.4)
	if t != null:
		var ts = t.get_size()
		var k = r.size.y / ts.y
		var cap = 62.0
		draw_texture_rect_region(t, Rect2(r.position.x, r.position.y, cap * k, r.size.y), Rect2(0, 0, cap, ts.y))
		draw_texture_rect_region(t, Rect2(r.end.x - cap * k, r.position.y, cap * k, r.size.y), Rect2(ts.x - cap, 0, cap, ts.y))
		draw_texture_rect_region(t, Rect2(r.position.x + cap * k, r.position.y, r.size.x - 2 * cap * k, r.size.y), Rect2(cap, 0, 2, ts.y))
	if frac > 0.0:
		var fw = inner.size.x * clampf(frac, 0.0, 1.0)
		var steps = 24
		for i in steps:
			var a = float(i) / steps
			var col = SKY.lerp(Color(0.85, 0.45, 1.0), a)
			draw_rect(Rect2(inner.position.x + fw * a, inner.position.y, fw / steps + 1, inner.size.y), col)
		draw_circle(Vector2(inner.position.x + fw, inner.get_center().y), inner.size.y * 1.1, Color(1, 1, 1, 0.5))


func segments(pos: Vector2, level: int, total: int, w := 46.0, h := 30.0) -> void:
	## D98: upgrade level as the owner's segment cells (filled / empty)
	for i in total:
		var t = kit.get("seg_on" if i < level else "seg_off")
		var r = Rect2(pos.x + i * (w + 6), pos.y, w, h)
		if t != null:
			draw_texture_rect(t, r, false)
		else:
			draw_rect(r, SKY if i < level else Color(0.1, 0.1, 0.25))


func draw_packs() -> void:
	## D125: the 4 one-time packs (Google Play), with the price in the player's money
	var s: Vector2 = get_viewport_rect().size
	var t = float(Time.get_ticks_msec()) / 1000.0
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	round_btn(btn("packs_back"), "back")
	txt("Special Packs", Vector2(110, 50), 36, 7, Color.WHITE, "l")
	top_chips(26)
	for k in Tuning.PACKS.size():
		var d: Dictionary = Tuning.PACKS[k]
		var r: Rect2 = m.pack_card(k)
		var owned: bool = m.packs_owned.has(d["id"])
		var best = d.get("tag", "") == "BEST VALUE"
		draw_style_box(sbox(Color(0.07, 0.07, 0.2, 0.86), Color(1.0, 0.85, 0.45, 0.9) if best else Color(1, 1, 1, 0.16), 2 if best else 1, 26, 24), r)
		if d.has("tag"):
			var tg = Rect2(r.get_center().x - 70, r.position.y - 15, 140, 30)
			draw_style_box(sbox(GOLD if best else SKY, Color(0, 0, 0, 0), 0, 15), tg)
			txt(String(d["tag"]), tg.get_center(), 15, 7, Color(0.1, 0.06, 0.2), "c", false)
		txt(String(d["name"]), Vector2(r.get_center().x, r.position.y + 48), 26, 7)
		# picture: the form you would get (evolution), else Gappi, gently floating
		var g = null
		if d.get("evolve", false):
			var nf = 0
			for i in range(1, Tuning.FORMS.size()):
				if not m.form_unlocked(i):
					nf = i
					break
			if nf > 0:
				g = form_tex("stand", "gapster" if nf == 1 else "gaplord")
		if g == null:
			g = gappi_tex(m.current_skin())
		if g != null:
			var h = 112.0 * (1.0 + 0.02 * sin(t * 2.0 + k))
			var w = h * g.get_size().x / g.get_size().y
			draw_circle(Vector2(r.get_center().x, r.position.y + 128), 62, Color(0.55, 0.4, 1.0, 0.12))
			draw_texture_rect(g, Rect2(r.get_center().x - w * 0.5, r.position.y + 182 - h, w, h), false, Color.WHITE if not owned else Color(0.6, 0.6, 0.7))
		var ly = r.position.y + 214
		for line in d["lines"]:
			txt(String(line), Vector2(r.get_center().x, ly), 18, 5, Color.WHITE if not owned else SOFT, "c", false)
			ly += 30
		var b = btn("pack_" + String(d["id"]))
		if owned:
			pill(b, "dark", "Owned", 22, "check")
		else:
			pill(b, "primary", m.billing.price(d["id"], d["price"]) if m.billing != null else d["price"], 24)
	# D130: crystal packs: crystals to spend on skins (can be bought again)
	for cp in Tuning.CRYSTAL_PACKS:
		var cb = btn("pack_" + String(cp["id"]))
		pill(cb, "glass", "", 22)
		crystal(cb.position + Vector2(34, cb.size.y * 0.5), 26)
		txt(String(cp["name"]), cb.position + Vector2(58, cb.size.y * 0.5), 21, 6, Color.WHITE, "l", false)
		txt(m.billing.price(cp["id"], cp["price"]) if m.billing != null else String(cp["price"]), Vector2(cb.end.x - 24, cb.get_center().y), 21, 7, GOLD, "r", false)
	pill(btn("restore"), "glass", "Restore Purchases", 18)


func draw_shop() -> void:
	## D99: power-ups, 12 small cells each. The next cell glows (what you get for the price).
	## Locked boxes open as you play. Never shows seconds.
	var t = float(Time.get_ticks_msec()) / 1000.0
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	round_btn(btn("back"), "back")
	txt("Store", Vector2(110, 50), 36, 7, Color.WHITE, "l")
	top_chips(26)
	var pb = btn("packs")                       # D125: the real-money packs
	if pb.size.x > 0.0:
		pill(pb, "primary", "Special Packs", 22)
	var sp: Rect2 = m.shop_panel()
	panel(sp, 32, true)
	var names = {"magnet": "Magnet", "double": "Double Score", "auto": "Auto Hole", "shield": "Shield", "coins": "Lucky Coins"}
	var info = {"magnet": "Pulls coins to you, for longer", "double": "Score and coins x2, for longer",
		"auto": "Perfect holes by themselves, for longer", "shield": "Gentler saves, then a bubble that can hold", "coins": "Every run pays more coins"}
	var total = Tuning.UPGRADE_CELLS
	for k in Tuning.UPGRADABLE.size():
		var id: String = Tuning.UPGRADABLE[k]
		var row = Rect2(sp.position.x + 40, sp.position.y + 62 + k * 104.0, sp.size.x - 80, 96)
		var open: bool = m.store_open(id)
		draw_style_box(sbox(Color(1, 1, 1, 0.05 if open else 0.02), Color(1, 1, 1, 0.14), 1, 18), row)
		var ic = tex.get("power_" + id)
		if id == "coins":
			coin(Vector2(row.position.x + 52, row.get_center().y), 64)
		elif ic != null:
			draw_texture_rect(ic, Rect2(row.position.x + 14, row.position.y + 10, 76, 76), false, Color.WHITE if open else Color(0.4, 0.4, 0.5))
		txt(names[id], Vector2(row.position.x + 110, row.position.y + 28), 25, 7, Color.WHITE if open else SOFT, "l")
		txt(info[id], Vector2(row.position.x + 110, row.position.y + 56), 15, 5, SOFT, "l", false)
		var lvl = int(m.upgrades.get(id, 0))
		# cells: owned (bright), the next one (glowing, what the price buys), the rest (dark)
		var cx0 = row.position.x + 110
		var cy0 = row.position.y + 70
		for c in total:
			var cr = Rect2(cx0 + c * 31.0 + (c / 3) * 6.0, cy0, 27, 17)
			var on = c < lvl
			var nxt = c == lvl and open
			var tt = kit.get("seg_on" if on else "seg_off")
			if tt != null:
				draw_texture_rect(tt, cr, false)
			if nxt:
				var a = 0.35 + 0.3 * (0.5 + 0.5 * sin(t * 4.0))
				draw_style_box(sbox(Color(SKY.r, SKY.g, SKY.b, a), Color(1, 1, 1, 0.8), 1, 4), cr)
		var fb3 = m.form_bonus_cells()
		if fb3 > 0 and id in ["magnet", "double", "auto"]:
			# D136: the evolution advantage: gold cells after the 12 (always full, a gift, not bought)
			var gx0 = cx0 + 12 * 31.0 + 3 * 6.0 + 10.0
			draw_line(Vector2(gx0 - 6, cy0 - 1), Vector2(gx0 - 6, cy0 + 18), Color(GOLD.r, GOLD.g, GOLD.b, 0.6), 1.0)
			for c in fb3:
				gold_cell(Rect2(gx0 + c * 31.0, cy0, 27, 17))
			txt(String(Tuning.FORMS[m.gappi_form()]["name"]).capitalize() + " bonus", Vector2(gx0, cy0 - 12), 14, 5, GOLD, "l", false)
		var b = btn("up_" + id)
		if not open:
			icon("lock", Vector2(b.position.x + 20, b.get_center().y), 52)
			txt(m.store_lock_text(id), Vector2(b.position.x + 50, b.get_center().y), 16, 5, SOFT, "l", false)
		elif lvl >= total:
			pill(b, "dark", "MAX", 24)
		else:
			var price = m.upgrade_price(id, lvl)
			var can = m.coins_total >= price
			pill(b, "primary" if can else "dark", "", 24)
			coin(b.get_center() + Vector2(-44, 0), 28)
			txt(_num(price), b.get_center() + Vector2(16, 0), 25, 7, Color.WHITE if can else SOFT)


# ================= D99: trophies =================
func draw_trophies() -> void:
	var s: Vector2 = get_viewport_rect().size
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	round_btn(btn("back"), "back")
	txt("Trophies", Vector2(110, 50), 36, 7, Color.WHITE, "l")
	var tl: Vector2i = m.prog.total_levels()
	chip(Rect2(s.x - 250, 26, 226, 46))
	star5(Vector2(s.x - 222, 49), 13, GOLD)
	txt("%d / %d" % [tl.x, tl.y], Vector2(s.x - 44, 49), 23, 6, Color.WHITE, "r")
	if m.trophy_sel != "":
		draw_trophy_detail()
		return
	for tb in Progress.TABS:
		var r = btn("tab_" + tb[0])
		pill(r, "primary" if m.trophy_tab == tb[0] else "dark", tb[1], 22)
	for b in m.trophy_cards():
		draw_badge_card(btn("badge_" + b["id"]), b)
	txt("Tap a badge to see all its levels", Vector2(s.x * 0.5, s.y - 12), 15, 5, SOFT, "c", false)


func draw_badge_card(r: Rect2, b: Dictionary) -> void:
	var p = m.prog
	var id: String = b["id"]
	var lv: int = p.level_of(id)
	var n: int = b["levels"].size()
	var secret: bool = b["tab"] == "secret"
	var shown: bool = p.visible(b) and (not secret or lv > 0)
	var t = float(Time.get_ticks_msec()) / 1000.0
	draw_style_box(sbox(Color(0.06, 0.07, 0.2, 0.72), Color(1.0, 0.86, 0.5, 0.55) if lv >= n else Color(1, 1, 1, 0.16), 1, 20, 10), r)
	var bc = Vector2(r.position.x + 64, r.position.y + 70)
	if lv > 0:
		draw_circle(bc, 54, Color(1.0, 0.85, 0.45, 0.08 + 0.04 * sin(t * 2.0)))
	if not shown:
		bc = Vector2(r.position.x + 64, r.get_center().y)
		draw_badge("frame_soon", bc, 112, "dim")
		txt("?", bc + Vector2(0, 2), 46, 7, Color(1, 1, 1, 0.75), "c", false)
		var tw0 = r.end.x - r.position.x - 140
		txt_fit("Secret" if secret else "Keep playing", Vector2(r.position.x + 128, r.position.y + 56), tw0, 21, 6, SOFT)
		var hint: String = b.get("hint", "to discover it") if secret else "to discover it"
		txt_wrap(hint, Vector2(r.position.x + 128, r.position.y + 88), tw0, 15, 5, SOFT, 18.0)
		return
	# D103: badge on the left with its level chip under it; text column on the right, every line
	# fitted (shrinks, or wraps to two lines) so nothing overlaps on any screen
	var art_i = clampi(lv - 1 if lv > 0 else 0, 0, n - 1)
	var bc2 = Vector2(r.position.x + 64, r.position.y + 70)
	draw_badge(p.art(b, art_i), bc2, 112, "full" if lv > 0 else "dim")
	if n > 1:
		var ch = Rect2(bc2.x - 32, r.end.y - 34, 64, 24)
		draw_style_box(sbox(Color(1.0, 0.86, 0.5, 0.16), Color(1.0, 0.86, 0.5, 0.6), 1, 12), ch)
		txt("%d/%d" % [lv, n], Vector2(ch.position.x + 10, ch.get_center().y), 13, 6, GOLD, "l", false)
		draw_polyline(PackedVector2Array([Vector2(ch.end.x - 15, ch.position.y + 7), Vector2(ch.end.x - 10, ch.get_center().y), Vector2(ch.end.x - 15, ch.end.y - 7)]), GOLD, 2.0, true)
	var tx = r.position.x + 128
	var tw = r.end.x - tx - 12
	var y = r.position.y + 26
	var title = String(b["name"])
	if text_w(title, 16, 7) <= tw:
		txt_fit(title, Vector2(tx, y), tw, 20, 7, Color.WHITE, "l", true)
		y += 26
	else:
		txt_wrap(title, Vector2(tx, y), tw, 16, 7, Color.WHITE, 19.0)
		y += 42
	txt_fit(String(b["names"][art_i]) if lv > 0 else "Not yet", Vector2(tx, y), tw, 15, 5, GOLD if lv > 0 else SOFT)
	y += 22
	if n > 1:
		var step = minf(13.0, tw / float(n))
		for k in n:
			star5(Vector2(tx + 6 + k * step, y), minf(6.0, step * 0.45), GOLD if k < lv else Color(1, 1, 1, 0.2))
		y += 16
	if lv < n:
		var need = float(b["levels"][lv])
		var have = p.stat(b["stat"])
		var fr = clampf(have / maxf(need, 1.0), 0.0, 1.0)
		var br = Rect2(tx, y, tw, 9)
		draw_style_box(sbox(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 5), br)
		if fr > 0.0:
			draw_style_box(sbox(SKY.lerp(VIOLET, 0.4), Color(0, 0, 0, 0), 0, 5), Rect2(br.position, Vector2(maxf(br.size.x * fr, 9.0), br.size.y)))
		txt_wrap("Next: %s %s" % [_num(int(need)), b.get("what", "")], Vector2(tx, y + 24), tw, 14, 5, SOFT, 16.0)
	else:
		txt("Complete!", Vector2(tx, y + 12), 18, 6, GOLD, "l", false)


func draw_trophy_detail() -> void:
	## every level of one badge: reached (full colour + name), the next (dim + progress), later ("?")
	var p = m.prog
	var b: Dictionary = p.badge(m.trophy_sel)
	var dp: Rect2 = m.trophy_detail_panel()
	panel(dp, 34, true)
	round_btn(btn("trophy_close"), "close")
	txt(String(b["name"]), Vector2(dp.get_center().x, dp.position.y + 64), 36, 7)
	txt(String(b.get("what", "")).capitalize(), Vector2(dp.get_center().x, dp.position.y + 100), 18, 5, SOFT, "c", false)
	var lv: int = p.level_of(b["id"])
	var n: int = b["levels"].size()
	var per_row = mini(n, 5)
	var rows = int(ceil(float(n) / per_row))
	var size = 150.0 if rows == 1 else 118.0
	var gap = 196.0
	var y0 = dp.position.y + (250.0 if rows == 1 else 190.0)
	for k in n:
		var row = k / per_row
		var col = k % per_row
		var in_row = mini(per_row, n - row * per_row)
		var cx = dp.get_center().x + (col - (in_row - 1) * 0.5) * gap
		var cy = y0 + row * 180.0
		var c = Vector2(cx, cy)
		if k < lv:
			draw_badge(p.art(b, k), c, size)
			txt(String(b["names"][k]), c + Vector2(0, size * 0.5 + 16), 16, 6, Color.WHITE, "c", false)
		elif k == lv:
			draw_badge(p.art(b, k), c, size, "dim")
			var fr = clampf(p.stat(b["stat"]) / maxf(float(b["levels"][k]), 1.0), 0.0, 1.0)
			var br = Rect2(cx - 60, cy + size * 0.5 + 8, 120, 9)
			draw_style_box(sbox(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 4), br)
			draw_style_box(sbox(SKY.lerp(VIOLET, 0.4), Color(0, 0, 0, 0), 0, 4), Rect2(br.position, Vector2(maxf(br.size.x * fr, 8.0), br.size.y)))
		else:
			draw_badge(p.art(b, k), c, size, "dark")
			txt("?", c + Vector2(0, 2), 40, 7, Color(1, 1, 1, 0.4), "c", false)
		txt(_num(int(b["levels"][k])), c + Vector2(0, size * 0.5 + (38 if k <= lv else 16)), 14, 5, SOFT, "c", false)


# ================= D99: daily challenges =================
func draw_challenges() -> void:
	var s: Vector2 = get_viewport_rect().size
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	round_btn(btn("back"), "back")
	txt("Daily Challenges", Vector2(110, 50), 36, 7, Color.WHITE, "l")
	top_chips(26)
	var p = m.prog
	var pr = Rect2(s.x * 0.5 - 520, 100, 1040, 560)
	panel(pr, 34, true)
	if p.challenges.is_empty():
		txt("Play a game to get today's challenges", pr.get_center(), 26, 6, SOFT)
		return
	var done = 0
	for i in p.challenges.size():
		var c: Dictionary = p.challenges[i]
		var row = Rect2(pr.position.x + 44, pr.position.y + 50 + i * 86.0, pr.size.x - 88, 76)
		draw_style_box(sbox(Color(1, 1, 1, 0.06 if c["done"] else 0.03), Color(1.0, 0.86, 0.5, 0.5) if c["done"] else Color(1, 1, 1, 0.12), 1, 16), row)
		var bd: Dictionary = p.badge(c["badge"])
		if not bd.is_empty():
			draw_badge(p.art(bd, clampi(p.level_of(bd["id"]), 0, bd["levels"].size() - 1)), Vector2(row.position.x + 42, row.get_center().y), 74)
		txt(String(c["text"]), Vector2(row.position.x + 92, row.position.y + 26), 22, 6, Color.WHITE, "l", false)
		var val = minf(p.challenge_value(c), float(c["target"]))
		var br = Rect2(row.position.x + 92, row.position.y + 48, 420, 12)
		draw_style_box(sbox(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 6), br)
		var fr = val / maxf(float(c["target"]), 1.0)
		if fr > 0.0:
			draw_style_box(sbox(GOLD if c["done"] else SKY.lerp(VIOLET, 0.4), Color(0, 0, 0, 0), 0, 6), Rect2(br.position, Vector2(maxf(br.size.x * fr, 12.0), br.size.y)))
		txt("%s / %s" % [_num(int(val)), _num(int(c["target"]))], Vector2(br.end.x + 16, br.get_center().y), 16, 5, SOFT, "l", false)
		if c["done"]:
			done += 1
			icon("check", Vector2(row.end.x - 46, row.get_center().y), 54)
		else:
			coin(Vector2(row.end.x - 104, row.get_center().y), 28)
			txt("+%d" % int(c["reward"]), Vector2(row.end.x - 84, row.get_center().y), 22, 7, GOLD, "l")
	var fy = pr.end.y - 44
	txt("Finish all 5:  +%d coins" % Progress.ALL_DONE_BONUS if done < p.challenges.size() else "All done! New challenges tomorrow", Vector2(pr.get_center().x, fy), 20, 6, GOLD, "c", false)


# ================= D99: surprise popup after a run =================
func draw_reward() -> void:
	if m.dead_t < 0.6:
		return
	var s: Vector2 = get_viewport_rect().size
	var q: Dictionary = m.prog.queue[0]
	var t = float(Time.get_ticks_msec()) / 1000.0
	var rt: float = m.reward_t
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.01, 0.08, 0.55))
	var c = Vector2(s.x * 0.5, s.y * 0.44)
	# light rays turning behind the badge
	var rays = 14
	var grow = clampf(rt / 0.5, 0.0, 1.0)
	for i in rays:
		var a0 = t * 0.4 + i * TAU / rays
		var a1 = a0 + TAU / rays * 0.45
		var L = 330.0 * grow
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * L, c + Vector2(cos(a1), sin(a1)) * L]),
			Color(1.0, 0.85, 0.45, 0.07))
	for i in 4:
		draw_circle(c, (150 - i * 26) * grow, Color(1.0, 0.85, 0.5, 0.05))
	# the badge pops in (overshoot), then floats
	var e = clampf(rt / 0.45, 0.0, 1.0)
	var pop = 1.0 + 0.18 * sin(e * PI) if e < 1.0 else 1.0 + 0.02 * sin(t * 2.5)
	var size = 230.0 * e * pop
	if size > 2.0:
		draw_badge(String(q.get("art", "")), c, size)
	for i in 10:
		var ang = t * 0.9 + i * TAU / 10.0
		sparkle(c + Vector2(cos(ang) * 190, sin(ang) * 150), 7.0 + (i % 3) * 4.0, clampf(sin(t * 3.0 + i) * 1.3, 0.0, 1.0) * grow)
	var head = "NEW BADGE!" if q["kind"] == "badge" else ("CHALLENGE" if q["kind"] == "challenge" else "SURPRISE")
	var ty = c.y + 150
	var hc = GOLD
	if q["kind"] == "badge":
		# D132: the tier in the title, in its own colour
		var tr: String = String(q.get("tier", "common"))
		var tw = {"common": ["NEW BADGE!", Color(0.85, 0.92, 1.0)], "rare": ["RARE BADGE!", Color(0.45, 0.8, 1.0)],
			"epic": ["EPIC BADGE!", Color(0.82, 0.55, 1.0)], "legendary": ["LEGENDARY BADGE!", GOLD],
			"funny": ["FUNNY BADGE!", Color(1.0, 0.6, 0.75)]}.get(tr, ["NEW BADGE!", GOLD])
		head = tw[0]
		hc = tw[1]
	txt(head, Vector2(c.x, c.y - 168), 22, 7, hc, "c")
	txt(String(q["title"]), Vector2(c.x, ty), 40, 7)
	txt(String(q.get("sub", "")), Vector2(c.x, ty + 40), 20, 5, SOFT, "c", false)
	if q["kind"] == "badge" and int(q.get("total", 1)) > 1:
		for k in int(q["total"]):
			star5(Vector2(c.x + (k - (int(q["total"]) - 1) * 0.5) * 22.0, ty + 70), 8, GOLD if k < int(q["count"]) else Color(1, 1, 1, 0.22))
	if int(q.get("coins", 0)) > 0:
		coin(Vector2(c.x - 34, ty + 102), 30)
		txt("+%d" % int(q["coins"]), Vector2(c.x - 12, ty + 102), 26, 7, GOLD, "l")
	pill(btn("reward_ok"), "primary", "Next" if m.prog.queue.size() > 1 else "Continue", 30)
	if m.prog.queue.size() > 1:
		txt("%d more" % (m.prog.queue.size() - 1), Vector2(c.x, btn("reward_ok").end.y + 22), 16, 5, SOFT, "c", false)


func draw_dev_ad() -> void:
	## D108: the fake ad (dev mode / before the ad plugin is installed): a countdown, then Close
	var s: Vector2 = get_viewport_rect().size
	var a = m.ads
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.02, 0.06, 0.96))
	var box = Rect2(s.x * 0.5 - 300, s.y * 0.5 - 170, 600, 340)
	panel(box, 30, true)
	txt("TEST AD", Vector2(s.x * 0.5, box.position.y + 70), 40, 7, GOLD)
	var kind_txt = "rewarded ad" if a.show_kind == "rewarded" else "between-runs ad"
	txt(kind_txt, Vector2(s.x * 0.5, box.position.y + 116), 20, 5, SOFT, "c", false)
	var left = maxf(a.show_len - a.show_t, 0.0)
	var bar = Rect2(box.position.x + 80, box.position.y + 170, box.size.x - 160, 10)
	draw_style_box(sbox(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0), 0, 5), bar)
	draw_style_box(sbox(SKY.lerp(VIOLET, 0.4), Color(0, 0, 0, 0), 0, 5), Rect2(bar.position, Vector2(maxf(bar.size.x * clampf(a.show_t / a.show_len, 0.0, 1.0), 10.0), bar.size.y)))
	if a.can_close():
		txt("Tap to close", Vector2(s.x * 0.5, box.position.y + 250), 26, 6)
	else:
		txt("%d" % int(ceil(left)), Vector2(s.x * 0.5, box.position.y + 250), 34, 7)
