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
			"stand_normal", "stand_gold", "stand_pink", "stand_lilac"]:
		var t = load("res://art/ui/%s.png" % n)
		if t is Texture2D:
			tex[n] = m.smooth_tex(t)
	for n in ["back", "bag", "bunny", "check", "close", "code", "controls", "gap", "gear", "globe", "home",
			"lock", "move", "music", "pause", "play", "replay", "sound", "trophy", "vibrate"]:
		var t = load("res://art/ui/icons/%s.png" % n)
		if t is Texture2D:
			icons[n] = m.smooth_tex(t)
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
	## glass panel: a soft veil, a fine light rim, a soft shadow. No shine bar.
	var veil = Color(0.07, 0.08, 0.22, 0.62) if dark else Color(0.72, 0.78, 1.0, 0.12)
	draw_style_box(sbox(veil, Color(1, 1, 1, 0.3), 1, rad, 26), r)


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
	var t = tex.get("btn_" + kind)
	if t == null:
		draw_style_box(sbox(VIOLET if kind == "primary" else Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.3), 1, int(r.size.y * 0.5)), r)
	else:
		var ts = t.get_size()
		var k = r.size.y / 112.0
		var pad = 30.0
		var cap = pad + 56.0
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


func icon(glyph_name: String, c: Vector2, s: float, col := Color.WHITE) -> void:
	var t = icons.get(glyph_name)
	if t != null:
		draw_texture_rect(t, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)


func round_btn(r: Rect2, glyph: String, strong := false, gs := 0.5) -> void:
	var t = tex.get("tile_strong" if strong else "tile")
	if t != null:
		var k = r.size.x / 112.0
		draw_texture_rect(t, Rect2(r.position - Vector2(24, 24) * k, t.get_size() * k), false)
	else:
		draw_circle(r.get_center(), r.size.x * 0.5, Color(0.1, 0.1, 0.3, 0.6))
	icon(glyph, r.get_center(), r.size.x * gs)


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
	var t = tex.get("switch_on" if on else "switch_off")
	if t == null:
		return
	var k = 1.0
	var w = 68.0
	var h = 38.0
	var pos = Vector2(row.end.x - 10 - w, row.get_center().y - h * 0.5) - Vector2(30, 30) * k
	draw_texture_rect(t, Rect2(pos, t.get_size() * k), false)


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
		icon(settings_icon(id), Vector2(r.position.x + 22, r.get_center().y), 26, SOFT)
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
	## D96: one page: Gappi big (left) with the action under it; evolution path + skins (right)
	var s: Vector2 = get_viewport_rect().size
	var t = float(Time.get_ticks_msec()) / 1000.0
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	round_btn(btn("back"), "back", false, 0.42)
	txt("Gappi", Vector2(110, 50), 36, 7, Color.WHITE, "l")
	top_chips(26)
	var gp: Rect2 = m.gappi_panel()
	var sel: String = m.skin_sel
	var d = m.skin_def(sel)
	var acc: Color = d.get("accent", Color.WHITE)
	var owned: bool = m.skins_owned.has(sel)
	# --- left: the selected skin, big ---
	var lc = Vector2((gp.position.x) * 0.5, 0)
	var foot = Vector2(lc.x, 500)
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 150, Color(acc.r, acc.g, acc.b, 0.16))
	draw_circle(Vector2.ZERO, 95, Color(acc.r, acc.g, acc.b, 0.18))
	draw_set_transform(Vector2.ZERO)
	var g = gappi_tex(sel)
	if g != null:
		var h = 340.0 * (1.0 + 0.01 * sin(t * 2.2))
		var w = h * g.get_size().x / g.get_size().y
		draw_texture_rect(g, Rect2(foot.x - w * 0.5, foot.y + 18 - h, w, h), false, Color.WHITE if owned else Color(0.45, 0.45, 0.58))
		if not owned:
			icon("lock", Vector2(foot.x, foot.y - 160), 64, Color(1, 1, 1, 0.92))
	txt(String(d.get("name", "")), Vector2(foot.x, 556), 34, 7)
	var status = "Equipped" if m.skin == sel else ("Owned" if owned else ("%d coins" % int(d["coins"]) if d.has("coins") else "Collect %d crystals" % int(d.get("crystals", 0))))
	txt(status, Vector2(foot.x, 590), 18, 5, SOFT, "c", false)
	var ar = btn("skin_action")
	if m.skin == sel:
		pill(ar, "glass", "Equipped", 24, "check")
	elif owned:
		pill(ar, "primary", "Use", 26, "check")
	elif d.has("coins"):
		pill(ar, "primary", "", 26)
		coin(ar.get_center() + Vector2(-56, 0), 30)
		txt("Buy  %d" % int(d["coins"]), ar.get_center() + Vector2(14, 0), 26, 6)
	else:
		pill(ar, "glass", "%d / %d" % [mini(m.items, int(d.get("crystals", 0))), int(d.get("crystals", 0))], 24)
		crystal(ar.get_center() + Vector2(-62, 0), 24)
	# --- right: evolution + skins ---
	panel(gp, 32, true)
	txt("EVOLUTION", Vector2(gp.position.x + 30, gp.position.y + 36), 16, 6, SOFT, "l", false)
	var forms = Tuning.FORMS
	var nx0 = gp.position.x + 110
	var nx1 = gp.end.x - 110
	var ny = gp.position.y + 120
	var items: int = m.items
	draw_style_box(sbox(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 3), Rect2(nx0, ny - 3, nx1 - nx0, 6))
	var segs = forms.size() - 1
	for i in segs:
		var a0 = int(forms[i]["items"])
		var a1 = int(forms[i + 1]["items"])
		var f = clampf(float(items - a0) / float(maxi(a1 - a0, 1)), 0.0, 1.0)
		var xa = lerpf(nx0, nx1, float(i) / segs)
		var xb = lerpf(nx0, nx1, float(i + 1) / segs)
		if f > 0.0:
			draw_style_box(sbox(SKY.lerp(VIOLET, 0.35), Color(0, 0, 0, 0), 0, 3), Rect2(xa, ny - 3, (xb - xa) * f, 6))
	for i in forms.size():
		var x = lerpf(nx0, nx1, float(i) / segs)
		var need = int(forms[i]["items"])
		var got = items >= need
		var nr = Rect2(x - 40, ny - 40, 80, 80)
		round_btn(nr, "", got)
		if got:
			for k in i + 1:
				crystal(Vector2(x + (k - i * 0.5) * 16.0, ny), 22)
		else:
			icon("lock", Vector2(x, ny), 30, Color(1, 1, 1, 0.85))
		var nm = String(forms[i]["name"]).capitalize()
		txt(nm, Vector2(x, ny + 62), 22, 6, Color.WHITE if got else SOFT, "c", false)
		txt("start" if need == 0 else ("%d / %d" % [mini(items, need), need] if not got else "%d crystals" % need), Vector2(x, ny + 88), 16, 5, SOFT, "c", false)
	txt("SKINS", Vector2(gp.position.x + 30, gp.position.y + 230), 16, 6, SOFT, "l", false)
	for sd in Tuning.SKINS:
		var id: String = sd["id"]
		var r = btn("skin_" + id)
		var a: Color = sd["accent"]
		var own: bool = m.skins_owned.has(id)
		var chosen = sel == id
		draw_style_box(sbox(Color(1, 1, 1, 0.06 if chosen else 0.03), Color(a.r, a.g, a.b, 0.95) if chosen else Color(1, 1, 1, 0.16), 2 if chosen else 1, 22), r)
		var gt = gappi_tex(id)
		if gt != null:
			var ts = gt.get_size()
			var src = Rect2(0, 0, ts.x, ts.y * 0.86)
			var h = 190.0
			var w = h * src.size.x / src.size.y
			draw_texture_rect_region(gt, Rect2(r.get_center().x - w * 0.5, r.position.y + 16, w, h), src, Color.WHITE if own else Color(0.42, 0.42, 0.55))
		if not own:
			icon("lock", Vector2(r.get_center().x, r.position.y + 110), 38, Color(1, 1, 1, 0.9))
		txt(String(sd["name"]), Vector2(r.get_center().x, r.end.y - 72), 22, 6, Color.WHITE, "c", false)
		var ly = r.end.y - 38
		if m.skin == id:
			icon("check", Vector2(r.get_center().x - 34, ly), 18, Color(0.55, 0.95, 0.75))
			txt("Equipped", Vector2(r.get_center().x + 8, ly), 16, 5, Color(0.55, 0.95, 0.75), "c", false)
		elif own:
			txt("Owned", Vector2(r.get_center().x, ly), 16, 5, SOFT, "c", false)
		elif sd.has("coins"):
			coin(Vector2(r.get_center().x - 26, ly), 20)
			txt(str(sd["coins"]), Vector2(r.get_center().x + 10, ly), 17, 6, GOLD, "c", false)
		else:
			crystal(Vector2(r.get_center().x - 22, ly), 16)
			txt("%d" % int(sd.get("crystals", 0)), Vector2(r.get_center().x + 6, ly), 17, 6, Color.WHITE, "c", false)
