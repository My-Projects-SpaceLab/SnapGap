extends RefCounted
## D184 / D185: the tutorial teaches by touch, like good phone games: the hole, the jump, then jump + hold + snap in the air.
##   1st time: the world stops at the right moment; a hand taps a circle, TOUCH NOW; it goes on when you do
##   2nd time: the world only slows down; the same sign shows exactly while a touch passes (from the first to the last good moment)
##   3rd time (hole and jump): you alone. A piece you failed comes again like the 1st time.
## Owner: a touch anywhere on that side counts; no light on the sides; no "wait", never shown too early. No arrows after the tutorial.

const Tuning = preload("res://scripts/tuning.gd")
const GOLD := Color(1.0, 0.82, 0.36)
const VIOLET := Color(0.76, 0.52, 1.0)
# measured at tutorial speed: [first good moment, last good moment, the 1st time the world stops here, the 2nd time this slow].
# Seconds before the piece ("take": before the take-off spot of an air wall, "air": before that wall)
const WHEN := {"wall": [0.55, 0.10, 0.21, 0.35], "hurdle": [0.25, 0.10, 0.18, 0.17], "take": [0.22, -0.02, 0.05, 0.22], "air": [0.29, 0.10, 0.20, 0.17]}

var m                            # the game (main.gd)
var on := false                  # the sign shows now
var what := "wall"               # which sign: a key of WHEN
var stopped := false
var holding := false             # an air lesson: the jump counts as held
var show := 0.0                  # fades in and out
var t := 0.0
var slow := 1.0


func time_scale(dt: float) -> float:
	## called before every step of the tutorial: 0 = wait for the touch
	t += dt
	on = false
	stopped = false
	var want := 1.0
	var front: float = m.px + Tuning.HITBOX_W
	var sp := maxf(m.speed, 1.0)
	var hold := false
	for o in m.objs:
		if o.get("passed", false) or not o["t"] in ["wall", "hurdle"] or o.get("wall_combo", false):
			continue
		var n: int = 0 if o.get("failed", false) else int(o.get("lesson", 0))
		var kind: String = o["t"]
		var left: float = (float(o["x"]) - front) / sp
		if o.get("air_lesson", false):
			kind = "take" if m.on_ground else "air"
			hold = not m.on_ground or m.pending.has("jump")
			if m.on_ground:
				left = (float(o["take"]) - m.px) / sp
		if n > 1 or left < -0.3 or (o["t"] == "wall" and o["hole"] != null) or (kind == "hurdle" and not m.on_ground):
			break
		var w: Array = WHEN[kind]
		var act := "throw" if kind in ["wall", "air"] else "jump"
		if left < 1.2:
			m.pending = m.pending.filter(func(a): return a == act and left <= w[0])   # too early or the other side: nothing happens
		on = left <= w[0] and left >= w[1]
		if on:
			what = kind
			if n == 0 and left <= w[2] and m.pending.is_empty():
				stopped = true
			elif n == 1 and m.pending.is_empty():
				want = w[3]
		if kind == "take" and m.pending.has("jump"):
			hold = true
		break
	holding = hold
	slow = want if want < slow else move_toward(slow, want, dt * 4.0)
	show = move_toward(show, 1.0 if on else 0.0, dt * 9.0)
	return 0.0 if stopped else slow


func draw() -> void:
	if show <= 0.0:
		return
	var right := what in ["wall", "air"]
	var a := show
	if what == "air":
		# the left finger stays down
		var c2 := place(false)
		m.draw_circle(c2, 44.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.42 * a), true, -1.0, true)
		m.draw_arc(c2, 44.0, 0, TAU, 64, Color(GOLD.lightened(0.35), a), 4.0, true)
		word("KEEP HOLDING", c2 + Vector2(0, -70), 26, GOLD.lightened(0.3), a)
	var c := place(right)
	var col := VIOLET if right else GOLD
	var r := 50.0
	for i in 2:
		var q := fmod(t * 0.9 + i * 0.5, 1.0)
		m.draw_arc(c, r + 62.0 * q, 0, TAU, 64, Color(col.r, col.g, col.b, (1.0 - q) * 0.8 * a), 4.0, true)
	m.draw_circle(c, r, Color(col.r, col.g, col.b, 0.42 * a), true, -1.0, true)
	m.draw_arc(c, r, 0, TAU, 64, Color(col.lightened(0.35), a), 5.0, true)
	var press := pow(absf(sin(t * 4.2)), 3.0) if what != "take" else smoothstep(0.0, 0.25, fmod(t, 1.6))      # hold: down and stays down
	hand(c + Vector2(4, 6) + Vector2(16, 22) * (1.0 - press), (0.82 - 0.05 * press) * a, 1.0)
	word("TOUCH + HOLD!" if what == "take" else "TOUCH NOW!", c + Vector2(0, -r - 66.0), 42, Color.WHITE, a)
	var why: String = {"wall": "snap a hole", "hurdle": "jump", "take": "jump high", "air": "snap in the air"}[what]
	if m.control_mode == "split":
		why += "  ·  anywhere on the " + ("right" if right else "left")
	word(why, c + Vector2(0, -r - 28.0), 22, col.lightened(0.35), a)
	if not DisplayServer.is_touchscreen_available():
		word(("or hold  SPACE" if what == "take" else "or press  " + ("D" if right else "SPACE")), c + Vector2(-r - 100.0 if right else r + 150.0, 0), 20, Color(1, 1, 1, 0.75), a)


func place(right: bool) -> Vector2:
	if m.control_mode != "split":
		return m.button_center("throw" if right else "jump")
	var size: Vector2 = m.get_viewport_rect().size
	return Vector2(size.x * (0.78 if right else 0.24), size.y * 0.865)


func word(s: String, at: Vector2, sz: int, col: Color, a: float) -> void:
	var f: Font = m.font
	var p := at - Vector2(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * 0.5, -sz * 0.35)
	m.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 10, Color(0.05, 0.02, 0.14, 0.9 * a))
	m.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(col, col.a * a))


func hand(tip: Vector2, s: float, a: float) -> void:
	## a white glove; the finger tip touches `tip`
	var parts := [[Vector2(0, 0), Vector2(16, 44), 11.0], [Vector2(21, 34), Vector2(26, 52), 10.0], [Vector2(38, 35), Vector2(42, 54), 10.0],
		[Vector2(54, 40), Vector2(56, 58), 9.0], [Vector2(-9, 50), Vector2(16, 72), 9.5], [Vector2(22, 62), Vector2(48, 66), 20.0], [Vector2(28, 78), Vector2(46, 80), 18.0]]
	for pass_i in 2:
		var g := 4.0 if pass_i == 0 else 0.0
		var col := Color(0.10, 0.05, 0.22, a) if pass_i == 0 else Color(1, 1, 1, a)
		for p in parts:
			var p0: Vector2 = tip + p[0] * s
			var p1: Vector2 = tip + p[1] * s
			var w: float = (p[2] + g) * s
			m.draw_line(p0, p1, col, w * 2.0)
			m.draw_circle(p0, w, col)
			m.draw_circle(p1, w, col)
	for x in [[Vector2(30, 40), Vector2(33, 54)], [Vector2(47, 44), Vector2(49, 57)]]:       # between the fingers
		m.draw_line(tip + x[0] * s, tip + x[1] * s, Color(0.55, 0.50, 0.72, a), 2.5)
	m.draw_line(tip + Vector2(20, 97) * s, tip + Vector2(54, 97) * s, Color(0.76, 0.52, 1.0, a), 9.0)      # the cuff
