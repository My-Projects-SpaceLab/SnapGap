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


var evo_tab := -1                 # D146: evolution bar grows when the Gappi tab changes
var evo_t0 := 0

func _ready() -> void:
	m = get_parent()
	for n in ["bg_loading", "bg_home", "bg_home_blur", "logo", "dizzy", "btn_primary", "btn_glass",
			"switch_on", "switch_off", "tile", "tile_strong",
			"stand_normal", "stand_gold", "stand_pink", "stand_lilac", "stand_cream", "stand_peach", "btn_play_gold", "btn_play_glass", "btn_play_orb",
			"line_ribbon", "line_plate", "line_bubble", "packs/pack_starter", "packs/pack_noads", "packs/pack_evolve", "packs/pack_galaxy",
			"packs/pack_crystals_20", "packs/pack_crystals_50", "packs/crystal_icon",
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
	while fs > 9 and text_w(s, fs, w) > max_w:
		fs -= 1
	if text_w(s, fs, w) > max_w:          # D146: still too long at the smallest size -> cut with "…", never outside
		while s.length() > 1 and text_w(s + "…", fs, w) > max_w:
			s = s.substr(0, s.length() - 1)
		s = s.strip_edges() + "…"
	txt(s, pos, fs, w, col, align, shadow)


func wrap_lines(s: String, max_w: float, size: int, w := 5) -> Array:
	## D161: the words of s in lines no wider than max_w
	var out = []
	var cur = ""
	for wd in s.split(" "):
		var t = (cur + " " + wd).strip_edges()
		if cur != "" and text_w(t, size, w) > max_w:
			out.append(cur)
			cur = wd
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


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
	var ct = tex.get("packs/crystal_icon")
	if ct != null:
		# D143 owner: the owner's crystal picture everywhere (its glow makes it a little bigger)
		var k = s * 1.55
		draw_texture_rect(ct, Rect2(c - Vector2(k, k) * 0.5, Vector2(k, k)), false, Color(1, 1, 1, a))
		return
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
			elif m.daily_visible():
				draw_daily()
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
		"settings", "skins", "shop", "packs", "trophies", "challenges":
			if m.state == "settings" and not m.rail_mode:
				draw_settings()                    # opened from pause: the old card
			else:
				draw_home()                        # D142: the page sits on the home, next to the rail
				draw_rail_page()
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
		var lh = 136.0 * lerpf(1.0, 0.72, m.rail_ease())
		var lw = lh * lg.get_size().x / lg.get_size().y
		var lx = lerpf(hx, m.play_center().x, m.rail_ease())
		draw_texture_rect(lg, Rect2(lx - lw * 0.5, 90 + 4.0 * sin(t * 1.4), lw, lh), false, Color(1, 1, 1, 1.0 - m.rail_det_k))
	# PLAY: the owner's glass orb; D142: glides toward Gappi (a little smaller) when a rail page is open,
	# hides under an open detail; a slow gold ring pulses out of it
	var pa = 1.0 - m.rail_det_k
	var pc = m.play_center()
	var psz = 176.0 * m.play_scale()
	var pulse = 0.5 + 0.5 * sin(t * 3.0)
	if pa > 0.01:
		var ob = tex.get("btn_play_orb")
		var orb_d = psz * 1.16
		draw_arc(pc, orb_d * 0.62, 0, TAU, 96, Color(1.0, 0.84, 0.42, 0.42 * pa), 2.0, true)     # a thin still ring
		var ph = fmod(t * 0.42, 1.0)
		draw_arc(pc, orb_d * 0.5 * (1.0 + 0.36 * ph), 0, TAU, 96, Color(1.0, 0.84, 0.42, 0.55 * (1.0 - ph) * pa), 2.5, true)
		if ob != null:
			var gs2 = orb_d * (1.0 + 0.015 * pulse)
			draw_texture_rect(card_sharp(ob, gs2), Rect2(pc - Vector2(gs2, gs2) * 0.5, Vector2(gs2, gs2)), false, Color(1, 1, 1, pa))
		else:
			var gt = tex.get("btn_play_glass")
			if gt != null:
				var gs3 = psz * 1.18 * 124.0 / 98.0
				draw_texture_rect(gt, Rect2(pc - Vector2(gs3, gs3) * 0.5, Vector2(gs3, gs3)), false, Color(1, 1, 1, pa))
		txt("PLAY", pc + Vector2(0, 2), int(48 * m.play_scale()), 7, Color(1, 1, 1, pa))
		if m.state == "ready":                  # D150: not under an open page (it slid under Settings)
			draw_next_goal(pc + Vector2(0, psz * 0.79 + 8.0 * m.play_scale()), pa)   # D149: below the gold rings (top edge)
	draw_top_bar(t)
	draw_rail()
	if m.news_on() and not m.daily_visible():
		draw_news()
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
	# D149: replay button (round, a play triangle inside a circle arrow = "watch again")
	var rpb = btn("replay_run")
	if rpb.size.x > 0.0:
		var k3 = kit.get("round")
		var c1 = rpb.get_center()
		if k3 != null:
			draw_texture_rect(k3, Rect2(c1 - Vector2(33, 33), Vector2(66, 66)), false)
		else:
			draw_circle(c1, 36, Color(0.1, 0.1, 0.3, 0.9))
		draw_arc(c1, 17.0, deg_to_rad(-60), deg_to_rad(240), 32, Color.WHITE, 3.0, true)
		var ah = c1 + Vector2(cos(deg_to_rad(-60)), sin(deg_to_rad(-60))) * 17.0
		draw_colored_polygon(PackedVector2Array([ah + Vector2(-7, -4), ah + Vector2(5, -6), ah + Vector2(1, 6)]), Color.WHITE)
		draw_colored_polygon(PackedVector2Array([c1 + Vector2(-5, -8), c1 + Vector2(-5, 8), c1 + Vector2(8, 0)]), GOLD)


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
	var step := 0.075                  # D146 owner: rapid typing (was 0.11)
	var t0 := 0.08
	var shown := 0
	for i in words.size():
		if t >= t0 + i * step:
			shown = i + 1
	var red: bool = gl["col"] == "red"
	var gold: bool = gl["col"] == "gold"
	if not gl.get("stung", false):
		gl["stung"] = true                 # D146 owner: a sharp sting the moment the line lands
		m.play("line_clank" if red and m.sfx.has("line_clank") else ("line_ping" if m.sfx.has("line_ping") else "snap"), 1.0 + randf() * 0.04, 0.0)
		m.haptic(18 if red else 10, 0.5 if red else 0.3)
	if shown > int(gl.get("said", 0)):
		gl["said"] = shown
		m.play("ui_tap", (0.62 if red else (1.4 if gold else 1.0)) + randf() * 0.08, 2.0)
		if shown < words.size():
			m.haptic(4, 0.12)                  # D146 owner: a tiny tick per word (hardly felt)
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
		var fb3 = m.bonus_cells()
		if fb3 > 0 and id in ["magnet", "double", "auto"]:
			# D136: the evolution advantage: gold cells after the 12 (always full, a gift, not bought)
			var gx0 = cx0 + 12 * 31.0 + 3 * 6.0 + 10.0
			draw_line(Vector2(gx0 - 6, cy0 - 1), Vector2(gx0 - 6, cy0 + 18), Color(GOLD.r, GOLD.g, GOLD.b, 0.6), 1.0)
			for c in fb3:
				gold_cell(Rect2(gx0 + c * 31.0, cy0, 27, 17))
			txt(bonus_name(), Vector2(gx0, cy0 - 12), 14, 5, GOLD, "l", false)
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
	txt(cap1(String(b.get("what", ""))), Vector2(dp.get_center().x, dp.position.y + 100), 18, 5, SOFT, "c", false)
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
func bonus_name() -> String:
	## who gave the gold cells: the evolution (D136), the 1,500 m gift (D154), or both
	var parts = []
	if m.form_bonus_cells() > 0:
		parts.append(String(Tuning.FORMS[m.gappi_form()]["name"]).capitalize() + " bonus")
	if m.club_gift:
		parts.append("1,500 m gift")
	return " + ".join(parts)


func draw_club_gift(c: Vector2, size: float) -> void:
	## D154: the 1,500 m surprise: the 3 timed power-ups, each with its +cells in gold
	var ks = ["magnet", "double", "auto"]
	var step = size * 0.62
	for i in ks.size():
		var p = c + Vector2((i - 1) * step, 0)
		draw_circle(p, size * 0.27, Color(0.45, 0.4, 1.0, 0.22))
		var ic = tex.get("power_" + ks[i])
		if ic != null:
			draw_texture_rect(ic, Rect2(p - Vector2(size, size) * 0.21, Vector2(size, size) * 0.42), false)
		if size > 60.0:
			txt("+%d" % Tuning.CLUB_GIFT_CELLS, p + Vector2(size * 0.17, size * 0.2), 22, 7, GOLD, "c")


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
	if size > 2.0 and q["kind"] == "club":
		draw_club_gift(c, size)
	elif size > 2.0:
		draw_badge(String(q.get("art", "")), c, size)
	for i in 10:
		var ang = t * 0.9 + i * TAU / 10.0
		sparkle(c + Vector2(cos(ang) * 190, sin(ang) * 150), 7.0 + (i % 3) * 4.0, clampf(sin(t * 3.0 + i) * 1.3, 0.0, 1.0) * grow)
	var head = "NEW BADGE!" if q["kind"] == "badge" else ("CHALLENGE" if q["kind"] == "challenge" else ("SURPRISE  -  1,500 m CLUB" if q["kind"] == "club" else "SURPRISE"))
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


# ================= D142: Star Rail (home rail + glass pages) =================
const POWER_NAMES = {"magnet": "Magnet", "double": "Double Score", "auto": "Auto Hole", "shield": "Shield", "coins": "Lucky Coins"}
const POWER_INFO = {"magnet": "Pulls coins to you, for longer", "double": "Score and coins x2, for longer",
	"auto": "Perfect holes by themselves, for longer", "shield": "Saves you from one crash", "coins": "Every run pays more coins"}
const PAGE_TITLE = {"shop": "Store", "packs": "Store", "skins": "Gappi", "trophies": "Trophies", "challenges": "Today", "settings": "Settings"}
const GREEN = Color(0.49, 1.0, 0.7)


func glass(r: Rect2, rl := 28, rr := 28, a := 0.68) -> void:
	## D142: the see-through glass of the rail pages (rl / rr: left / right corner radius)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.19, a)
	sb.border_color = Color(1.0, 0.84, 0.42, 0.42)
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = rl
	sb.corner_radius_bottom_left = rl
	sb.corner_radius_top_right = rr
	sb.corner_radius_bottom_right = rr
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 14
	draw_style_box(sb, r)


func ease_in(t: float, dur: float) -> float:
	return ease(clampf(t / dur, 0.0, 1.0), -2.4)


func chevron_btn(r: Rect2) -> void:
	## the panels' close button (it slides the panel back to the right)
	draw_circle(r.get_center(), r.size.x * 0.5, Color(1, 1, 1, 0.06))
	draw_arc(r.get_center(), r.size.x * 0.5, 0, TAU, 40, Color(1.0, 0.84, 0.42, 0.7), 1.5, true)
	var c = r.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(-4, -8), c + Vector2(5, 0), c + Vector2(-4, 8)]), GOLD, 3.0, true)


func plus_dot(c: Vector2, col: Color) -> void:
	draw_circle(c, 11, col)
	draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), Color.WHITE, 2.5)
	draw_line(c + Vector2(0, -5), c + Vector2(0, 5), Color.WHITE, 2.5)


func flame(c: Vector2, s: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.55, -s * 0.1), c + Vector2(s * 0.45, s * 0.55),
		c + Vector2(0, s * 0.8), c + Vector2(-s * 0.45, s * 0.55), c + Vector2(-s * 0.55, -s * 0.1)]), Color(1.0, 0.5, 0.2))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.3), c + Vector2(s * 0.28, s * 0.25), c + Vector2(0, s * 0.62),
		c + Vector2(-s * 0.28, s * 0.25)]), Color(1.0, 0.85, 0.35))


func draw_top_bar(t: float) -> void:
	## D143 owner: compact chips, the number right after its symbol, no empty space
	var tc: Dictionary = m.top_chip_rects()
	var rb: Rect2 = tc["best"]
	var cy = rb.get_center().y
	chip(rb)
	txt("BEST", Vector2(rb.position.x + 18, cy), 15, 6, SOFT, "l")
	txt("%s m" % _num(int(m.best_m)), Vector2(rb.position.x + 26 + text_w("BEST", 15), cy), 22, 6, Color.WHITE, "l")
	var bb: Rect2 = tc["badges"]
	chip(bb)
	icon("trophy", Vector2(bb.position.x + 24, cy), 32)
	var tl: Vector2i = m.prog.total_levels()
	txt("Badges", Vector2(bb.position.x + 44, cy), 15, 6, SOFT, "l")
	txt("%d / %d" % [tl.x, tl.y], Vector2(bb.position.x + 52 + text_w("Badges", 15), cy), 20, 6, GOLD, "l")
	if tc.has("streak"):
		var sr: Rect2 = tc["streak"]
		draw_style_box(sbox(Color(0.07, 0.08, 0.22, 0.6), Color(1.0, 0.55, 0.25, 0.6), 1, 22), sr)
		flame(Vector2(sr.position.x + 22, cy), 12)
		txt("%d-day streak" % int(m.prog.stat("streak")), Vector2(sr.position.x + 38, cy), 17, 6, Color(1.0, 0.85, 0.74), "l")
	var cr: Rect2 = tc["crystals"]
	chip(cr)
	crystal(Vector2(cr.position.x + 22, cy), 22)
	txt(_num(m.items), Vector2(cr.position.x + 40, cy), 22, 6, Color.WHITE, "l")
	if not m.play_only():
		plus_dot(Vector2(cr.end.x - 20, cy), VIOLET)
	var kr: Rect2 = tc["coins"]
	chip(kr)
	var shown = _roll_coins()
	var pop = clampf(coin_pop, 0.0, 1.0)
	coin(Vector2(kr.position.x + 24, cy), 28 * (1.0 + 0.25 * pop))
	txt(_num(int(shown)), Vector2(kr.position.x + 44, cy), int(22 * (1.0 + 0.18 * pop)), 6, Color.WHITE.lerp(GOLD, pop), "l")
	if not m.play_only():
		plus_dot(Vector2(kr.end.x - 20, cy), Color(0.85, 0.62, 0.15))
	if coin_gain_t > 0.0:
		var a = clampf(coin_gain_t, 0.0, 1.0)
		txt("+%s" % _num(coin_gain), Vector2(kr.get_center().x, kr.end.y + 44 - (1.4 - coin_gain_t) * 30.0), 22, 6, Color(GOLD.r, GOLD.g, GOLD.b, a))
	var ha: Rect2 = tc["ad"]
	if m.home_ads_left() > 0 and m.ads_ok():
		# D112 / D143 owner: one small chip under the coins: "+50 coins  ▶ Watch ad"
		var glow = 0.75 + 0.25 * sin(t * 3.0)
		var hy = ha.get_center().y
		draw_style_box(sbox(Color(0.07, 0.08, 0.22, 0.6), Color(1.0, 0.84, 0.42, 0.35), 1, 16), ha)
		coin(Vector2(ha.position.x + 16, hy), 18)
		var t1 = "+%d coins" % Tuning.HOME_AD_COINS
		txt(t1, Vector2(ha.position.x + 30, hy), 16, 6, GOLD, "l", false)
		var x2 = ha.position.x + 40 + text_w(t1, 16)
		icon("play", Vector2(x2 + 8, hy), 18, Color(1, 1, 1, glow))
		txt("Watch ad", Vector2(x2 + 20, hy), 16, 6, Color(1, 1, 1, glow), "l", false)


func draw_rail() -> void:
	var rr: Rect2 = m.rail_rect()
	glass(rr, 47, 47, 0.55)
	var page = m.rail_page() if m.rail_mode and m.state != "ready" else ""
	var items = m.rail_items()
	for k in items.size():
		var it = items[k]
		var r: Rect2 = m.rail_item_rect(k)
		var on = page == it[0]
		if on:
			draw_style_box(sbox(Color(1.0, 0.84, 0.42, 0.95), Color(1, 1, 1, 0.6), 1, 24), r.grow(-2))
		var c = Vector2(r.get_center().x, r.position.y + 34)
		if it[0] == "challenges":
			var ct = badge_tex("challenges")
			if ct != null:
				draw_texture_rect(ct, Rect2(c - Vector2(30, 30), Vector2(60, 60)), false)   # D147: a little bigger
			var done = 0
			for ch in m.prog.challenges:
				if ch["done"]:
					done += 1
			var n = m.prog.challenges.size()
			if n > 0:
				var tag = Rect2(c.x + 6, c.y - 34, 38, 20)
				draw_style_box(sbox(GREEN.darkened(0.25) if done >= n else Color(1.0, 0.33, 0.55), Color(0, 0, 0, 0), 0, 10), tag)
				txt("%d/%d" % [done, n], tag.get_center(), 12, 7, Color.WHITE, "c", false)
		else:
			icon(String(it[2]), c, 64)                     # D147 owner: a little bigger (was 58)
		txt(String(it[1]), Vector2(c.x, r.end.y - 14), 14, 6, Color(0.17, 0.09, 0.33) if on else Color(0.9, 0.88, 1.0), "c", false)


var goal_id := ""                 # D149: the home goal shown now (changes after every game)
var goal_runs := -1


func pick_goal() -> void:
	## D149 owner: the NEXT goal is a different real goal each time (Starpath, Perfects, holes, coins ...):
	## one of the badges you can see, not done yet, picked at random, a little more often the ones you are
	## close to. Never the same one twice in a row.
	var pool: Array = []
	var weights: Array = []
	for b in m.prog.BADGES:
		if b["tab"] == "secret" or b["levels"].size() <= 1 and b["id"] != "starpath" or not m.prog.visible(b):
			continue
		var lv: int = m.prog.level_of(b["id"])
		if lv >= b["levels"].size() or b["id"] == goal_id:
			continue
		var need = float(b["levels"][lv])
		var have = goal_have(b)
		var fr = clampf(have / maxf(need, 1.0), 0.0, 1.0)
		pool.append(b["id"])
		weights.append(0.4 + fr)
	if pool.is_empty():
		goal_id = "starpath"
		return
	var tot = 0.0
	for w in weights:
		tot += w
	var r = randf() * tot
	for i in pool.size():
		r -= weights[i]
		if r <= 0.0:
			goal_id = pool[i]
			return
	goal_id = pool[-1]


func goal_have(b: Dictionary) -> float:
	if b["id"] == "starpath":
		return m.best_m
	if b["stat"] == "crystals":
		return float(m.crystals_ever)
	return m.prog.stat(b["stat"])


func draw_next_goal(c: Vector2, a: float) -> void:
	## D142: always a reason to play: the next badge goal, under PLAY
	## D149 owner: premium: a dark glass pill with a thin gold edge, a gold star, the goal and a slim bar inside
	if goal_id == "" or goal_runs != m.runs_done:
		goal_runs = m.runs_done
		pick_goal()
	var b: Dictionary = m.prog.badge(goal_id)
	if b.is_empty():
		return
	var lv: int = m.prog.level_of(goal_id)
	if lv >= b["levels"].size():
		goal_id = ""
		return
	var need = float(b["levels"][lv])
	var have = minf(goal_have(b), need)
	var fr = clampf(have / maxf(need, 1.0), 0.0, 1.0)
	var k = m.play_scale()
	var fs = int(15 * k) + 1
	var t1 = "NEXT"
	var t2 = String(b["name"])
	var unit = " m" if goal_id == "starpath" else " " + String(b.get("what", ""))
	var t3 = "%s / %s%s" % [_num(int(have)), _num(int(need)), unit]
	var gap = 10.0 * k
	if text_w(t1, fs, 7) + text_w(t2, fs, 6) + text_w(t3, fs, 6) > 430.0 * k:
		t3 = "%s / %s" % [_num(int(have)), _num(int(need))]   # too long: the numbers only
	var tw = text_w(t1, fs, 7) + text_w(t2, fs, 6) + text_w(t3, fs, 6) + gap * 2.0
	var pw = maxf(tw + 64.0 * k, 230.0 * k)
	var ph = 46.0 * k
	var pr = Rect2(c.x - pw * 0.5, c.y, pw, ph)            # c = the top edge (D149)
	premium_pill(pr, a)
	star(Vector2(pr.position.x + 22.0 * k, pr.position.y + ph * 0.38), 7.0 * k, Color(GOLD.r, GOLD.g, GOLD.b, a))
	var ty = pr.position.y + ph * 0.38
	var x = pr.position.x + 38.0 * k
	txt(t1, Vector2(x, ty), fs, 7, Color(GOLD.r, GOLD.g, GOLD.b, a), "l", false)
	x += text_w(t1, fs, 7) + gap
	txt(t2, Vector2(x, ty), fs, 6, Color(1.0, 0.96, 0.88, a), "l", false)
	x += text_w(t2, fs, 6) + gap
	txt(t3, Vector2(x, ty), fs, 6, Color(SOFT.r, SOFT.g, SOFT.b, a), "l", false)
	# the slim bar along the bottom of the pill (gold fill with a soft moving shine)
	var br = Rect2(pr.position.x + 22.0 * k, pr.end.y - 12.0 * k, pw - 44.0 * k, 4.0 * k)
	draw_style_box(sbox(Color(1, 1, 1, 0.12 * a), Color(0, 0, 0, 0), 0, 2), br)
	if fr > 0.0:
		var fw = maxf(br.size.x * fr, 4.0 * k)
		draw_style_box(sbox(Color(GOLD.r, GOLD.g, GOLD.b, a), Color(0, 0, 0, 0), 0, 2), Rect2(br.position, Vector2(fw, br.size.y)))
		var sh = fmod(Time.get_ticks_msec() / 1000.0 * 0.35, 1.4) - 0.2
		var sx = br.position.x + fw * sh
		if sh > 0.0 and sh < 1.0:
			draw_style_box(sbox(Color(1, 1, 1, 0.55 * a), Color(0, 0, 0, 0), 0, 2), Rect2(Vector2(sx - 9.0 * k, br.position.y), Vector2(18.0 * k, br.size.y)))


func premium_pill(r: Rect2, a := 1.0) -> void:
	## D149 owner: the premium glass pill (same family as the in-run tip): dark glass, thin gold edge,
	## a soft top light and a shadow
	var sb = sbox(Color(0.05, 0.03, 0.12, 0.74 * a), Color(1.0, 0.84, 0.42, 0.78 * a), 1, int(r.size.y * 0.5))
	sb.shadow_color = Color(0, 0, 0, 0.38 * a)
	sb.shadow_size = 10
	draw_style_box(sb, r)
	var hl = Rect2(r.position.x + r.size.y * 0.4, r.position.y + 2.0, r.size.x - r.size.y * 0.8, r.size.y * 0.42)
	draw_style_box(sbox(Color(1, 1, 1, 0.06 * a), Color(0, 0, 0, 0), 0, int(hl.size.y * 0.5)), hl)


func star(c: Vector2, rr: float, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in 10:
		var r2 = rr if i % 2 == 0 else rr * 0.43
		var an = -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(an), sin(an)) * r2)
	draw_colored_polygon(pts, col)


func draw_news() -> void:
	## D149 owner: the news bar in the same premium glass pill (gold edge, gold horn, close button)
	var r: Rect2 = m.news_rect()
	premium_pill(r, 1.0)
	var c = Vector2(r.position.x + 30, r.get_center().y)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -5), c + Vector2(2, -5), c + Vector2(12, -13), c + Vector2(12, 13), c + Vector2(2, 5), c + Vector2(-10, 5)]), GOLD)
	txt_fit(Tuning.NEWS, Vector2(r.position.x + 54, r.get_center().y), r.size.x - 100, 18, 6, Color(1.0, 0.96, 0.88), "l", false)
	draw_circle(Vector2(r.end.x - 25, r.get_center().y), 14, Color(1, 1, 1, 0.08))
	txt("✕", Vector2(r.end.x - 25, r.get_center().y), 16, 6, SOFT)


# ---------- the page: list (with tabs) + detail to its left ----------
func draw_rail_page() -> void:
	var page = m.rail_page()
	var lr: Rect2 = m.rail_list_rect()
	var ol = (1.0 - ease_in(m.rail_open_t, 0.35)) * 70.0
	var has_det = m.rail_sel != ""
	if has_det:
		var dr: Rect2 = m.rail_detail_rect()
		var od = (1.0 - ease_in(m.rail_det_t, 0.32)) * dr.size.x * 0.6
		var d2 = Rect2(dr.position + Vector2(od + ol, 0), dr.size)
		glass(d2, 28, 0, 0.86)
		draw_set_transform(Vector2(od + ol, 0))
		chevron_btn(btn("rd_close"))
		match page:
			"shop":
				draw_power_detail(dr)
			"skins":
				draw_skin_detail(dr)
			"trophies":
				draw_badge_detail(dr)
			"settings":
				draw_setting_detail(dr)
		draw_set_transform(Vector2.ZERO)
	var l2 = Rect2(lr.position + Vector2(ol, 0), lr.size)
	glass(l2, 0 if has_det else 28, 28, 0.74)
	if has_det:
		draw_line(Vector2(l2.position.x, l2.position.y + 18), Vector2(l2.position.x, l2.end.y - 18), Color(1.0, 0.84, 0.42, 0.25), 1.0)
	draw_set_transform(Vector2(ol, 0))
	chevron_btn(btn("rail_close"))
	txt(PAGE_TITLE.get(m.state, ""), Vector2(lr.position.x + 72, lr.position.y + 36), 28, 7, Color.WHITE, "l")
	var tabs = m.rail_tabs()
	var tr: Array = m.rail_tab_rects()
	var ti: int = m.rail_tab_i()
	for i in tabs.size():
		var r: Rect2 = tr[i]
		var on = i == ti
		draw_style_box(sbox(GOLD if on else Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 0, 19), r)
		var locked = page == "skins" and not m.form_unlocked(i)
		var label = String(tabs[i])
		txt(label, r.get_center() + Vector2(-8 if locked else 0, 0), 16, 6, Color(0.17, 0.09, 0.33) if on else Color(0.9, 0.88, 1.0), "c", false)
		if locked:
			icon("lock", Vector2(r.end.x - 16, r.get_center().y), 20)
	var cr: Rect2 = m.rail_content_rect()
	if page == "skins":
		draw_evolution_bar(Rect2(lr.position.x + 18, lr.position.y + 120, lr.size.x - 36, 52))
	var cards: Array = m.rail_cards()
	var hidden_more = false
	var sc: float = m.rail_shown_scroll()
	for i in cards.size():
		var c: Dictionary = cards[i]
		var r: Rect2 = c["rect"]
		r.position += cr.position - Vector2(0, sc)
		if r.position.y < cr.position.y - 2.0 or r.end.y > cr.end.y + 2.0:
			if r.position.y >= cr.position.y:
				hidden_more = true
			continue
		r.position.y += (1.0 - ease_in(m.rail_open_t - i * 0.035, 0.3)) * 18.0
		match page:
			"shop":
				if c["key"] == "restore":
					txt("Restore purchases", r.get_center(), 16, 5, SOFT, "c", false)
					draw_line(Vector2(r.get_center().x - 70, r.get_center().y + 12), Vector2(r.get_center().x + 70, r.get_center().y + 12), Color(1, 1, 1, 0.25), 1.0)
				elif m.rail_tab_i() == 0:
					draw_power_card(r, c["key"])
				else:
					draw_pack_card(r, c["key"])
			"skins":
				draw_skin_card(r, c["key"])
			"trophies":
				draw_trophy_card(r, c["key"])
			"settings":
				if String(c["key"]).begins_with("guide_"):
					draw_guide_row(r, c["key"])
				else:
					draw_setting_row(r, c["key"])
			"challenges":
				if c["key"] == "daily":
					draw_daily_row(r)
				else:
					draw_challenge_row(r, int(c["key"]))
	if page == "challenges" and not m.prog.challenges.is_empty():
		var done = 0
		for ch in m.prog.challenges:
			if ch["done"]:
				done += 1
		var fy = cr.position.y + m.prog.challenges.size() * 84.0 + 14.0 - sc
		if fy > cr.position.y and fy < cr.end.y:
			coin(Vector2(cr.position.x + 14, fy), 20)
			txt("Finish all %d: +%d coins" % [m.prog.challenges.size(), Progress.ALL_DONE_BONUS] if done < m.prog.challenges.size() else "All done! New challenges tomorrow", Vector2(cr.position.x + 30, fy), 16, 6, GOLD, "l", false)
	elif page == "challenges":
		txt_wrap("Play a game to get today's 5 challenges", Vector2(cr.position.x + 10, cr.position.y + 20), cr.size.x - 20, 18, 6, SOFT, 22.0)
	if hidden_more:
		txt("▼ more", Vector2(cr.get_center().x, cr.end.y + 2), 13, 5, Color(1, 1, 1, 0.55), "c", false)
	if sc > 0.0:
		txt("▲", Vector2(cr.end.x - 10, cr.position.y - 8), 12, 5, Color(1, 1, 1, 0.55), "c", false)
	draw_set_transform(Vector2.ZERO)
	# a light sweeps once across the new page
	var sw = m.rail_open_t / 0.9
	if sw < 1.0:
		var x = l2.position.x + l2.size.x * (sw * 1.6 - 0.3)
		var x0 = clampf(x, l2.position.x, l2.end.x)
		var x1 = clampf(x + 90.0, l2.position.x, l2.end.x)
		if x1 > x0 + 1.0:
			draw_rect(Rect2(x0, l2.position.y + 2, x1 - x0, l2.size.y - 4), Color(1, 1, 1, 0.05 * (1.0 - sw)))


func draw_evolution_bar(r: Rect2) -> void:
	## D146 owner: centered bar, the 3 forms at equal steps. Real progress is filled (sky); the tab you
	## picked lights the path up to that form (gold), growing in when you switch tab.
	var forms = Tuning.FORMS
	var n = forms.size()
	var sel: int = clampi(m.rail_tab_i(), 0, n - 1)
	if sel != evo_tab:
		evo_tab = sel
		evo_t0 = Time.get_ticks_msec()
	var grow = ease_in(clampf(float(Time.get_ticks_msec() - evo_t0) / 450.0, 0.0, 1.0), 0.5)
	txt("EVOLUTION", Vector2(r.position.x, r.position.y + 6), 14, 7, GOLD, "l", false)
	crystal(Vector2(r.end.x - text_w("%d" % m.crystals_ever, 14, 6) - 16, r.position.y + 6), 12)
	txt("%d" % m.crystals_ever, Vector2(r.end.x, r.position.y + 6), 14, 6, Color.WHITE, "r", false)
	var pad = 46.0                                    # equal room on both sides for the names
	var x0 = r.position.x + pad
	var x1 = r.end.x - pad
	var y = r.position.y + 32
	var node_x = func(i: int) -> float:
		return lerpf(x0, x1, float(i) / float(n - 1))
	# real progress along equal segments
	var pos = 0.0
	for i in range(1, n):
		var a0 = float(forms[i - 1]["items"])
		var a1 = float(forms[i]["items"])
		pos += clampf((float(m.crystals_ever) - a0) / maxf(a1 - a0, 1.0), 0.0, 1.0)
	var fill_x = lerpf(x0, x1, pos / float(n - 1))
	var lane = Rect2(x0, y - 5, x1 - x0, 10)
	draw_style_box(sbox(Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.08), 1, 5), lane)
	# the picked form's path (gold glow under the fill)
	var tx = lerpf(x0, node_x.call(sel), grow)
	if sel > 0 and tx > x0 + 1.0:
		draw_style_box(sbox(Color(1.0, 0.84, 0.42, 0.28), GOLD, 1, 5), Rect2(x0, y - 5, tx - x0, 10))
	if fill_x > x0 + 1.0:
		draw_style_box(sbox(SKY.lerp(VIOLET, 0.3), Color(0, 0, 0, 0), 0, 4), Rect2(x0, y - 3, fill_x - x0, 6))
	for i in n:
		var c = Vector2(node_x.call(i), y)
		var got = m.form_unlocked(i)
		var on = i == sel
		var rad = 11.0 if on else 8.0
		if on:
			draw_circle(c, rad + 6.0, Color(1.0, 0.84, 0.42, 0.18 + 0.1 * grow))
		draw_circle(c, rad, (SKY.lerp(VIOLET, 0.3) if got else Color(0.22, 0.19, 0.36)))
		draw_arc(c, rad, 0, TAU, 28, GOLD if on else Color(1, 1, 1, 0.55), 2.0 if on else 1.5, true)
		if got and i > 0:
			draw_polyline(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(-1, 3), c + Vector2(4, -3)]), Color.WHITE, 2.0, true)
		elif not got:
			icon("lock", c, 12)
		var nm = String(forms[i]["name"]).capitalize()
		txt(nm, Vector2(c.x, y + 22), 13, 7 if on else 6, GOLD if on else (Color.WHITE if got else SOFT), "c", false)
		if i > 0:
			var need = int(forms[i]["items"])
			txt("Unlocked" if got else "%d / %d" % [mini(m.crystals_ever, need), need], Vector2(c.x, y + 37), 11, 5, SOFT if not on else Color(1.0, 0.9, 0.7), "c", false)


func card_bg(r: Rect2, on: bool, dim := false) -> void:
	draw_style_box(sbox(Color(1.0, 0.84, 0.42, 0.13) if on else Color(1, 1, 1, 0.035 if dim else 0.06), GOLD if on else Color(1, 1, 1, 0.14), 2 if on else 1, 18), r)


func cells_row(pos: Vector2, lvl: int, total: int, bonus: int, cw: float, ch: float, nxt := true) -> void:
	## D143 owner: neat cells in one line: bought (sky), the next one glows (what the price buys), the
	## rest dark, then the evolution bonus (gold, a gift). Groups of 3 have a small gap.
	var t = float(Time.get_ticks_msec()) / 1000.0
	var x = pos.x
	var rad = int(minf(cw, ch) * 0.35)
	for c in total:
		var cr = Rect2(x, pos.y, cw, ch)
		if c < lvl:
			draw_style_box(sbox(Color(0.37, 0.83, 1.0), Color(0, 0, 0, 0), 0, rad), cr)
			draw_line(cr.position + Vector2(2, 2), Vector2(cr.end.x - 2, cr.position.y + 2), Color(1, 1, 1, 0.45), 1.0)
		elif c == lvl and nxt:
			var g = 0.5 + 0.5 * sin(t * 4.0)
			draw_style_box(sbox(Color(0.37, 0.83, 1.0, 0.16 + 0.3 * g), Color(0.6, 0.92, 1.0, 0.7 + 0.3 * g), 1, rad), cr)
		else:
			draw_style_box(sbox(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, rad), cr)
		x += cw + 3.0 + (4.0 if c % 3 == 2 else 0.0)
	if bonus > 0:
		x += 4.0
		for c in bonus:
			gold_cell(Rect2(x, pos.y, cw, ch))
			x += cw + 3.0


func cells_w(total: int, bonus: int, cw: float) -> float:
	return total * (cw + 3.0) + (total / 3) * 4.0 + (4.0 + bonus * (cw + 3.0) if bonus > 0 else 0.0)


func draw_power_card(r: Rect2, k: String) -> void:
	## one power-up per row: picture, name, what it does, its cells in one line, the price
	var on = m.rail_sel == k
	var open = m.store_open(k)
	card_bg(r, on, not open)
	var ic = tex.get("power_" + k)
	var c = Vector2(r.position.x + 40, r.get_center().y)
	if k == "coins":
		coin(c, 50)
	elif ic != null:
		draw_texture_rect(ic, Rect2(c - Vector2(32, 32), Vector2(64, 64)), false, Color.WHITE if open else Color(0.4, 0.4, 0.5))
	var tx = r.position.x + 82
	var lvl = int(m.upgrades.get(k, 0))
	var right = r.end.x - 108
	txt_fit(POWER_NAMES[k], Vector2(tx, r.position.y + 20), right - tx, 18, 7, Color.WHITE if open else SOFT, "l")
	txt_fit(POWER_INFO[k], Vector2(tx, r.position.y + 40), right - tx, 13, 5, SOFT, "l")
	if not open:
		icon("lock", Vector2(r.end.x - 90, r.get_center().y), 26)
		txt_fit(m.store_lock_text(k), Vector2(r.end.x - 74, r.get_center().y), 66, 12, 5, SOFT, "l")
		cells_row(Vector2(tx, r.position.y + 56), 0, Tuning.UPGRADE_CELLS, 0, 9.0, 11.0, false)
		return
	var bonus = m.bonus_cells() if k in ["magnet", "double", "auto"] else 0
	cells_row(Vector2(tx, r.position.y + 56), lvl, Tuning.UPGRADE_CELLS, bonus, 9.0, 11.0)
	var pr = Rect2(r.end.x - 100, r.get_center().y - 18, 88, 36)
	if lvl >= Tuning.UPGRADE_CELLS:
		draw_style_box(sbox(Color(1.0, 0.84, 0.42, 0.18), GOLD, 1, 18), pr)
		txt("MAX", pr.get_center(), 16, 7, GOLD, "c", false)
	else:
		var price = m.upgrade_price(k, lvl)
		var can = m.coins_total >= price
		draw_style_box(sbox(Color(1, 1, 1, 0.06), GOLD if can else Color(1, 1, 1, 0.16), 1, 18), pr)
		coin(Vector2(pr.position.x + 16, pr.get_center().y), 18)
		txt(_num(price), Vector2(pr.position.x + 28, pr.get_center().y), 15, 7, GOLD if can else SOFT, "l", false)


func draw_power_detail(dr: Rect2) -> void:
	var k = m.rail_sel
	var cx = dr.get_center().x
	txt(POWER_NAMES.get(k, ""), Vector2(cx, dr.position.y + 38), 26, 7)
	var ic = tex.get("power_" + k)
	var c = Vector2(cx, dr.position.y + 140)
	draw_circle(c, 74, Color(0.45, 0.4, 1.0, 0.12))
	if k == "coins":
		coin(c, 110)
	elif ic != null:
		draw_texture_rect(ic, Rect2(c - Vector2(66, 66), Vector2(132, 132)), false)
	txt_wrap(POWER_INFO.get(k, ""), Vector2(dr.position.x + 30, dr.position.y + 232), dr.size.x - 60, 17, 5, Color(0.9, 0.88, 1.0), 21.0)
	var lvl = int(m.upgrades.get(k, 0))
	var bonus = m.bonus_cells() if k in ["magnet", "double", "auto"] else 0
	var cwd = clampf((dr.size.x - 60.0 - 40.0) / (Tuning.UPGRADE_CELLS + bonus + 1.0) - 3.0, 10.0, 18.0)
	var total_w = cells_w(Tuning.UPGRADE_CELLS, bonus, cwd)
	cells_row(Vector2(cx - total_w * 0.5, dr.position.y + 290), lvl, Tuning.UPGRADE_CELLS, bonus, cwd, 16.0, m.store_open(k))
	txt("Level %d / %d" % [lvl, Tuning.UPGRADE_CELLS], Vector2(cx, dr.position.y + 326), 16, 6, GOLD, "c", false)
	var y = dr.position.y + 360
	var lines = []
	match k:
		"shield":
			lines = ["Cells 1-6: a gentler save", "Cells 7-12: it may hold one more hit"]
		"coins":
			lines = ["Now: +%d%% coins every run" % int(round(lvl * Tuning.LUCKY_PER_LEVEL * 100.0)), "Each cell: +%d%%" % int(round(Tuning.LUCKY_PER_LEVEL * 100.0))]
		_:
			lines = ["Every cell makes it last longer"]
			if bonus > 0:
				lines.append("Gold cells: " + bonus_name())
	for l in lines:
		txt_fit(String(l), Vector2(cx, y), dr.size.x - 50, 15, 5, SOFT, "c")
		y += 22
	var ar = btn("rd_act")
	if not m.store_open(k):
		pill(ar, "dark", "", 22)
		icon("lock", ar.get_center() + Vector2(-90, 0), 26)
		txt_fit(m.store_lock_text(k), ar.get_center() + Vector2(-72, 0), ar.size.x - 70, 17, 6, Color.WHITE, "l")
	elif lvl >= Tuning.UPGRADE_CELLS:
		pill(ar, "dark", "MAX", 24)
	else:
		var price = m.upgrade_price(k, lvl)
		pill(ar, "primary" if m.coins_total >= price else "dark", "", 24)
		txt("Upgrade", ar.get_center() + Vector2(-20, 0), 22, 7, Color.WHITE, "r")
		coin(ar.get_center() + Vector2(4, 0), 26)
		txt(_num(price), ar.get_center() + Vector2(22, 0), 22, 7, GOLD if m.coins_total >= price else Color.WHITE, "l")


func gift_box(c: Vector2, s: float, col: Color) -> void:
	## a skin in a box: wrapped in the fur colour, a ribbon, a "?"
	var r = Rect2(c - Vector2(s * 0.5, s * 0.38), Vector2(s, s * 0.76))
	draw_style_box(sbox(col, col.lightened(0.35), 2, int(s * 0.12)), r)
	draw_rect(Rect2(c.x - s * 0.07, r.position.y, s * 0.14, r.size.y), Color(1.0, 0.84, 0.42))
	draw_rect(Rect2(r.position.x, c.y - s * 0.07, r.size.x, s * 0.14), Color(1.0, 0.84, 0.42))
	draw_circle(Vector2(c.x - s * 0.12, r.position.y - s * 0.04), s * 0.11, Color(1.0, 0.84, 0.42))
	draw_circle(Vector2(c.x + s * 0.12, r.position.y - s * 0.04), s * 0.11, Color(1.0, 0.84, 0.42))


func no_ads_mark(c: Vector2, s: float) -> void:
	draw_circle(c, s * 0.5, Color(0.12, 0.1, 0.3))
	draw_arc(c, s * 0.5, 0, TAU, 40, Color(1.0, 0.4, 0.5), 3.0, true)
	txt("AD", c, int(s * 0.36), 7, Color.WHITE, "c", false)
	draw_line(c + Vector2(-s * 0.35, s * 0.35), c + Vector2(s * 0.35, -s * 0.35), Color(1.0, 0.4, 0.5), 3.5)


func pack_items(p: Dictionary) -> Array:
	## what a pack gives, as [kind, amount text]: coins, crystals, skins, no ads, evolution
	var out = []
	if p.get("evolve", false):
		out.append(["evolve", "The next evolution"])
	if p.get("no_ads", false):
		out.append(["noads", "No ads"])
	if int(p.get("skins", 0)) > 0:
		out.append(["skin", "%d skin%s" % [int(p["skins"]), "s" if int(p["skins"]) > 1 else ""]])
	if p.get("evolve", false):
		out.append(["skin", "Its first skin"])
	if int(p.get("crystals", 0)) > 0:
		out.append(["crystal", _num(int(p["crystals"]))])
	if int(p.get("coins", 0)) > 0:
		out.append(["coin", _num(int(p["coins"]))])
	return out


func item_icon(kind: String, c: Vector2, s: float) -> void:
	match kind:
		"coin":
			var t = badge_tex("treasury_5")
			if t != null and s > 40:
				draw_texture_rect(t, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
			else:
				coin(c, s * 0.8)
		"crystal":
			crystal(c + Vector2(-s * 0.12, s * 0.06), s * 0.7)
			crystal(c + Vector2(s * 0.16, -s * 0.04), s * 0.82)
		"skin":
			gift_box(c, s * 0.78, Color(1.0, 0.55, 0.72))
		"noads":
			no_ads_mark(c, s * 0.8)
		"evolve":
			var g = form_tex("stand", "gapster")
			if g == null:
				var t2 = load("res://art/forms/gapster_stand.png")
				g = t2 if t2 is Texture2D else null
			if g != null:
				var h = s * 1.1
				var w = h * g.get_size().x / g.get_size().y
				draw_texture_rect(g, Rect2(c.x - w * 0.5, c.y - h * 0.55, w, h), false)


func pack_def(id: String) -> Dictionary:
	for p in Tuning.PACKS:
		if p["id"] == id:
			return p
	for p in Tuning.CRYSTAL_PACKS:
		if p["id"] == id:
			return p
	return {}


func perk_icon(kind: String, c: Vector2, s: float) -> void:
	match kind:
		"coin":
			coin(c, s * 0.9)
		"crystal":
			crystal(c, s * 0.8)
		"skin":
			gift_box(c, s * 0.8, Color(1.0, 0.45, 0.62))
		"noads":
			draw_circle(c, s * 0.42, Color(0.12, 0.1, 0.3))
			draw_arc(c, s * 0.42, 0, TAU, 32, Color(1.0, 0.4, 0.5), 2.0, true)
			draw_line(c + Vector2(-s * 0.3, s * 0.3), c + Vector2(s * 0.3, -s * 0.3), Color(1.0, 0.4, 0.5), 2.5)
		"evolve":
			crystal(c, s * 0.8)
		"gold":
			gold_cell(Rect2(c - Vector2(s * 0.42, s * 0.22), Vector2(s * 0.84, s * 0.44)))
		_:
			star5(c, s * 0.42, GOLD)


func draw_pack_card(r: Rect2, id: String) -> void:
	## D143 owner: the whole offer on one card: the owner's big picture, a ribbon, a line that sells it,
	## each thing inside with its symbol, the price (or Owned)
	var p = pack_def(id)
	var owned = m.packs_owned.has(id) and not p.get("consumable", false)
	var best = String(p.get("tag", "")) in ["BEST VALUE", "MEGA PACK"]
	draw_style_box(sbox(Color(0.45, 0.3, 1.0, 0.2) if best else Color(1, 1, 1, 0.06), GOLD if best else Color(1, 1, 1, 0.18), 2 if best else 1, 20), r)
	var pic = tex.get("packs/" + String(p.get("art", "")))
	var box = Rect2(r.position.x + 10, r.position.y + 12, 124, r.size.y - 24)
	draw_style_box(sbox(Color(0.55, 0.45, 1.0, 0.16), Color(1, 1, 1, 0.1), 1, 16), box)
	if pic != null:
		var k = minf(box.size.x / pic.get_size().x, box.size.y / pic.get_size().y) * 1.04
		var sz = pic.get_size() * k
		draw_texture_rect(card_sharp(pic, sz.y), Rect2(box.get_center() - sz * 0.5, sz), false)
	if p.has("tag"):
		var tg = String(p["tag"])
		var tw = text_w(tg, 11, 7) + 18
		var tgr = Rect2(r.position.x - 4, r.position.y - 7, tw, 20)
		draw_style_box(sbox(Color(1.0, 0.31, 0.55) if best else Color(0.45, 0.4, 1.0), Color(1, 1, 1, 0.55), 1, 10), tgr)
		txt(tg, tgr.get_center(), 11, 7, Color.WHITE, "c", false)
	var tx = box.end.x + 14
	var tw2 = r.end.x - 126 - tx
	txt_fit(String(p.get("name", "")).to_upper(), Vector2(tx, r.position.y + 24), tw2, 20, 7, GOLD, "l", true)
	txt_fit(String(p.get("sub", "")), Vector2(tx, r.position.y + 44), tw2, 14, 6, Color(0.92, 0.9, 1.0), "l")
	var perks: Array = p.get("perks", [])
	var y = r.position.y + 64
	for pk in perks:
		if y > r.end.y - 10:
			break
		perk_icon(String(pk[0]), Vector2(tx + 10, y), 22)
		txt_fit(String(pk[1]), Vector2(tx + 26, y), r.end.x - 20 - tx - 26, 13, 6, Color.WHITE, "l")
		y += 18
	var pr = Rect2(r.end.x - 118, r.position.y + 14, 104, 44)
	if owned:
		draw_style_box(sbox(Color(0.13, 0.55, 0.55), Color(0.6, 1.0, 0.95, 0.8), 2, 22), pr)
		icon("check", Vector2(pr.position.x + 22, pr.get_center().y), 22)
		txt("OWNED", Vector2(pr.position.x + 36, pr.get_center().y), 16, 7, Color.WHITE, "l", false)
	else:
		draw_style_box(sbox(Color(0.98, 0.76, 0.24), Color(1, 1, 1, 0.75), 2, 22), pr)
		var price = m.billing.price(id, String(p.get("price", ""))) if m.billing != null else String(p.get("price", ""))
		txt(price, pr.get_center(), 20, 7, Color(0.24, 0.12, 0.02), "c", false)
		if p.get("consumable", false):
			txt("buy again anytime", Vector2(pr.get_center().x, pr.end.y + 12), 11, 5, SOFT, "c", false)


func skin_status(id: String) -> Array:
	## [text, colour, kind] for a skin: equipped / owned / price / locked
	var d = m.skin_def(id)
	var sf = m.skin_form(id)
	if not m.form_unlocked(sf):
		if id == String(Tuning.FORM_SKINS[sf][0]["id"]):
			return ["%d / %d" % [mini(m.crystals_ever, int(Tuning.FORMS[sf]["items"])), int(Tuning.FORMS[sf]["items"])], Color(0.82, 0.75, 1.0), "crystal"]
		return ["%s first" % String(Tuning.FORMS[sf]["name"]).capitalize(), SOFT, "lock"]
	if m.current_skin() == id and m.gappi_form() == sf:
		return ["Equipped", GREEN, "check"]
	if m.skin_owned(id):
		return ["Owned", Color(0.85, 0.85, 1.0), ""]
	if d.has("coins"):
		return [_num(int(d["coins"])), GOLD, "coin"]
	if d.has("crystals"):
		return [str(int(d["crystals"])), Color(0.82, 0.75, 1.0), "crystal"]
	return ["At %d crystals" % int(d.get("unlock", 0)), Color(0.82, 0.75, 1.0), "lock"]


func skin_pic(id: String):
	var g = form_tex("stand", id) if m.skin_form(id) > 0 else null
	if m.skin_form(id) > 0:
		var base = ["", "gapster", "gaplord"][m.skin_form(id)]
		var n = "%s_stand" % base if id == base else "%s_stand_%s" % [base, id.substr(base.length() + 1)]
		if not forms.has(n):
			var t = load("res://art/forms/%s.png" % n)
			forms[n] = m.smooth_tex(t) if t is Texture2D else null
		g = forms[n]
	if g == null:
		g = gappi_tex(id)
	return g


func draw_skin_card(r: Rect2, id: String) -> void:
	var d = m.skin_def(id)
	var st = skin_status(id)
	var have = m.skin_owned(id) and m.form_unlocked(m.skin_form(id))
	card_bg(r, m.rail_sel == id)
	var g = skin_pic(id)
	if g != null:
		var h = r.size.y - 14.0
		var w = h * g.get_size().x / g.get_size().y
		if w > 78.0:
			w = 78.0
			h = w * g.get_size().y / g.get_size().x
		var gr = Rect2(r.position.x + 12 + (78 - w) * 0.5, r.get_center().y - h * 0.5, w, h)
		draw_texture_rect(g, gr, false, Color.WHITE if have else Color(0.42, 0.42, 0.55))
		if not have:
			icon("lock", gr.get_center(), 30)
	var tx = r.position.x + 100
	txt_fit(String(d.get("name", "")), Vector2(tx, r.position.y + 30), r.end.x - tx - 8, 18, 7, Color.WHITE, "l")
	var sy = r.position.y + 60
	match String(st[2]):
		"coin":
			coin(Vector2(tx + 9, sy), 18)
			txt(String(st[0]), Vector2(tx + 22, sy), 16, 6, st[1], "l", false)
		"crystal":
			crystal(Vector2(tx + 8, sy), 18)
			txt(String(st[0]), Vector2(tx + 20, sy), 16, 6, st[1], "l", false)
		"check":
			icon("check", Vector2(tx + 10, sy), 22)
			txt(String(st[0]), Vector2(tx + 24, sy), 16, 6, st[1], "l", false)
		_:
			txt_fit(String(st[0]), Vector2(tx, sy), r.end.x - tx - 8, 15, 6, st[1], "l")


func draw_skin_detail(dr: Rect2) -> void:
	var id = m.rail_sel
	var d = m.skin_def(id)
	var sf = m.skin_form(id)
	var have = m.skin_owned(id) and m.form_unlocked(sf)
	var cx = dr.get_center().x
	# D143 owner: why it is worth it, in short lines with a symbol
	# D161 owner: each perk = a gold heading + one line under it (wraps). Entries: [icon, heading, line]
	var perks = []
	if sf == 1:
		perks = [["gold", "", "Magnet, Double and Auto Hole last longer"], ["coin", "", "The magnet pulls from further away"]]
	elif sf == 2:
		for pl in Tuning.FORM_POWER_LINES.get(2, []):
			perks.append(["star", pl[0], pl[1]])
	elif id != "normal":
		perks = [["skin", "", "A new look for Gappi, everywhere"]]
	var sk_lines = []
	for pl in Tuning.SKIN_PERK_LINES.get(id, []):
		sk_lines.append(["star", pl[0], pl[1]])
	if not sk_lines.is_empty():
		perks = sk_lines + (perks if sf == 0 else perks.slice(0, 1))
	# D161: the perk block height; the picture gets smaller when the lines need the room
	var line_fs0 = 13 if perks.size() > 3 else 14
	var perk_need = 0.0
	for pk in perks:
		if String(pk[1]) != "":
			perk_need += 19 + 4 + wrap_lines(String(pk[2]), dr.size.x - 80, line_fs0, 5).size() * (line_fs0 + 3)
		else:
			perk_need += 22
	if int(Tuning.FORM_BONUS_CELLS.get(sf, 0)) > 0:
		perk_need += 34
	var room_top = btn("rd_act").position.y - 10 - perk_need - 42
	var foot = Vector2(cx, minf(dr.position.y + clampf(dr.size.y * 0.56, 330.0, 460.0), room_top))
	var pic_h = clampf(foot.y + 10 - (dr.position.y + 80), 120.0, 250.0)
	var acc: Color = d.get("accent", Color.WHITE)
	draw_set_transform(foot + Vector2(m.rail_det_t * 0.0, 0), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 120, Color(acc.r, acc.g, acc.b, 0.16))
	draw_circle(Vector2.ZERO, 76, Color(acc.r, acc.g, acc.b, 0.18))
	draw_set_transform(Vector2.ZERO)
	var g = skin_pic(id)
	if g != null:
		var h = pic_h
		var w = h * g.get_size().x / g.get_size().y
		if w > dr.size.x - 60:
			w = dr.size.x - 60
			h = w * g.get_size().y / g.get_size().x
		draw_texture_rect(card_sharp(g, h * 1.5), Rect2(foot.x - w * 0.5, foot.y + 10 - h, w, h), false, Color.WHITE if have else Color(0.42, 0.42, 0.55))
		if not have:
			icon("lock", foot + Vector2(0, -h * 0.5), 64)
	txt(String(d.get("name", "")), Vector2(cx, dr.position.y + 38), 26, 7)
	txt(String(Tuning.FORMS[sf]["name"]).capitalize(), Vector2(cx, dr.position.y + 66), 15, 5, SOFT, "c", false)
	var fb = int(Tuning.FORM_BONUS_CELLS.get(sf, 0))
	var y = foot.y + 42
	if fb > 0:
		var pr = Rect2(cx - 130, y - 15, 260, 30)
		draw_style_box(sbox(Color(0.16, 0.1, 0.03, 0.92), GOLD, 2, 15), pr)
		for c in fb:
			gold_cell(Rect2(pr.position.x + 16 + c * 24, pr.position.y + 9, 20, 12))
		txt("bonus on power-ups", Vector2(pr.position.x + 24 + fb * 24, pr.get_center().y), 17, 5, Color(1.0, 0.93, 0.75), "l", false)
		y += 34
	var lx = dr.position.x + 58
	var lw = dr.size.x - 80
	var line_fs = line_fs0
	for pk in perks:
		perk_icon(String(pk[0]), Vector2(dr.position.x + 40, y), 22)
		if String(pk[1]) != "":
			txt_fit(String(pk[1]), Vector2(lx, y), lw, 16, 7, GOLD, "l")
			y += 19
			for ln in wrap_lines(String(pk[2]), lw, line_fs, 5):
				txt(ln, Vector2(lx, y), line_fs, 5, Color(0.92, 0.9, 1.0), "l", false)
				y += line_fs + 3
			y += 4
		else:
			txt_fit(String(pk[2]), Vector2(lx, y), lw, 14, 6, Color(0.92, 0.9, 1.0), "l")
			y += 22
	y += 6
	var ar = btn("rd_act")
	if not m.form_unlocked(sf):
		var need = int(Tuning.FORMS[sf]["items"])
		txt_wrap("Collect %d crystals by playing to unlock %s and its skins." % [need, String(Tuning.FORMS[sf]["name"]).capitalize()], Vector2(dr.position.x + 30, y), dr.size.x - 60, 15, 5, SOFT, 19.0)
		pill(ar, "dark", "", 22)
		crystal(ar.get_center() + Vector2(-58, 0), 24)
		txt("%d / %d" % [mini(m.crystals_ever, need), need], ar.get_center() + Vector2(-38, 0), 22, 7, Color.WHITE, "l")
	elif m.current_skin() == id and m.gappi_form() == sf:
		pill(ar, "dark", "Equipped", 24)
	elif m.skin_owned(id):
		pill(ar, "primary", "Use", 26)
	elif d.has("coins"):
		var price = int(d["coins"])
		pill(ar, "primary" if m.coins_total >= price else "dark", "", 24)
		txt("Buy", ar.get_center() + Vector2(-26, 0), 24, 7, Color.WHITE, "r")
		coin(ar.get_center() + Vector2(-2, 0), 26)
		txt(_num(price), ar.get_center() + Vector2(16, 0), 24, 7, GOLD if m.coins_total >= price else Color.WHITE, "l")
	elif d.has("crystals"):
		var cp = int(d["crystals"])
		pill(ar, "primary" if m.items >= cp else "dark", "", 24)
		txt("Buy", ar.get_center() + Vector2(-26, 0), 24, 7, Color.WHITE, "r")
		crystal(ar.get_center() + Vector2(0, 0), 24)
		txt(str(cp), ar.get_center() + Vector2(16, 0), 24, 7, Color.WHITE, "l")
	else:
		var u = int(d.get("unlock", 0))
		txt_wrap("A gift: it unlocks by itself at %d crystals in total." % u, Vector2(dr.position.x + 30, y), dr.size.x - 60, 15, 5, SOFT, 19.0)
		pill(ar, "dark", "", 22)
		crystal(ar.get_center() + Vector2(-58, 0), 24)
		txt("%d / %d" % [mini(m.crystals_ever, u), u], ar.get_center() + Vector2(-38, 0), 22, 7, Color.WHITE, "l")


const BADGE_UNIT = {"starpath": "m", "regular": "games", "moon": "days", "streak": "days in a row", "crown": "crystals",
	"snapchain": "Perfects in a row", "whisker": "CLOSE! in a run", "goldsnap": "gold Perfects", "gauntlet": "gauntlets",
	"madness": "MADNESS x2", "overdrive": "", "cleanhands": "", "gapwalker": "holes", "perfect": "Perfects", "sky": "air holes",
	"glass": "glass walls", "mushroom": "springs", "crumble": "crumbling bricks", "bubble": "shield saves", "thuds": "bonks",
	"treasury": "coins", "pocket": "coins in a run", "greed": "greed arcs"}


func badge_unit(id: String) -> String:
	return String(BADGE_UNIT.get(id, ""))


func badge_known(b: Dictionary) -> bool:
	return m.prog.visible(b) and (b["tab"] != "secret" or m.prog.level_of(b["id"]) > 0)


func draw_trophy_card(r: Rect2, id: String) -> void:
	var p = m.prog
	var b: Dictionary = p.badge(id)
	var lv: int = p.level_of(id)
	var n: int = b["levels"].size()
	card_bg(r, m.rail_sel == id)
	var c = Vector2(r.position.x + 46, r.get_center().y)
	var tx = r.position.x + 92
	var tw = r.end.x - tx - 10
	if not badge_known(b):
		draw_badge("frame_soon", c, 80, "dark")
		txt("?", c + Vector2(0, 2), 34, 7, Color(1, 1, 1, 0.7), "c", false)
		txt_fit("Secret" if b["tab"] == "secret" else "Not found yet", Vector2(tx, r.position.y + 28), tw, 17, 7, Color.WHITE, "l")
		txt_wrap(String(b.get("hint", "Keep playing to find it")) if b["tab"] == "secret" else "Keep playing to find it", Vector2(tx, r.position.y + 54), tw, 13, 5, SOFT, 16.0)
		return
	var art_i = clampi(lv - 1 if lv > 0 else 0, 0, n - 1)
	if lv > 0:
		draw_circle(c, 40, Color(1.0, 0.85, 0.45, 0.1))
	draw_badge(p.art(b, art_i), c, 80, "full" if lv > 0 else "dim")   # D147: was 76
	txt_fit(String(b["name"]), Vector2(tx, r.position.y + 20), tw, 17, 7, Color.WHITE, "l")
	txt_fit((String(b["names"][art_i]) if lv > 0 else "Not yet") + ("  ·  Level %d / %d" % [lv, n] if n > 1 else ""), Vector2(tx, r.position.y + 39), tw, 13, 6, GOLD if lv > 0 else SOFT, "l")
	if n > 1:
		var step = minf(12.0, tw / float(n))
		for k in n:
			star5(Vector2(tx + 5 + k * step, r.position.y + 56), minf(5.0, step * 0.42), GOLD if k < lv else Color(1, 1, 1, 0.2))
	if lv < n:
		var need = float(b["levels"][lv])
		var have = p.stat(b["stat"])
		var fr = clampf(have / maxf(need, 1.0), 0.0, 1.0)
		var br = Rect2(tx, r.position.y + 66, tw, 6)
		draw_style_box(sbox(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 3), br)
		if fr > 0.0:
			draw_style_box(sbox(GOLD, Color(0, 0, 0, 0), 0, 3), Rect2(br.position, Vector2(maxf(tw * fr, 6.0), 6)))
		txt_fit("Next: %s / %s %s" % [short_num(minf(have, need)), short_num(need), badge_unit(id)], Vector2(tx, r.position.y + 82), tw, 12, 5, SOFT, "l")
	else:
		txt("Complete!", Vector2(tx, r.position.y + 74), 15, 7, GOLD, "l", false)


func cap1(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1) if t != "" else t


func short_num(v: float) -> String:
	if v >= 1000000.0:
		return "%sM" % str(snappedf(v / 1000000.0, 0.1)).trim_suffix(".0")
	if v >= 10000.0:
		return "%sk" % str(snappedf(v / 1000.0, 0.1)).trim_suffix(".0")
	return _num(int(v))


func draw_badge_detail(dr: Rect2) -> void:
	## D142 owner: a badge as a tree: level 1 at the bottom, the trunk fills up (gold) as you go,
	## every level a branch with its picture, its name and what it needs
	var p = m.prog
	var b: Dictionary = p.badge(m.rail_sel)
	if b.is_empty():
		return
	var lv: int = p.level_of(b["id"])
	var n: int = b["levels"].size()
	var cx = dr.get_center().x
	var known = badge_known(b)
	txt_fit(String(b["name"]) if known else "?", Vector2(cx, dr.position.y + 38), dr.size.x - 120, 25, 7, Color.WHITE, "c")
	if n == 1:
		# one level (secret badges and the single skill badges): one big picture and what it means
		var c = Vector2(cx, dr.position.y + 220)
		draw_circle(c, 90, Color(1.0, 0.85, 0.45, 0.1 if lv > 0 else 0.03))
		if known:
			draw_badge(p.art(b, 0), c, 170, "full" if lv > 0 else "dim")
		else:
			draw_badge("frame_soon", c, 170, "dark")
			txt("?", c + Vector2(0, 4), 70, 7, Color(1, 1, 1, 0.6), "c", false)
		var y = dr.position.y + 340
		if lv > 0:
			txt("You found it!", Vector2(cx, y), 20, 7, GOLD, "c", false)
			txt_wrap(cap1(String(b.get("what", ""))), Vector2(dr.position.x + 30, y + 22), dr.size.x - 60, 16, 5, Color(0.9, 0.88, 1.0), 20.0)
		elif b["tab"] == "secret":
			txt("Secret", Vector2(cx, y), 20, 7, Color.WHITE, "c", false)
			txt_wrap("Hint: %s" % String(b.get("hint", "")), Vector2(dr.position.x + 30, y + 22), dr.size.x - 60, 16, 5, SOFT, 20.0)
			txt_wrap("Explore and play to find it.", Vector2(dr.position.x + 30, y + 70), dr.size.x - 60, 15, 5, SOFT, 19.0)
		else:
			txt("Not yet", Vector2(cx, y), 20, 7, Color.WHITE, "c", false)
			txt_wrap("How: %s" % String(b.get("what", "")), Vector2(dr.position.x + 30, y + 22), dr.size.x - 60, 16, 5, SOFT, 20.0)
		return
	var have = p.stat(b["stat"])
	txt("%s  ·  Level %d of %d" % [cap1(String(b.get("what", ""))), lv, n], Vector2(cx, dr.position.y + 66), 14, 5, SOFT, "c", false)
	var top = dr.position.y + 112
	var bot = dr.end.y - 46
	var gap = (bot - top) / float(n)
	var node_y = func(k: int) -> float:
		return bot - (k + 0.5) * gap
	# trunk: grey, then gold up to where you are (between two levels: part of the way)
	var fill_y = bot
	if lv >= n:
		fill_y = node_y.call(n - 1)
	else:
		var prev = 0.0 if lv == 0 else float(b["levels"][lv - 1])
		var fr = clampf((have - prev) / maxf(float(b["levels"][lv]) - prev, 1.0), 0.0, 1.0)
		var y0 = bot if lv == 0 else node_y.call(lv - 1)
		fill_y = lerpf(y0, node_y.call(lv), fr)
	var grow = ease_in(m.rail_det_t, 0.6)
	fill_y = lerpf(bot, fill_y, grow)
	draw_line(Vector2(cx, bot), Vector2(cx, node_y.call(n - 1)), Color(1, 1, 1, 0.16), 5.0)
	draw_line(Vector2(cx, bot), Vector2(cx, fill_y), GOLD, 5.0)
	draw_circle(Vector2(cx, fill_y), 6, GOLD)
	var bs = clampf(gap * 0.7, 40.0, 66.0)
	for k in n:
		var y = node_y.call(k)
		var side = -1.0 if k % 2 == 0 else 1.0
		var nx = cx + side * (dr.size.x * 0.25 - 4.0)
		var earned = k < lv
		var nxt = k == lv
		draw_line(Vector2(cx, y), Vector2(nx, y), GOLD if earned else Color(1, 1, 1, 0.2), 3.0)
		var c = Vector2(nx, y)
		if earned:
			draw_circle(c, bs * 0.55, Color(1.0, 0.85, 0.45, 0.14))
		draw_badge(p.art(b, k), c, bs, "full" if earned else ("dim" if nxt else "dark"))
		if not earned and not nxt:
			txt("?", c + Vector2(0, 2), int(bs * 0.4), 7, Color(1, 1, 1, 0.45), "c", false)
		# D143: the text under the badge, inside its half of the panel (never outside)
		var half = Rect2(dr.position.x + 10, 0, cx - dr.position.x - 22, 0) if side < 0 else Rect2(cx + 12, 0, dr.end.x - cx - 22, 0)
		var lx = nx
		var ty = y + bs * 0.5 + 9
		var need_s = "%s %s" % [short_num(float(b["levels"][k])), badge_unit(b["id"])]
		if earned:
			txt_fit(String(b["names"][k]), Vector2(lx, ty), half.size.x, 13, 7, GOLD, "c")
			txt_fit(need_s, Vector2(lx, ty + 15), half.size.x, 11, 5, SOFT, "c")
		elif nxt:
			txt_fit("Next: " + need_s, Vector2(lx, ty), half.size.x, 12, 7, Color.WHITE, "c")
			txt_fit("%s / %s" % [short_num(have), short_num(float(b["levels"][k]))], Vector2(lx, ty + 15), half.size.x, 11, 5, GOLD, "c")
		else:
			txt_fit(need_s, Vector2(lx, ty), half.size.x, 11, 5, Color(1, 1, 1, 0.45), "c")


func draw_setting_row(r: Rect2, id: String) -> void:
	var opens = id in m.SET_OPENS
	card_bg(r, m.rail_sel == id)
	icon(settings_icon(id), Vector2(r.position.x + 30, r.get_center().y), 53)   # D147: was 48
	var label = ""
	for tab in 3:
		for row in m.settings_tab_rows(tab):
			if row[0] == id:
				label = row[1]
	txt(label, Vector2(r.position.x + 64, r.get_center().y), 18, 6, Color.WHITE, "l", false)
	var vx = r.end.x - 14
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
			var sr: Rect2 = m.music_slider(r)
			draw_style_box(sbox(Color(1, 1, 1, 0.14), Color(0, 0, 0, 0), 0, 6), sr)
			draw_style_box(sbox(SKY, Color(0, 0, 0, 0), 0, 6), Rect2(sr.position, Vector2(maxf(sr.size.x * m.music_vol, 12.0), sr.size.y)))
			draw_circle(Vector2(sr.position.x + sr.size.x * m.music_vol, sr.get_center().y), 11, Color.WHITE)
		"set_zone":
			txt("%d%%" % int(round(m.dead_zone * 100)), Vector2(vx, r.get_center().y), 16, 6, SOFT, "r", false)
		_:
			if opens:
				var v = {"set_controls": "Split screen" if m.control_mode == "split" else "Two buttons", "set_layout": "Edit",
					"set_tutorial": "Replay", "set_lang": "English", "set_privacy": "Open", "set_policy": "Website", "set_terms": "Website"}.get(id, "")
				txt(v, Vector2(vx - 18, r.get_center().y), 15, 6, SOFT, "r", false)
				var c = Vector2(vx - 4, r.get_center().y)
				draw_polyline(PackedVector2Array([c + Vector2(-4, -6), c + Vector2(2, 0), c + Vector2(-4, 6)]), SOFT, 2.0, true)


func guide_item(id: String) -> Array:
	for it in m.GUIDE:
		if it[0] == id:
			return it
	return []


func guide_pic(key: String, box: Rect2) -> void:
	## the item's own picture, as big as fits in the box (its shape kept)
	var t = m.wtex.get(key)
	if t == null:
		return
	var ts: Vector2 = t.get_size()
	var k = minf(box.size.x / ts.x, box.size.y / ts.y)
	var sz = ts * k
	draw_texture_rect(t, Rect2(box.get_center() - sz * 0.5, sz), false)


func guide_group(id: String) -> String:
	## the kind of thing, from its id (guide_<group>_<name>)
	return {"wall": "WALL", "obstacle": "OBSTACLE", "item": "PICK-UP", "power": "POWER-UP", "orb": "ORB"}.get(id.split("_")[1], "")


func draw_guide_row(r: Rect2, id: String) -> void:
	## D151: the Guide list: picture + name
	card_bg(r, m.rail_sel == id)
	var it = guide_item(id)
	if it.is_empty():
		return
	guide_pic(String(it[2]), Rect2(r.position.x + 8, r.position.y + 6, 52, r.size.y - 12))
	txt(String(it[1]), Vector2(r.position.x + 72, r.get_center().y - 9), 18, 6, Color.WHITE, "l", false)
	txt(guide_group(id), Vector2(r.position.x + 72, r.get_center().y + 13), 12, 5, GOLD, "l", false)
	var c = Vector2(r.end.x - 18, r.get_center().y)
	draw_polyline(PackedVector2Array([c + Vector2(-4, -6), c + Vector2(2, 0), c + Vector2(-4, 6)]), SOFT, 2.0, true)


func draw_guide_detail(dr: Rect2) -> void:
	## D151: the Guide card: name, the picture, how it works, a small story
	var it = guide_item(m.rail_sel)
	if it.is_empty():
		return
	var cx = dr.get_center().x
	txt(String(it[1]), Vector2(cx, dr.position.y + 38), 26, 7)
	txt(guide_group(String(it[0])), Vector2(cx, dr.position.y + 64), 12, 5, GOLD, "c", false)
	var ph = minf(dr.size.y * 0.34, 210.0)
	guide_pic(String(it[2]), Rect2(dr.position.x + 40, dr.position.y + 80, dr.size.x - 80, ph))
	var y = dr.position.y + 96 + ph
	txt("HOW IT WORKS", Vector2(dr.position.x + 34, y), 13, 5, GOLD, "l", false)
	var n = guide_wrap(String(it[3]), Vector2(dr.position.x + 34, y + 24), dr.size.x - 68, 17, Color(0.92, 0.9, 1.0), 23.0)
	y += 24 + n * 23 + 16
	txt("STORY", Vector2(dr.position.x + 34, y), 13, 5, GOLD, "l", false)
	guide_wrap(String(it[4]), Vector2(dr.position.x + 34, y + 24), dr.size.x - 68, 15, Color(0.8, 0.76, 0.95), 20.0)


func guide_wrap(s: String, pos: Vector2, max_w: float, size: int, col: Color, lh: float) -> int:
	## as many lines as the words need (left aligned); returns how many lines
	var words = s.split(" ")
	var line = ""
	var n = 0
	for wd in words:
		var tryl = (line + " " + wd).strip_edges()
		if line != "" and text_w(tryl, size, 5) > max_w:
			txt(line, pos + Vector2(0, n * lh), size, 5, col, "l", false)
			n += 1
			line = wd
		else:
			line = tryl
	if line != "":
		txt(line, pos + Vector2(0, n * lh), size, 5, col, "l", false)
		n += 1
	return n


func draw_setting_detail(dr: Rect2) -> void:
	var id = m.rail_sel
	if String(id).begins_with("guide_"):
		draw_guide_detail(dr)
		return
	var cx = dr.get_center().x
	var titles = {"set_controls": "Controls", "set_layout": "Buttons", "set_tutorial": "Tutorial", "set_lang": "Language",
		"set_privacy": "Privacy options", "set_policy": "Privacy policy", "set_terms": "Terms of use"}
	var info = {"set_layout": "Change the size, the see-through and the place of the Jump and Hole buttons.",
		"set_tutorial": "Play the first lesson again: jump, throw a hole, run through it.",
		"set_lang": "SnapGap is in English now. More languages are coming.",
		"set_privacy": "Choose what the ads may use (for players in the EU and UK).",
		"set_policy": "How SnapGap uses your data. It opens on our website.",
		"set_terms": "The rules for playing SnapGap. They open on our website."}
	var acts = {"set_layout": "Edit buttons", "set_tutorial": "Replay tutorial", "set_lang": "English", "set_privacy": "Open ad choices",
		"set_policy": "Open privacy policy", "set_terms": "Open terms"}
	txt(titles.get(id, ""), Vector2(cx, dr.position.y + 38), 26, 7)
	icon(settings_icon(id), Vector2(cx, dr.position.y + (98 if id == "set_controls" else 112)), 64 if id == "set_controls" else 86)
	if id == "set_controls":
		for opt in [["rd_split", "split", "Split screen", "Tap the left half to jump, the right half to throw a hole"], ["rd_buttons", "buttons", "Two buttons", "A Jump button and a Hole button on the screen"]]:
			var r = btn(opt[0])
			var on = m.control_mode == opt[1]
			card_bg(r, on)
			txt(String(opt[2]), Vector2(r.position.x + 20, r.position.y + 30), 20, 7, Color.WHITE, "l")
			txt_wrap(String(opt[3]), Vector2(r.position.x + 20, r.position.y + 56), r.size.x - 70, 14, 5, SOFT, 18.0)
			if on:
				icon("check", Vector2(r.end.x - 30, r.position.y + 30), 30)
		return
	txt_wrap(info.get(id, ""), Vector2(dr.position.x + 34, dr.position.y + 180), dr.size.x - 68, 17, 5, Color(0.9, 0.88, 1.0), 22.0)
	if id == "set_lang":
		var lr = Rect2(dr.position.x + 34, dr.position.y + 270, dr.size.x - 68, 46)
		card_bg(lr, true)
		txt("English", Vector2(lr.position.x + 16, lr.get_center().y), 18, 6, Color.WHITE, "l", false)
		icon("check", Vector2(lr.end.x - 24, lr.get_center().y), 26)
	pill(btn("rd_act"), "primary", acts.get(id, "OK"), 22)


func draw_challenge_row(r: Rect2, i: int) -> void:
	var p = m.prog
	var c: Dictionary = p.challenges[i]
	card_bg(r, false, c["done"])
	if c["done"]:
		draw_style_box(sbox(Color(0, 0, 0, 0), Color(GREEN.r, GREEN.g, GREEN.b, 0.55), 1, 18), r)
	var bd: Dictionary = p.badge(c["badge"])
	if not bd.is_empty():
		draw_badge(p.art(bd, clampi(p.level_of(bd["id"]), 0, bd["levels"].size() - 1)), Vector2(r.position.x + 38, r.get_center().y), 64)   # D147: was 58
	var tx = r.position.x + 76
	var tw = r.end.x - tx - 90
	txt_fit(String(c["text"]), Vector2(tx, r.position.y + 24), tw, 17, 6, Color.WHITE, "l")
	var val = minf(p.challenge_value(c), float(c["target"]))
	var br = Rect2(tx, r.position.y + 44, tw, 8)
	draw_style_box(sbox(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 4), br)
	var fr = val / maxf(float(c["target"]), 1.0)
	if fr > 0.0:
		draw_style_box(sbox(GREEN if c["done"] else GOLD, Color(0, 0, 0, 0), 0, 4), Rect2(br.position, Vector2(maxf(tw * fr, 8.0), 8)))
	txt("%s / %s" % [_num(int(val)), _num(int(c["target"]))], Vector2(tx, r.position.y + 64), 12, 5, SOFT, "l", false)
	if c["done"]:
		icon("check", Vector2(r.end.x - 40, r.get_center().y), 40)
	else:
		coin(Vector2(r.end.x - 70, r.get_center().y), 22)
		txt("+%d" % int(c["reward"]), Vector2(r.end.x - 54, r.get_center().y), 18, 7, GOLD, "l")


func draw_daily_row(r: Rect2) -> void:
	draw_style_box(sbox(Color(0.45, 0.3, 1.0, 0.18), GOLD, 1, 18), r)
	cal_icon(Vector2(r.position.x + 32, r.get_center().y), 34)
	var day = (m.daily_idx % Tuning.DAILY_REWARDS.size()) + 1
	txt("Daily reward", Vector2(r.position.x + 62, r.position.y + 18), 17, 7, Color.WHITE, "l", false)
	txt("Claimed today · next: Day %d" % day if not m.daily_pending() else "Day %d is waiting!" % day, Vector2(r.position.x + 62, r.position.y + 38), 13, 5, GOLD, "l", false)
	var c = Vector2(r.end.x - 18, r.get_center().y)
	draw_polyline(PackedVector2Array([c + Vector2(-5, -7), c + Vector2(2, 0), c + Vector2(-5, 7)]), GOLD, 2.5, true)


func cal_icon(c: Vector2, s: float) -> void:
	var r = Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
	draw_style_box(sbox(Color(1, 1, 1, 0.95), Color(0, 0, 0, 0), 0, int(s * 0.16)), r)
	draw_style_box(sbox(Color(1.0, 0.33, 0.45), Color(0, 0, 0, 0), 0, int(s * 0.16)), Rect2(r.position, Vector2(s, s * 0.3)))
	for i in 6:
		draw_rect(Rect2(r.position.x + s * (0.16 + (i % 3) * 0.26), r.position.y + s * (0.45 + (i / 3) * 0.24), s * 0.16, s * 0.13), Color(0.45, 0.4, 0.8))


# ---------- D142 daily reward calendar ----------
func draw_daily() -> void:
	var s: Vector2 = get_viewport_rect().size
	var t = float(Time.get_ticks_msec()) / 1000.0
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.01, 0.08, 0.66))
	var dr: Rect2 = m.daily_rect()
	glass(dr, 32, 32, 0.86)
	cal_icon(Vector2(dr.position.x + 52, dr.position.y + 50), 40)
	txt("Daily Reward", Vector2(dr.position.x + 84, dr.position.y + 42), 30, 7, Color.WHITE, "l")
	txt("Open the game every day. A missed day is never lost: you just go on.", Vector2(dr.position.x + 84, dr.position.y + 74), 16, 5, SOFT, "l", false)
	var n = Tuning.DAILY_REWARDS.size()
	var claiming = m.daily_claim_t >= 0.0
	var today_i = (m.daily_idx - 1 + n) % n if (claiming or not m.daily_pending()) else m.daily_idx
	var gap = 12.0
	var tw = (dr.size.x - 60.0 - gap * (n - 1)) / n
	for i in n:
		var r = Rect2(dr.position.x + 30 + i * (tw + gap), dr.position.y + 110, tw, 196)
		var rw: Dictionary = Tuning.DAILY_REWARDS[i]
		var past = i < today_i or (i == today_i and (claiming or not m.daily_pending()))
		var now = i == today_i and m.daily_pending() and not claiming
		var big = rw.has("crystals")
		var bg = Color(0.45, 0.3, 1.0, 0.28) if big else Color(1, 1, 1, 0.06)
		var border = GOLD if now else (Color(GOLD.r, GOLD.g, GOLD.b, 0.6) if big else Color(1, 1, 1, 0.14))
		var lift = (4.0 * sin(t * 4.0)) if now else 0.0
		var rr = Rect2(r.position + Vector2(0, -lift), r.size)
		if now:
			draw_style_box(sbox(Color(1.0, 0.84, 0.42, 0.14 + 0.08 * sin(t * 4.0)), Color(0, 0, 0, 0), 0, 22), rr.grow(6))
		draw_style_box(sbox(bg, border, 2 if now else 1, 18), rr)
		txt("Day %d" % (i + 1), Vector2(rr.get_center().x, rr.position.y + 24), 17, 7, GOLD if now else Color.WHITE, "c", false)
		var c = Vector2(rr.get_center().x, rr.position.y + 96)
		if big:
			draw_circle(c, 40, Color(0.6, 0.5, 1.0, 0.18))
			crystal(c + Vector2(-14, 6), 40)
			crystal(c + Vector2(14, -4), 50)
			txt("%d" % int(rw["crystals"]), Vector2(c.x, rr.end.y - 36), 22, 7, Color(0.85, 0.78, 1.0), "c", true)
			txt("crystals", Vector2(c.x, rr.end.y - 16), 13, 5, SOFT, "c", false)
		else:
			var amt = int(rw["coins"])
			var stack = clampi(1 + i, 1, 5)
			for k in stack:
				coin(c + Vector2((k - (stack - 1) * 0.5) * 9.0, -k * 3.0 + 8.0), 40)
			txt(_num(amt), Vector2(c.x, rr.end.y - 36), 22, 7, GOLD, "c", true)
			txt("coins", Vector2(c.x, rr.end.y - 16), 13, 5, SOFT, "c", false)
		if past:
			draw_style_box(sbox(Color(0.02, 0.02, 0.1, 0.55), Color(0, 0, 0, 0), 0, 18), rr)
			var pk = 1.0
			if claiming and i == today_i:
				pk = ease_in(m.daily_claim_t, 0.3) * (1.0 + 0.25 * sin(clampf(m.daily_claim_t / 0.3, 0.0, 1.0) * PI))
			icon("check", rr.get_center(), 64 * pk)
	var foot = dr.end.y - 112
	if claiming:
		txt("See you tomorrow for Day %d!" % (m.daily_idx + 1), Vector2(dr.get_center().x, foot + 60), 22, 7, GOLD, "c")
	elif not m.daily_pending():
		txt("Next: Day %d tomorrow" % (m.daily_idx + 1), Vector2(dr.get_center().x, foot), 17, 6, SOFT, "c", false)
		pill(btn("daily_close"), "dark", "Close", 24)
	else:
		pill(btn("daily_claim"), "primary", "Claim", 28)
