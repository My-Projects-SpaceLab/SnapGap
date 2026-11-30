extends Node2D
## Coin lab: a test bench for coin and piece placement.
## Open scenes/coin_lab.tscn and press F6 (Run Current Scene).
## It shows ONE piece, frozen, built by the same placement.gd the game uses, with the exact jump
## paths drawn from each take-off spot, so you can see whether coins sit where a player goes.
##   Left / Right : previous / next piece
##   Up / Down    : speed + / - 0.5 m/s
##   T            : show / hide the tap path (white = full hold, grey = tap)
##   R            : new random roll (gap widths, row lengths)
## Change numbers in tuning.gd (COIN_*, BRICK_*, STEP_*), re-run, compare. When it looks right,
## the game already uses it.

const Tuning = preload("res://scripts/tuning.gd")
const Placement = preload("res://scripts/placement.gd")
const KINDS := ["wall", "glass", "hurdle", "pit", "hurdle_wall", "bridge", "brick_row",
	"brick_stairs", "step", "step_up", "brick_gap"]
const PIECE_X := 10.0
const VIEW_W_M := 34.0

var kind_i := 2
var speed := Tuning.SPEED_START
var show_tap := true
var seed_n := 1
var objs: Array = []
var res := {}
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	rebuild()


func rebuild() -> void:
	objs.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var st: Dictionary = Tuning.stage_at(1000.0)
	res = Placement.place(objs, KINDS[kind_i], PIECE_X, st, speed, rng)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).physical_keycode:
		KEY_RIGHT:
			kind_i = (kind_i + 1) % KINDS.size()
		KEY_LEFT:
			kind_i = (kind_i - 1 + KINDS.size()) % KINDS.size()
		KEY_UP:
			speed = minf(speed + 0.5, Tuning.SPEED_START + Tuning.SPEED_GAIN)
		KEY_DOWN:
			speed = maxf(speed - 0.5, 5.0)
		KEY_T:
			show_tap = not show_tap
		KEY_R:
			seed_n += 1
		_:
			return
	rebuild()


# ---------------- drawing ----------------
func ppm() -> float:
	return get_viewport_rect().size.x / VIEW_W_M


func gy() -> float:
	return get_viewport_rect().size.y * 0.72


func w2s(x: float, y: float) -> Vector2:
	return Vector2((x + 2.0) * ppm(), gy() - y * ppm())


func wrect(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(w2s(x, y + h), Vector2(w, h) * ppm())


func label(s: String, pos: Vector2, sz: int, col: Color) -> void:
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func start_height(take: float) -> float:
	## top of the block under the take-off spot (0 = ground)
	var top := 0.0
	var cx := take + Tuning.HITBOX_W * 0.5
	for o in objs:
		if o["t"] == "block" and cx >= o["x"] and cx <= o["x"] + o["w"]:
			top = maxf(top, o["y1"])
	return top


func jump_points(take: float, hold: bool, y_start: float) -> PackedVector2Array:
	## runner centre along a jump taken at x = take (same integration as the game)
	var pts := PackedVector2Array()
	var y := y_start
	var vy := Tuning.JUMP_V
	var released := not hold
	var x := take
	for i in 600:
		if vy > 0.0:
			vy -= (Tuning.G_RELEASE if released else Tuning.G_HOLD) * Tuning.DT
		else:
			vy -= Tuning.G_FALL * Tuning.DT
		vy = maxf(vy, -Tuning.MAX_FALL)
		y += vy * Tuning.DT
		x += speed * Tuning.DT
		if y <= 0.0:
			break
		pts.append(w2s(x + Tuning.HITBOX_W * 0.5, y + Tuning.HITBOX_H * 0.5))
	return pts


func _draw() -> void:
	var size := get_viewport_rect().size
	var p := ppm()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.12, 0.2))
	# ground with pits
	var cur := -2.0
	for o in objs:
		if o["t"] == "pit":
			var a := w2s(cur, 0.0)
			var b := w2s(o["x"], 0.0)
			draw_rect(Rect2(a, Vector2(b.x - a.x, size.y - a.y)), Color(0.42, 0.24, 0.2))
			cur = o["x"] + o["w"]
	var a2 := w2s(cur, 0.0)
	draw_rect(Rect2(a2, Vector2(size.x - a2.x, size.y - a2.y)), Color(0.42, 0.24, 0.2))
	# metre ruler
	for m in range(-2, int(VIEW_W_M)):
		var t := w2s(float(m), 0.0)
		draw_line(t, t + Vector2(0, 14 if m % 5 == 0 else 6), Color(1, 1, 1, 0.4), 1)
		if m % 5 == 0:
			label("%d m" % m, t + Vector2(2, 30), 12, Color(1, 1, 1, 0.5))
	# pieces
	for o in objs:
		match o["t"]:
			"wall":
				var col := Color(0.62, 0.3, 0.22) if o["mat"] == "brick" else Color(0.6, 0.85, 1.0, 0.5)
				var base := -3.0 if o.get("deep", false) else 0.0
				draw_rect(wrect(o["x"], base, o["w"], Tuning.WALL_H - base), col)
			"hurdle":
				draw_rect(wrect(o["x"], 0.0, o["w"], Tuning.HURDLE_H), Color(0.95, 0.75, 0.2))
			"block":
				var c := Color(0.45, 0.4, 0.42) if o["solid"] else Color(0.78, 0.45, 0.25)
				draw_rect(wrect(o["x"], o["y0"], o["w"], o["y1"] - o["y0"]), c)
	# jump paths from every take-off spot
	var n_coins := 0
	for o in objs:
		if o.has("take"):
			var take: float = o["take"]
			var y0 := start_height(take)
			var tp := w2s(take + Tuning.HITBOX_W * 0.5, y0)
			draw_line(tp, tp + Vector2(0, -0.3 * p), Color(0.5, 1.0, 0.6), 3)
			var hold_pts := jump_points(take, true, y0)
			if hold_pts.size() > 1:
				draw_polyline(hold_pts, Color(1, 1, 1, 0.8), 2.0)
			if show_tap:
				var tap_pts := jump_points(take, false, y0)
				if tap_pts.size() > 1:
					draw_polyline(tap_pts, Color(1, 1, 1, 0.3), 2.0)
	for o in objs:
		if o["t"] == "coin":
			n_coins += 1
			draw_circle(w2s(o["x"], o["y"]), Tuning.COIN_R * p, Color(1.0, 0.82, 0.2))
	if res.get("has_spot", false):
		var sp: Vector2 = res["spot"]
		draw_circle(w2s(sp.x, sp.y), Tuning.POWER_R * p, Color(0.75, 0.5, 1.0, 0.8))
	# runner size reference at the first take-off spot
	label("COIN LAB   piece: %s   speed: %.1f m/s   coins: %d   held jump: %.1f m long, %.2f m high" % [
		KINDS[kind_i], speed, n_coins, Tuning.jump_len(speed), Tuning.held_path()[Tuning.peak_tick()]],
		Vector2(16, 30), 18, Color.WHITE)
	label("Left/Right piece   Up/Down speed   T tap path   R reroll    white = full hold, grey = tap, green tick = take-off spot, purple = power-up spot",
		Vector2(16, 56), 14, Color(1, 1, 1, 0.6))
