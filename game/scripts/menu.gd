extends Node2D
## D94 / D96: the menus, drawn over the game: loading, home, pause, game over (+ unlock popup),
## settings, the Gappi screen (evolution + skins), and the pause button while playing.
## Buttons (where they are, what they do) come from main.gd ui_buttons() / ui_press(): what you see
## and what you tap always match.
## One design: glass panels (no shine bars), violet -> sky gradient for the main action, glass for
## the others, one set of line icons (art/ui/icons, tools/make_ui.py), Fredoka font.

const Tuning = preload("res://scripts/tuning.gd")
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
			"stand_normal", "stand_gold", "stand_pink", "stand_lilac", "stand_cream", "stand_peach"]:
		var t = load("res://art/ui/%s.png" % n)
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
	for k in ["magnet", "double", "auto"]:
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
	draw_style_box(sbox(Color(0.06, 0.07, 0.2, 0.78 if dark else 0.62), Color(0, 0, 0, 0), 0, rad, 26), r.grow(-6))
	var f = kit.get("frame")
	if f == null:
		draw_style_box(sbox(Color(0, 0, 0, 0), Color(1, 1, 1, 0.3), 1, rad), r)
		return
	nine(f, r.grow(18), Vector2(200, 235), minf(1.0, minf(r.size.x / 520.0, r.size.y / 560.0)) * 0.62)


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
		var gs = fs * 1.05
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


func gappi_tex(skin: String):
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
		"play":
			var r = btn("pause")
			if r.size.x > 0.0:
				round_btn(r, "pause", false, 0.42)
		"pause":
			draw_pause()
		"dead":
			if m.unlock_pending != "":
				draw_unlock()
			else:
				draw_game_over()
		"settings":
			draw_settings()
		"skins":
			draw_gappi()
		"shop":
			draw_shop()
	if m.state != "play" and m.msg_t > 0.0:
		var s: Vector2 = get_viewport_rect().size
		var c: Color = m.msg_col
		c.a = clampf(m.msg_t * 2.0, 0.0, 1.0)
		var w = text_w(m.msg, 24) + 56
		var r = Rect2(s.x * 0.5 - w * 0.5, s.y - 90, w, 50)
		draw_style_box(sbox(Color(0.07, 0.08, 0.22, 0.8 * c.a), Color(1, 1, 1, 0.3 * c.a), 1, 25, 10), r)
		txt(m.msg, r.get_center(), 24, 6, c)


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
	coin(Vector2(s.x - 166, y + 23), 28)
	txt(_num(m.coins_total), Vector2(s.x - 46, y + 23), 23, 6, Color.WHITE, "r")


func draw_home() -> void:
	var s: Vector2 = get_viewport_rect().size
	var t = float(Time.get_ticks_msec()) / 1000.0
	if tex.has("bg_home"):
		var cr = cover(tex["bg_home"])
		draw_texture_rect(tex["bg_home"], cr, false)
		var k = cr.size.x / tex["bg_home"].get_size().x
		var foot = cr.position + Vector2(235, 493) * k
		var g = gappi_tex(m.skin)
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
	for i in 3:
		draw_circle(pc, pr.size.x * 0.5 + 10 + i * 9 + pulse * 6, Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.07 - i * 0.02))
	round_btn(pr, "", true)
	icon("play", pc + Vector2(-48, 0), 34)
	txt("PLAY", pc + Vector2(14, 1), 44, 7)
	# top: best (left), crystals + coins (right)
	chip(Rect2(24, 20, 236, 46))
	txt("BEST", Vector2(48, 43), 16, 6, SOFT, "l")
	txt("%s m" % _num(int(m.best_m)), Vector2(98, 43), 23, 6, Color.WHITE, "l")
	top_chips(20)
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
	if m.dead_t < 0.6 or m.tutorial:
		return
	var s: Vector2 = get_viewport_rect().size
	var dp: Rect2 = m.dead_panel()
	txt("Game Over", Vector2(s.x * 0.5, dp.position.y - 42), 46, 7)
	panel(dp, 34)
	var lx = dp.position.x + 56
	var vx = dp.position.x + 400
	if m.new_best_run:
		draw_style_box(sbox(Color(1.0, 0.8, 0.35, 0.16), Color(1.0, 0.86, 0.5, 0.6), 1, 15), Rect2(lx - 6, dp.position.y + 30, 140, 32))
		txt("NEW BEST", Vector2(lx + 64, dp.position.y + 46), 18, 6, GOLD, "c", false)
	var rows = [["Distance", "%s m" % _num(int(m.run_m()))], ["Best distance", "%s m" % _num(int(m.best_m))],
		["Coins", "+%d" % m.coins_run], ["Crystals", "+%d" % m.items_run]]
	for i in rows.size():
		var y = dp.position.y + 104 + i * 56
		txt(rows[i][0], Vector2(lx, y), 26, 5, SOFT, "l", false)
		txt(rows[i][1], Vector2(vx, y), 28, 7, GOLD, "r")
	coin(Vector2(vx - 112, dp.position.y + 216), 28)
	crystal(Vector2(vx - 104, dp.position.y + 272), 24)
	if tex.has("dizzy"):
		var dt: Texture2D = tex["dizzy"]
		var h = 262.0
		var w = h * dt.get_size().x / dt.get_size().y
		var gx = dp.end.x - 148
		var top = dp.position.y + 66
		var head = Vector2(gx, top + 16)
		var t = float(Time.get_ticks_msec()) / 1000.0
		var stars = []
		for i in 5:
			var ang = t * 2.2 + i * TAU / 5.0
			stars.append([ang, head + Vector2(cos(ang) * 90, sin(ang) * 20)])
		for st in stars:
			if sin(st[0]) < 0.0:
				star5(st[1], 10, Color(1.0, 0.85, 0.35, 0.8))
		draw_texture_rect(dt, Rect2(gx - w * 0.5, top, w, h), false)
		for st in stars:
			if sin(st[0]) >= 0.0:
				star5(st[1], 12, Color(1.0, 0.88, 0.4))
	pill(btn("play_again"), "primary", "Play Again", 34, "replay")
	pill(btn("second_life"), "glass", "Second Life (ad)", 20, "play")
	pill(btn("dead_home"), "glass", "Home", 20, "home")


func draw_unlock() -> void:
	## D96: first time 5 crystals: the new skin, with Use / Play again
	if m.dead_t < 0.6:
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
	pill(btn("unlock_play"), "glass", "Play Again", 24, "replay")


func settings_icon(id: String) -> String:
	return {"set_sound": "sound", "set_music": "music", "set_vib": "vibrate", "set_controls": "controls",
		"set_zone": "gap", "set_layout": "move", "set_tutorial": "replay", "set_debug": "code", "set_lang": "globe"}.get(id, "")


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
	var owned: bool = m.skins_owned.has(sel)
	# --- left ---
	var foot = Vector2(gp.position.x * 0.5, 500)
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 150, Color(acc.r, acc.g, acc.b, 0.14))
	draw_circle(Vector2.ZERO, 95, Color(acc.r, acc.g, acc.b, 0.16))
	draw_set_transform(Vector2.ZERO)
	var g = gappi_tex(sel)
	if g != null:
		var h = 340.0 * (1.0 + 0.01 * sin(t * 2.2))
		var w = h * g.get_size().x / g.get_size().y
		draw_texture_rect(g, Rect2(foot.x - w * 0.5, foot.y + 18 - h, w, h), false, Color.WHITE if owned else Color(0.45, 0.45, 0.58))
		if not owned:
			icon("lock", Vector2(foot.x, foot.y - 160), 76)
	txt(String(d.get("name", "")), Vector2(foot.x, 556), 34, 7)
	var ar = btn("skin_action")
	if m.skin == sel:
		pill(ar, "dark", "Equipped", 24)
	elif owned:
		pill(ar, "primary", "Use", 26)
	elif d.has("coins"):
		pill(ar, "primary", "", 26)
		coin(ar.get_center() + Vector2(-50, 0), 30)
		txt(_num(int(d["coins"])), ar.get_center() + Vector2(14, 0), 26, 7)
	else:
		pill(ar, "dark", "", 24)
		crystal(ar.get_center() + Vector2(-44, 0), 24)
		txt("%d / %d" % [mini(m.items, int(d.get("crystals", 0))), int(d.get("crystals", 0))], ar.get_center() + Vector2(14, 0), 24, 6)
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
	txt("SKINS", Vector2(gp.position.x + 40, gp.position.y + 236), 16, 6, SOFT, "l", false)
	for sd in Tuning.SKINS:
		var id: String = sd["id"]
		var r = btn("skin_" + id)
		var a: Color = sd["accent"]
		var own: bool = m.skins_owned.has(id)
		var chosen = sel == id
		draw_style_box(sbox(Color(1, 1, 1, 0.07 if chosen else 0.03), Color(a.r, a.g, a.b, 0.95) if chosen else Color(1, 1, 1, 0.14), 2 if chosen else 1, 18), r)
		var gt = gappi_tex(id)
		if gt != null:
			var ts = gt.get_size()
			var src = Rect2(0, 0, ts.x, ts.y * 0.62)
			var h = 96.0
			var w = h * src.size.x / src.size.y
			draw_texture_rect_region(gt, Rect2(r.position.x + 14, r.position.y + 14, w, h), src, Color.WHITE if own else Color(0.42, 0.42, 0.55))
			if not own:
				icon("lock", Vector2(r.position.x + 14 + w * 0.5, r.position.y + 62), 44)
		var tx = r.position.x + 108
		txt(String(sd["name"]), Vector2(tx, r.position.y + 40), 22, 6, Color.WHITE, "l", false)
		var ly = r.position.y + 76
		if m.skin == id:
			icon("check", Vector2(tx + 12, ly), 26)
			txt("On", Vector2(tx + 32, ly), 17, 5, Color(0.6, 0.95, 0.75), "l", false)
		elif own:
			txt("Owned", Vector2(tx, ly), 17, 5, SOFT, "l", false)
		elif sd.has("coins"):
			coin(Vector2(tx + 11, ly), 22)
			txt(_num(int(sd["coins"])), Vector2(tx + 28, ly), 18, 6, GOLD, "l", false)
		else:
			crystal(Vector2(tx + 10, ly), 18)
			txt("%d" % int(sd.get("crystals", 0)), Vector2(tx + 26, ly), 18, 6, Color.WHITE, "l", false)


func _evo_fill(x0: float, x1: float) -> float:
	## how far along the evolution bar you are (0..1, with the forms evenly spaced)
	var forms = Tuning.FORMS
	var segs = forms.size() - 1
	var f = 0.0
	for i in segs:
		var a0 = int(forms[i]["items"])
		var a1 = int(forms[i + 1]["items"])
		f += clampf(float(m.items - a0) / float(maxi(a1 - a0, 1)), 0.0, 1.0)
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


func draw_shop() -> void:
	## D98: power-up upgrades: a longer power-up each level. Only the level bar is shown, not seconds.
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	round_btn(btn("back"), "back")
	txt("Store", Vector2(110, 50), 36, 7, Color.WHITE, "l")
	top_chips(26)
	var sp: Rect2 = m.shop_panel()
	panel(sp, 32, true)
	txt("POWER-UPS", Vector2(sp.position.x + 50, sp.position.y + 46), 16, 6, SOFT, "l", false)
	var names = {"magnet": "Magnet", "double": "Double Score", "auto": "Auto Hole"}
	var info = {"magnet": "Pulls the coins to you", "double": "Score and coins x2", "auto": "Perfect holes by themselves"}
	var total = Tuning.UPGRADE_PRICES.size()
	for k in Tuning.UPGRADABLE.size():
		var id: String = Tuning.UPGRADABLE[k]
		var y = sp.position.y + 78 + k * 150.0
		var row = Rect2(sp.position.x + 30, y, sp.size.x - 60, 136)
		draw_style_box(sbox(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.12), 1, 18), row)
		var ic = tex.get("power_" + id)
		if ic != null:
			draw_texture_rect(ic, Rect2(row.position.x + 18, row.position.y + 20, 96, 96), false)
		txt(names[id], Vector2(row.position.x + 136, row.position.y + 40), 28, 7, Color.WHITE, "l")
		txt(info[id], Vector2(row.position.x + 136, row.position.y + 72), 17, 5, SOFT, "l", false)
		var lvl = int(m.upgrades.get(id, 0))
		segments(Vector2(row.position.x + 136, row.position.y + 92), lvl, total)
		var b = btn("up_" + id)
		if lvl >= total:
			pill(b, "dark", "MAX", 24)
		else:
			var price = int(Tuning.UPGRADE_PRICES[lvl])
			var can = m.coins_total >= price
			pill(b, "primary" if can else "dark", "", 24)
			coin(b.get_center() + Vector2(-48, 0), 30)
			txt(_num(price), b.get_center() + Vector2(14, 0), 26, 7, Color.WHITE if can else SOFT)
			if not can:
				icon("lock", Vector2(b.position.x - 30, b.get_center().y), 46)
