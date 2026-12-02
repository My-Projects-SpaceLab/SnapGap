extends Node2D
## D94: the menus, drawn over the game: loading, home, pause, game over, settings, skins, and the
## pause button while playing. The buttons (where they are, what they do) come from main.gd
## ui_buttons() / ui_press(), so what you see and what you tap always match.
## Pictures: art/ui/ (tools/make_ui.py). Font: fonts/fredoka-*.woff (OFL).

const Tuning = preload("res://scripts/tuning.gd")
var m                              # the game (main.gd)
var tex := {}
var f5: Font
var f6: Font
var f7: Font
const SHADOW_COL := Color(0.04, 0.02, 0.16, 0.55)


func _ready() -> void:
	m = get_parent()
	for n in ["bg_loading", "bg_home", "bg_home_blur", "logo", "dizzy", "btn_blue", "btn_dark", "btn_play",
			"icon_shop", "icon_settings", "icon_skins", "icon_trophy", "icon_plain", "lock", "check",
			"stand_normal", "stand_gold", "stand_pink", "stand_lilac"]:
		var t = load("res://art/ui/%s.png" % n)
		if t is Texture2D:
			tex[n] = m.smooth_tex(t)
	f5 = _font(500)
	f6 = _font(600)
	f7 = _font(700)


func _font(w: int) -> Font:
	var f = load("res://fonts/fredoka-%d.woff" % w)
	return f if f is Font else ThemeDB.fallback_font


func _process(_delta: float) -> void:
	queue_redraw()


# ================= drawing helpers =================
func sbox(bg: Color, border: Color, bw: int, r: int, shadow := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(r)
	b.corner_detail = 12
	b.anti_aliasing = true
	if shadow > 0:
		b.shadow_color = Color(0.02, 0.0, 0.12, 0.45)
		b.shadow_size = shadow
		b.shadow_offset = Vector2(0, 10)
	return b


func glass(r: Rect2, rad := 36, dark := false) -> void:
	## frosted glass panel: soft veil, glossy top, bright rim with a faint glow
	var veil := Color(0.06, 0.07, 0.2, 0.5) if dark else Color(0.8, 0.86, 1.0, 0.15)
	draw_style_box(sbox(Color(0, 0, 0, 0), Color(0.6, 0.85, 1.0, 0.16), 6, rad + 4), r.grow(4))
	draw_style_box(sbox(veil, Color(1, 1, 1, 0.62), 2, rad, 22), r)
	var gl := sbox(Color(1, 1, 1, 0.07), Color(0, 0, 0, 0), 0, rad - 4)
	draw_style_box(gl, Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, r.size.y * 0.36)))


func chip(r: Rect2) -> void:
	draw_style_box(sbox(Color(0.8, 0.86, 1.0, 0.16), Color(1, 1, 1, 0.55), 2, int(r.size.y * 0.5), 8), r)


func fnt(w: int) -> Font:
	return f7 if w >= 7 else (f6 if w == 6 else f5)


func txt(s: String, pos: Vector2, size: int, w := 6, col := Color.WHITE, align := "c", shadow := true) -> void:
	var f := fnt(w)
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := pos.x - tw * 0.5
	if align == "l":
		x = pos.x
	elif align == "r":
		x = pos.x - tw
	var y := pos.y + (f.get_ascent(size) - f.get_descent(size)) * 0.5
	if shadow:
		draw_string(f, Vector2(x, y + 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, SHADOW_COL)
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func cover(t: Texture2D) -> Rect2:
	## where a full-screen picture goes (fills the screen, centred)
	var s: Vector2 = get_viewport_rect().size
	var ts := t.get_size()
	var k := maxf(s.x / ts.x, s.y / ts.y)
	return Rect2((s - ts * k) * 0.5, ts * k)


func jelly(r: Rect2, hue: String, label: String, fs: int) -> void:
	## the glossy jelly button, stretched in the middle so the round ends stay round
	var t: Texture2D = tex.get("btn_" + hue)
	if t == null:
		draw_style_box(sbox(Color(0.3, 0.5, 1.0), Color.WHITE, 3, int(r.size.y * 0.5)), r)
	else:
		var ts := t.get_size()
		var k := r.size.y / 112.0
		var pad := 24.0
		var cap := pad + 56.0
		var top := r.position.y - pad * k
		var hh := ts.y * k
		var lw := cap * k
		var lx := r.position.x - pad * k
		var rx := r.end.x + pad * k - lw
		draw_texture_rect_region(t, Rect2(lx, top, lw, hh), Rect2(0, 0, cap, ts.y))
		draw_texture_rect_region(t, Rect2(rx, top, lw, hh), Rect2(ts.x - cap, 0, cap, ts.y))
		if rx > lx + lw:
			draw_texture_rect_region(t, Rect2(lx + lw, top, rx - lx - lw, hh), Rect2(cap, 0, ts.x - 2 * cap, ts.y))
	if label != "":
		txt(label, r.get_center() + Vector2(0, -1), fs, 6)


func icon(r: Rect2, name: String) -> void:
	var t: Texture2D = tex.get(name)
	if t == null:
		draw_circle(r.get_center(), r.size.x * 0.5, Color(0.8, 0.86, 1.0, 0.3))
		return
	var k := r.size.x / 160.0
	draw_texture_rect(t, Rect2(r.position - Vector2(20, 20) * k, t.get_size() * k), false)


func coin(c: Vector2, s: float) -> void:
	var t: Texture2D = m.wtex.get("coin_0")
	if t == null:
		draw_circle(c, s * 0.5, Color(1, 0.8, 0.2))
		return
	var w := s * t.get_size().x / t.get_size().y
	draw_texture_rect(t, Rect2(c - Vector2(w, s) * 0.5, Vector2(w, s)), false)


func crystal(c: Vector2, s: float) -> void:
	var top := c + Vector2(0, -s * 0.5)
	var r := c + Vector2(s * 0.34, -s * 0.12)
	var bot := c + Vector2(0, s * 0.5)
	var l := c + Vector2(-s * 0.34, -s * 0.12)
	var mid := c + Vector2(0, -s * 0.02)
	draw_colored_polygon(PackedVector2Array([top, r, bot, l]), Color(0.69, 0.59, 1.0))
	draw_colored_polygon(PackedVector2Array([top, r, mid]), Color(0.88, 0.84, 1.0))
	draw_colored_polygon(PackedVector2Array([l, mid, bot]), Color(0.55, 0.43, 0.94))


func star5(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := s if i % 2 == 0 else s * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)


func sparkle(c: Vector2, s: float, a: float) -> void:
	if a <= 0.01:
		return
	draw_circle(c, s * 0.9, Color(0.85, 0.8, 1.0, 0.18 * a))
	var col := Color(1, 1, 1, a)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.18, -s * 0.18), c + Vector2(s, 0),
		c + Vector2(s * 0.18, s * 0.18), c + Vector2(0, s), c + Vector2(-s * 0.18, s * 0.18), c + Vector2(-s, 0),
		c + Vector2(-s * 0.18, -s * 0.18)]), col)


func segmented(row: Rect2, on: bool) -> void:
	var y := row.get_center().y
	var a := Rect2(row.end.x - 162, y - 20, 72, 40)
	var b := Rect2(row.end.x - 82, y - 20, 72, 40)
	for k in 2:
		var r := a if k == 0 else b
		var lab := "on" if k == 0 else "off"
		if (k == 0) == on:
			jelly(r, "blue", lab, 20)
		else:
			draw_style_box(sbox(Color(0.8, 0.86, 1.0, 0.12), Color(1, 1, 1, 0.45), 2, 20), r)
			txt(lab, r.get_center(), 20, 5, Color(0.88, 0.9, 1.0, 0.9), "c", false)


func value_pill(row: Rect2, s: String, w := 170.0) -> void:
	jelly(Rect2(row.end.x - w - 10, row.get_center().y - 21, w, 42), "dark", s, 19)


func gappi_texture(skin: String) -> Texture2D:
	return tex.get("stand_" + skin, tex.get("stand_normal"))


# ================= screens =================
func _draw() -> void:
	match m.state:
		"loading":
			draw_loading()
		"ready":
			draw_home()
		"play":
			draw_pause_button()
		"pause":
			draw_pause()
		"dead":
			draw_game_over()
		"settings":
			draw_settings()
		"skins":
			draw_skins()
	if m.state != "play" and m.msg_t > 0.0:
		var s: Vector2 = get_viewport_rect().size
		var c: Color = m.msg_col
		c.a = clampf(m.msg_t * 2.0, 0.0, 1.0)
		var w := fnt(6).get_string_size(m.msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 60
		var r := Rect2(s.x * 0.5 - w * 0.5, s.y - 92, w, 52)
		draw_style_box(sbox(Color(0.06, 0.07, 0.2, 0.75 * c.a), Color(1, 1, 1, 0.5 * c.a), 2, 26), r)
		txt(m.msg, r.get_center(), 26, 6, c)


func btn(id: String) -> Rect2:
	for b in m.ui_buttons():
		if b["id"] == id:
			return b["rect"]
	return Rect2()


func draw_loading() -> void:
	var s: Vector2 = get_viewport_rect().size
	if tex.has("bg_loading"):
		var cr := cover(tex["bg_loading"])
		draw_texture_rect(tex["bg_loading"], cr, false)
		# twinkling sparkles around the painted Gappi (picture coordinates -> screen)
		var k := cr.size.x / tex["bg_loading"].get_size().x
		var t := float(Time.get_ticks_msec()) / 1000.0
		var spots := [Vector2(770, 330), Vector2(1080, 300), Vector2(700, 520), Vector2(1110, 560), Vector2(860, 250),
			Vector2(1010, 440), Vector2(760, 620), Vector2(1150, 420), Vector2(930, 640), Vector2(680, 420)]
		for i in spots.size():
			var a := clampf(sin(t * 2.4 + i * 1.7) * 1.4 - 0.2, 0.0, 1.0)
			sparkle(cr.position + spots[i] * k, 7.0 + (i % 3) * 3.0, a)
	else:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.04, 0.15))
	var p := clampf(m.loading_t / Tuning.LOADING_S, 0.0, 1.0)
	p = 1.0 - pow(1.0 - p, 2.0)
	var bar := Rect2(s.x * 0.5 - 200, s.y - 74, 400, 14)
	draw_style_box(sbox(Color(0.8, 0.86, 1.0, 0.18), Color(1, 1, 1, 0.55), 2, 7), bar)
	if p > 0.02:
		draw_style_box(sbox(Color(0.55, 0.62, 1.0), Color(0.85, 0.92, 1.0, 0.9), 1, 7), Rect2(bar.position, Vector2(bar.size.x * p, bar.size.y)))
		draw_circle(Vector2(bar.position.x + bar.size.x * p, bar.get_center().y), 9, Color(0.75, 0.9, 1.0, 0.5))
	txt("Loading the galaxy...  %d%%" % int(p * 100), Vector2(s.x * 0.5, s.y - 38), 20, 5, Color(0.9, 0.92, 1.0, 0.9))


func draw_home() -> void:
	var s: Vector2 = get_viewport_rect().size
	var t := float(Time.get_ticks_msec()) / 1000.0
	if tex.has("bg_home"):
		var cr := cover(tex["bg_home"])
		draw_texture_rect(tex["bg_home"], cr, false)
		# Gappi on the frosty island (a point of the picture), breathing a little
		var k := cr.size.x / tex["bg_home"].get_size().x
		var foot := cr.position + Vector2(235, 493) * k
		var g := gappi_texture(m.skin)
		if g != null:
			var h := 320.0 * k * (1.0 + 0.012 * sin(t * 2.2))
			var w := h * g.get_size().x / g.get_size().y * (1.0 - 0.006 * sin(t * 2.2))
			draw_circle(foot + Vector2(0, -h * 0.5), h * 0.45, Color(0.5, 0.85, 1.0, 0.06))
			draw_texture_rect(g, Rect2(foot.x - w * 0.5, foot.y - h, w, h), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.04, 0.15))
	var hx: float = m.home_x()
	if tex.has("logo"):
		var lg: Texture2D = tex["logo"]
		var lh := 140.0
		var lw := lh * lg.get_size().x / lg.get_size().y
		draw_texture_rect(lg, Rect2(hx - lw * 0.5, 92 + 4.0 * sin(t * 1.4), lw, lh), false)
	# PLAY: breathing glow
	var pr := btn("play")
	var pulse := 1.0 + 0.035 * sin(t * 3.0)
	var pc := pr.get_center()
	if tex.has("btn_play"):
		var pt: Texture2D = tex["btn_play"]
		var k2 := pr.size.x / 300.0 * pulse
		draw_texture_rect(pt, Rect2(pc - pt.get_size() * k2 * 0.5, pt.get_size() * k2), false)
	txt("PLAY", pc + Vector2(3, 0), int(50 * pulse), 7)
	# top: best, crystals, coins
	chip(Rect2(24, 20, 230, 46))
	txt("BEST", Vector2(50, 43), 18, 5, Color(0.86, 0.9, 1.0, 0.9), "l")
	txt("%s m" % _num(int(m.best_m)), Vector2(104, 43), 24, 6, Color.WHITE, "l")
	chip(Rect2(s.x - 360, 20, 150, 46))
	crystal(Vector2(s.x - 328, 43), 26)
	txt(str(m.items), Vector2(s.x - 230, 43), 24, 6, Color.WHITE, "r")
	chip(Rect2(s.x - 194, 20, 170, 46))
	coin(Vector2(s.x - 164, 43), 30)
	txt(_num(m.coins_total), Vector2(s.x - 44, 43), 24, 6, Color.WHITE, "r")
	# bottom bar: shop, skins, settings, trophies
	glass(Rect2(hx - 246, s.y - 148, 492, 128), 34)
	for id in ["shop", "skins", "settings", "trophies"]:
		var r := btn(id)
		icon(r, {"shop": "icon_shop", "skins": "icon_skins", "settings": "icon_settings", "trophies": "icon_trophy"}[id])
		txt({"shop": "Shop", "skins": "Skins", "settings": "Settings", "trophies": "Trophies"}[id], Vector2(r.get_center().x, r.end.y + 16), 18, 5, Color(0.92, 0.94, 1.0))
	if m.show_debug:
		for li in m.batch_report.size():
			txt(m.batch_report[li], Vector2(s.x * 0.5, 84 + li * 22), 16, 5, Color(0.6, 1.0, 0.8))


func draw_pause_button() -> void:
	var r := btn("pause")
	if r.size.x <= 0.0:
		return
	icon(r, "icon_plain")
	var c := r.get_center()
	draw_rect(Rect2(c.x - 9, c.y - 12, 6, 24), Color.WHITE)
	draw_rect(Rect2(c.x + 3, c.y - 12, 6, 24), Color.WHITE)


func draw_pause() -> void:
	var pr: Rect2 = m.pause_panel()
	glass(pr, 36)
	txt("Paused", Vector2(pr.get_center().x, pr.position.y + 58), 44, 7)
	draw_line(Vector2(pr.position.x + 40, pr.position.y + 98), Vector2(pr.end.x - 40, pr.position.y + 98), Color(1, 1, 1, 0.35), 2)
	for id in ["resume", "restart", "home"]:
		var r := btn(id)
		jelly(r, "blue", {"resume": "Resume", "restart": "Restart", "home": "Home"}[id], 30)
	icon(btn("pause_settings"), "icon_settings")


func draw_game_over() -> void:
	if m.dead_t < 0.6 or m.tutorial:
		return
	var s: Vector2 = get_viewport_rect().size
	var dp: Rect2 = m.dead_panel()
	txt("Game Over", Vector2(s.x * 0.5, dp.position.y - 42), 50, 7)
	glass(dp, 40)
	var lx := dp.position.x + 56
	var vx := dp.position.x + 400
	if m.new_best_run:
		txt("NEW BEST!", Vector2(lx, dp.position.y + 46), 22, 6, Color(1.0, 0.87, 0.5), "l")
	var rows := [["Distance", "%s m" % _num(int(m.run_m()))], ["Best distance", "%s m" % _num(int(m.best_m))],
		["Coins", "+%d" % m.coins_run], ["Crystals", "+%d" % m.items_run]]
	for i in rows.size():
		var y := dp.position.y + 100 + i * 56
		txt(rows[i][0], Vector2(lx, y), 27, 5, Color(0.9, 0.93, 1.0), "l")
		txt(rows[i][1], Vector2(vx, y), 29, 7, Color(1.0, 0.86, 0.48), "r")
	coin(Vector2(vx - 110, dp.position.y + 212), 30)
	crystal(Vector2(vx - 100, dp.position.y + 268), 26)
	# dizzy Gappi with stars turning round the head
	if tex.has("dizzy"):
		var dt: Texture2D = tex["dizzy"]
		var h := 270.0
		var w := h * dt.get_size().x / dt.get_size().y
		var gx := dp.end.x - 150
		var top := dp.position.y + 70
		var head := Vector2(gx, top + 18)
		var t := float(Time.get_ticks_msec()) / 1000.0
		var stars := []
		for i in 5:
			var ang := t * 2.2 + i * TAU / 5.0
			stars.append([ang, head + Vector2(cos(ang) * 92, sin(ang) * 20)])
		for st in stars:
			if sin(st[0]) < 0.0:
				star5(st[1], 11, Color(1.0, 0.85, 0.35, 0.85))
		draw_texture_rect(dt, Rect2(gx - w * 0.5, top, w, h), false)
		for st in stars:
			if sin(st[0]) >= 0.0:
				star5(st[1], 13, Color(1.0, 0.88, 0.4))
	jelly(btn("play_again"), "blue", "Play Again", 38)
	jelly(btn("second_life"), "dark", "Second Life (watch ad)", 20)
	jelly(btn("dead_home"), "dark", "Home", 22)


func draw_settings() -> void:
	var s: Vector2 = get_viewport_rect().size
	if m.settings_back == "ready" and tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	var sp: Rect2 = m.settings_panel()
	glass(sp, 42)
	txt("Settings", Vector2(sp.get_center().x, sp.position.y + 50), 40, 7)
	var cr := btn("settings_close")
	icon(cr, "icon_plain")
	var c := cr.get_center()
	draw_line(c + Vector2(-9, -9), c + Vector2(9, 9), Color.WHITE, 4)
	draw_line(c + Vector2(9, -9), c + Vector2(-9, 9), Color.WHITE, 4)
	var first := true
	for b in m.ui_buttons():
		var id: String = b["id"]
		if not id.begins_with("set_"):
			continue
		var r: Rect2 = b["rect"]
		if not first:
			draw_line(Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Color(1, 1, 1, 0.16), 1)
		first = false
		txt(b["label"], Vector2(r.position.x + 10, r.get_center().y), 26, 6, Color.WHITE, "l")
		match id:
			"set_sound":
				segmented(r, m.sound_on)
			"set_vib":
				segmented(r, m.vib_on)
			"set_debug":
				segmented(r, m.show_debug)
			"set_music":
				var sl: Rect2 = m.music_slider(r)
				draw_style_box(sbox(Color(0.8, 0.86, 1.0, 0.2), Color(1, 1, 1, 0.4), 1, 6), sl)
				draw_style_box(sbox(Color(0.55, 0.65, 1.0), Color(0, 0, 0, 0), 0, 6), Rect2(sl.position, Vector2(maxf(sl.size.x * m.music_vol, 12.0), sl.size.y)))
				draw_circle(Vector2(sl.position.x + sl.size.x * m.music_vol, sl.get_center().y), 13, Color.WHITE)
				txt("%d%%" % int(m.music_vol * 100), Vector2(sl.position.x - 18, sl.get_center().y), 18, 5, Color(0.88, 0.9, 1.0), "r", false)
			"set_controls":
				value_pill(r, "Split screen" if m.control_mode == "split" else "Two buttons")
			"set_zone":
				value_pill(r, "%d%%" % int(round(m.dead_zone * 100)), 110)
			"set_layout":
				value_pill(r, "Open", 110)
			"set_tutorial":
				value_pill(r, "Replay", 120)
			"set_lang":
				value_pill(r, "English", 130)
	if m.settings_back == "ready":
		txt("left thumb: jump (hold = higher)   ·   right thumb: hole", Vector2(s.x * 0.5, sp.end.y + 24), 18, 5, Color(0.88, 0.9, 1.0, 0.85))


func draw_skins() -> void:
	var s: Vector2 = get_viewport_rect().size
	if tex.has("bg_home_blur"):
		draw_texture_rect(tex["bg_home_blur"], cover(tex["bg_home_blur"]), false)
	jelly(btn("back"), "dark", "Back", 24)
	txt("Skins", Vector2(s.x * 0.5, 52), 44, 7)
	chip(Rect2(s.x - 194, 28, 170, 46))
	coin(Vector2(s.x - 164, 51), 30)
	txt(_num(m.coins_total), Vector2(s.x - 44, 51), 24, 6, Color.WHITE, "r")
	for d in Tuning.SKINS:
		var id: String = d["id"]
		var r := btn("skin_" + id)
		var acc: Color = d["accent"]
		var owned: bool = m.skins_owned.has(id)
		var worn: bool = m.skin == id
		# dark glass card: the skin stays easy to see; the skin's colour only in the glow and the rim
		draw_style_box(sbox(Color(0, 0, 0, 0), Color(acc.r, acc.g, acc.b, 0.35 if worn else 0.15), 6, 34), r.grow(4))
		draw_style_box(sbox(Color(0.05, 0.06, 0.18, 0.62), Color(acc.r, acc.g, acc.b, 0.95 if worn else 0.55), 3 if worn else 2, 30, 18), r)
		draw_style_box(sbox(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 0, 26), Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, r.size.y * 0.3)))
		draw_circle(r.position + Vector2(r.size.x * 0.5, 190), 92, Color(acc.r, acc.g, acc.b, 0.14))
		draw_circle(r.position + Vector2(r.size.x * 0.5, 190), 60, Color(acc.r, acc.g, acc.b, 0.12))
		var g := gappi_texture(id)
		if g != null:
			var h := 260.0
			var w := h * g.get_size().x / g.get_size().y
			var col := Color.WHITE if owned else Color(0.5, 0.5, 0.62)
			draw_texture_rect(g, Rect2(r.position.x + r.size.x * 0.5 - w * 0.5, r.position.y + 40, w, h), false, col)
		if not owned and tex.has("lock"):
			draw_texture_rect(tex["lock"], Rect2(r.position + Vector2(r.size.x * 0.5 - 34, 140), Vector2(68, 68)), false)
		txt(d["name"], Vector2(r.get_center().x, r.position.y + 336), 32, 7)
		var by := r.end.y - 62
		var br := Rect2(r.position.x + 30, by, r.size.x - 60, 48)
		if worn:
			draw_style_box(sbox(Color(acc.r * 0.35, acc.g * 0.35, acc.b * 0.35, 0.8), Color(acc.r, acc.g, acc.b, 0.9), 2, 24), br)
			txt("Equipped", br.get_center(), 22, 6)
			if tex.has("check"):
				draw_texture_rect(tex["check"], Rect2(r.end.x - 52, r.position.y + 14, 38, 38), false)
		elif owned:
			jelly(br, "blue", "Use", 24)
		elif d.has("coins"):
			jelly(br, "blue", "", 24)
			coin(br.get_center() + Vector2(-34, 0), 28)
			txt(str(d["coins"]), br.get_center() + Vector2(14, 0), 26, 7)
		elif d.has("crystals"):
			draw_style_box(sbox(Color(0.06, 0.07, 0.2, 0.7), Color(1, 1, 1, 0.45), 2, 24), br)
			crystal(br.get_center() + Vector2(-40, 0), 24)
			txt("%d / %d" % [mini(m.items, int(d["crystals"])), int(d["crystals"])], br.get_center() + Vector2(12, 0), 22, 6)


func _num(n: int) -> String:
	## 3466 -> "3,466"
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
