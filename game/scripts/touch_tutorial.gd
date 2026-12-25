extends RefCounted
## D184: the tutorial teaches by touch, like good phone games. For the hole and for the jump:
##   1st time: the world stops at the right moment; the side to touch glows, a hand taps, TOUCH NOW; it goes on when you do
##   2nd time: the world only slows down; the same sign shows exactly while a touch passes (from the first to the last good moment)
##   3rd time: you alone. A piece you failed comes again like the 1st time.
## Owner: a touch anywhere on that side counts; no "wait", never shown too early (that made you hit). No arrows after the tutorial.

const Tuning = preload("res://scripts/tuning.gd")
const GOLD := Color(1.0, 0.82, 0.36)
const VIOLET := Color(0.76, 0.52, 1.0)
# measured at tutorial speed (seconds before the piece): a touch in between always passes, also the shortest jump tap
const PASS := {"wall": Vector2(0.55, 0.10), "hurdle": Vector2(0.25, 0.10)}      # first .. last good moment
const STOP := {"wall": 0.21, "hurdle": 0.18}                                     # the 1st time the world stops here
const SLOW := {"wall": 0.35, "hurdle": 0.17}                                     # the 2nd time: about 1 s to touch

var m                            # the game (main.gd)
var on := false                  # the sign shows now
var which := ""                  # jump / throw
var stopped := false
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
	for o in m.objs:
		if o["passed"] or not PASS.has(o["t"]):
			continue
		var kind: String = o["t"]
		var ttc: float = (float(o["x"]) - front) / maxf(m.speed, 1.0)
		if ttc < 0.0 or (kind == "wall" and o["hole"] != null) or (kind == "hurdle" and not m.on_ground):
			break
		var n: int = 0 if o.get("failed", false) else int(o.get("lesson", 0))
		if n > 1:
			break
		var act := "throw" if kind == "wall" else "jump"
		if ttc < 1.2:
			m.pending = m.pending.filter(func(a): return a == act and (ttc <= PASS[kind].x))   # too early or the other side: nothing happens
		on = ttc <= PASS[kind].x and ttc >= PASS[kind].y
		if on:
			which = act
			if n == 0 and ttc <= STOP[kind] and m.pending.is_empty():
				stopped = true
			elif n == 1 and m.pending.is_empty():
				want = SLOW[kind]
		break
	slow = want if want < slow else move_toward(slow, want, dt * 4.0)
	show = move_toward(show, 1.0 if on else 0.0, dt * 9.0)
	return 0.0 if stopped else slow


func draw() -> void:
	if show <= 0.0:
		return
	var size: Vector2 = m.get_viewport_rect().size
	var right := which == "throw"
	var col := VIOLET if right else GOLD
	var c := Vector2(size.x * (0.78 if right else 0.24), size.y * 0.865)
	if m.control_mode != "split":
		c = m.button_center(which)
	var a := show
	if m.control_mode == "split":
		# the whole side glows (touch anywhere on it), the other side steps back
		var half := size.x * 0.5
		var edge := size.x if right else 0.0
		m.draw_rect(Rect2(0.0 if right else half, 0, half, size.y), Color(0.01, 0.0, 0.05, 0.42 * a))
		var c0 := Color(col.r, col.g, col.b, 0.05 * a)
		var c1 := Color(col.r, col.g, col.b, (0.22 + 0.06 * sin(t * 7.0)) * a)
		m.draw_polygon(PackedVector2Array([Vector2(half, 0), Vector2(edge, 0), Vector2(edge, size.y), Vector2(half, size.y)]), PackedColorArray([c0, c1, c1, c0]))
	var r := 50.0
	for i in 2:
		var q := fmod(t * 0.9 + i * 0.5, 1.0)
		m.draw_arc(c, r + 62.0 * q, 0, TAU, 64, Color(col.r, col.g, col.b, (1.0 - q) * 0.8 * a), 4.0, true)
	m.draw_circle(c, r, Color(col.r, col.g, col.b, 0.42 * a), true, -1.0, true)
	m.draw_arc(c, r, 0, TAU, 64, Color(col.lightened(0.35), a), 5.0, true)
	var press := pow(absf(sin(t * 4.2)), 3.0)
	hand(c + Vector2(4, 6) + Vector2(16, 22) * (1.0 - press), (0.82 - 0.05 * press) * a, 1.0)
	word("TOUCH NOW!", c + Vector2(0, -r - 66.0), 42, Color.WHITE, a)
	var where := "  ·  anywhere on this side" if m.control_mode == "split" else ""
	word(("snap a hole" if right else "jump") + where, c + Vector2(0, -r - 28.0), 22, col.lightened(0.35), a)
	if not DisplayServer.is_touchscreen_available():
		word("or press  " + ("D" if right else "SPACE"), c + Vector2(-r - 100.0 if right else r + 150.0, 0), 20, Color(1, 1, 1, 0.75), a)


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
