extends Node2D
## D180: the owner's share card (art/ui/share_card.png), drawn over the replay in the share video only (the replay card in the
## game is another one). Everything here is made at the video's own size, so the text is sharp.

const CARD := Vector2(756, 1344)
const WINDOW := Rect2(87, 353, 582, 587)     # the open window on the card picture
const HERO := Rect2(98, 1020, 84, 82)        # owner: all of him inside the round frame
const IVORY := Color(1.0, 0.95, 0.85)
const LILAC := Color(0.79, 0.72, 0.98)
const RED := Color(1.0, 0.30, 0.30)
# polished gold: light on top, a warm middle, bronze, light again at the foot; a soft shine passes now and then
const GOLD := "shader_type canvas_item;
uniform float hi = 0.0;
uniform float h = 40.0;
uniform float half_w = 200.0;
uniform float bend = 0.0;
uniform float shine = -1.0;
uniform float dark = 0.0;
varying vec2 p;
void vertex() {
	p = VERTEX;
	float q = (VERTEX.x - half_w) / half_w;
	VERTEX.y += bend * q * q;
}
void fragment() {
	float t = clamp((p.y - hi) / h, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.97, 0.84), vec3(0.98, 0.80, 0.45), smoothstep(0.0, 0.5, t));
	c = mix(c, vec3(0.78, 0.50, 0.20), smoothstep(0.48, 0.74, t));
	c = mix(c, vec3(0.99, 0.84, 0.54), smoothstep(0.78, 1.0, t));
	float s = 1.0 - smoothstep(0.0, 0.09, abs(p.x / (half_w * 2.0) + t * 0.05 - shine));
	c = mix(c, vec3(1.0, 1.0, 0.96), s * 0.75);
	COLOR.rgb = mix(c, COLOR.rgb, dark);
}"

var m                            # the game (main.gd)
var pick := {}                   # what this card says (lines.gd SHARE)
var card: Texture2D
var logo: Texture2D
var title: Font                  # Cinzel: heading, number, button
var bold: Font                   # Montserrat: labels
var semi: Font                   # Montserrat: the lines
var gold: Shader
var shiny: Array = []
var hero_tex: Texture2D


func setup(game, words: Dictionary, px: float) -> void:
	m = game
	pick = words
	scale = Vector2.ONE * (px / CARD.x)
	card = load("res://art/ui/share_card.png")
	logo = load("res://art/ui/logo_sharp.png" if ResourceLoader.exists("res://art/ui/logo_sharp.png") else "res://art/ui/logo.png")
	title = load("res://fonts/cinzel-900.woff")
	bold = load("res://fonts/montserrat-800.woff")
	semi = load("res://fonts/montserrat-600.woff")
	gold = Shader.new()
	gold.code = GOLD
	hero_tex = hero(String(pick["kind"]))
	golden(String(pick["head"]), Vector2(378, 143), 60, 388, 9.0, false)
	plain(String(pick["line"]), Vector2(378, 290), 34, 590, IVORY, semi)
	plain(String(pick["label"]), Vector2(224, 1022), 22, 280, LILAC, bold, true)
	golden(String(pick["num"]), Vector2(222, 1073), 66, 284, 0.0, true)
	engraved("CAN YOU BEAT IT?", Vector2(378, 1194), 34, 350)
	plain("Play free  ·  Search \"SnapGap\"", Vector2(378, 1258), 26, 500, IVORY, semi)


func hero(kind: String) -> Texture2D:
	## the player's own Gappi / Gapster / Gaplord in the skin they wear, from our big pictures: cheering (new best), running (long
	## run), dizzy (almost / weak run), else standing. Made small once with a sharp filter
	var f: int = m.gappi_form()
	var id: String = m.skin if f == 0 else m.current_skin()
	var pose: String = {"best": "cheer", "long": "run_5", "close": "dizzy", "short": "dizzy"}.get(kind, "stand")
	var tries := []
	if pose == "cheer" or pose == "run_5":
		var n := pose if pose == "run_5" else ("victory_2" if f == 0 else "victory_1")
		tries = ["gappi/%s/%s" % [id, n], "gappi/" + n if f == 0 else "gappi/%s/%s" % [["", "gapster", "gaplord"][f], n]]
	elif f == 0:
		tries = ["ui/%s_%s" % [pose, id], "ui/dizzy" if pose == "dizzy" else "ui/stand_normal"]
	else:
		var base: String = ["", "gapster", "gaplord"][f]
		tries = ["forms/%s_%s%s" % [base, pose, id.substr(base.length())], "forms/%s_%s" % [base, pose]]
	for t in tries:
		var path := "res://art/%s.png" % t
		if ResourceLoader.exists(path):
			var im: Image = (load(path) as Texture2D).get_image().duplicate()
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGBA8)
			im = im.get_region(im.get_used_rect())
			var k := minf(HERO.size.y / im.get_height(), HERO.size.x / im.get_width()) * scale.x
			im.resize(maxi(int(im.get_width() * k), 1), maxi(int(im.get_height() * k), 1), Image.INTERPOLATE_LANCZOS)
			return ImageTexture.create_from_image(im)
	return null


func fit(f: Font, s: String, sz: int, w: float) -> int:
	while sz > 12 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w:
		sz -= 1
	return sz


func word(s: String, at: Vector2, f: Font, sz: int, col: Color, left: bool) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.size = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
	l.position = at - Vector2(0.0 if left else l.size.x * 0.5, l.size.y * 0.5)
	add_child(l)
	return l


func plain(s: String, at: Vector2, sz: int, w: float, col: Color, f: Font, left := false) -> void:
	## clean letters with a soft shadow (no thick outline)
	var l := word(s, at, f, fit(f, s, sz, w), col, left)
	l.add_theme_color_override("font_shadow_color", Color(0.02, 0.0, 0.08, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 5)


func golden(s: String, at: Vector2, sz: int, w: float, bend: float, left: bool) -> void:
	## polished gold letters with a thin dark edge under them, bent like the ribbon
	sz = fit(title, s, sz, w)
	for i in 2:
		var l := word(s, at + (Vector2(0, 3) if i == 0 else Vector2.ZERO), title, sz, Color(0.10, 0.02, 0.18), left)
		var mat := ShaderMaterial.new()
		mat.shader = gold
		mat.set_shader_parameter("half_w", l.size.x * 0.5)
		mat.set_shader_parameter("bend", bend)
		mat.set_shader_parameter("hi", title.get_ascent(sz) - sz * 0.72)
		mat.set_shader_parameter("h", sz * 0.74)
		mat.set_shader_parameter("dark", 1.0 if i == 0 else 0.0)
		l.material = mat
		if i == 0:
			l.add_theme_color_override("font_outline_color", Color(0.10, 0.02, 0.18, 0.85))
			l.add_theme_constant_override("outline_size", 7)
		else:
			shiny.append(mat)


func engraved(s: String, at: Vector2, sz: int, w: float) -> void:
	## dark letters cut into the gold button (a light edge just below them)
	sz = fit(title, s, sz, w)
	word(s, at + Vector2(0, 1.6), title, sz, Color(1.0, 0.90, 0.60, 0.85), false)
	word(s, at, title, sz, Color(0.27, 0.11, 0.02), false)


func tag(c: Vector2, s: String, col: Color) -> float:
	draw_string_outline(bold, c, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0.04, 0.02, 0.10, 0.7))
	draw_string(bold, c, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, col)
	return bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x


func _process(_dt: float) -> void:
	for i in shiny.size():                   # the shine: over the heading, then over the number, every 4 seconds
		shiny[i].set_shader_parameter("shine", fmod(float(m.clock_ms()) / 1000.0 + 3.6 - i * 0.5, 4.0) * 1.1 - 0.4)
	queue_redraw()


func _draw() -> void:
	if logo != null:
		var lw := 172.0
		var lh := lw * logo.get_height() / logo.get_width()
		draw_texture_rect(logo, Rect2(WINDOW.end - Vector2(lw + 22.0, lh + 16.0), Vector2(lw, lh)), false)
	draw_texture_rect(card, Rect2(Vector2.ZERO, CARD), false)
	if hero_tex != null:
		var hs := hero_tex.get_size() / scale.x
		draw_texture_rect(hero_tex, Rect2(Vector2(HERO.get_center().x - hs.x * 0.5, HERO.get_center().y - hs.y * 0.5), hs), false)
	# red dot, REC, REPLAY (in slow motion: SLOW MOTION)
	var t := float(m.clock_ms()) / 1000.0
	var c := WINDOW.position + Vector2(32, 38)
	draw_circle(c + Vector2(6, -6.8), 6.0, Color(RED, 1.0 if fmod(t, 1.0) < 0.6 else 0.25), true, -1.0, true)
	c.x += 19.0
	c.x += tag(c, "REC", RED) + 12.0
	tag(c, "SLOW MOTION" if m.replay_is_slow() else "REPLAY", Color(1.0, 0.84, 0.50) if m.replay_is_slow() else IVORY)
	# the gems of the frame twinkle in turn
	var gems := [Vector2(693, 73), Vector2(714, 677), Vector2(693, 1283), Vector2(378, 1304), Vector2(62, 1283), Vector2(41, 677), Vector2(378, 50)]
	for i in gems.size():
		var k := clampf(1.0 - absf(fmod(t * 0.45 + float(i) / gems.size(), 1.0) - 0.5) * 7.0, 0.0, 1.0)
		if k > 0.0:
			star(gems[i], 14.0 + 20.0 * k, Color(0.85, 0.95, 1.0, 0.9 * k))


func star(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 8:
		p.append(c + Vector2.from_angle(TAU * i / 8.0 - PI / 2.0) * (r if i % 2 == 0 else r * 0.2))
	draw_colored_polygon(p, col)
