@tool
extends Node2D
## One track piece inside a hand-made section (see section.gd).
## Drag a piece scene from scenes/pieces/ into a section scene and move it with the mouse.
## 1 m = 64 px. The ground is y = 0; up is negative y (Godot's 2D convention).

const Tuning = preload("res://scripts/tuning.gd")
const PX := Tuning.SECTION_PX_PER_M

@export_enum("wall", "glass", "hurdle", "gap", "brick", "step", "coin", "power", "takeoff",
	"wood", "red", "dropwall", "spring", "crumble") var kind: String = "wall":
	set(value):
		kind = value
		queue_redraw()
## Walls, glass and hurdles can stand on a brick or step: drag them onto it and they snap to its top.
## gap / brick / step: length along the track (m). wall: its width (0.5 normal, 3 wide, 4.5 big)
@export var width_m := 2.0:
	set(value):
		width_m = value
		queue_redraw()
## step: its height (m). (A brick's height is where you put it: its node is the brick's TOP.)
@export var height_m := 1.25:
	set(value):
		height_m = value
		queue_redraw()
## wall: this wall is meant to be holed in the air (coach + autopilot use it)
@export var air := false
## takeoff: draw / play a TAP (grey) instead of a full hold (white)
@export var tap := false:
	set(value):
		tap = value
		queue_redraw()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		# gaps and steps stand on the ground; walls, glass and hurdles stand on the ground OR on
		# the top of a brick / step under them (drag them up onto a brick and they snap to its top)
		if kind in ["gap", "step"] and position.y != 0.0:
			position.y = 0.0
		if kind in ["wall", "glass", "hurdle", "wood", "red", "dropwall"]:
			var w_m: float = Tuning.HURDLE_W if kind == "hurdle" else wall_w()
			var gy := surface_y(position.x + w_m * 0.5 * PX, position.y)
			if gy != position.y:
				position.y = gy
		# a take-off marker sits on a surface: the ground, or the top of a brick / step under it
		if kind in ["takeoff", "spring"]:
			var sy := surface_y(position.x + (Tuning.HITBOX_W if kind == "takeoff" else Tuning.SPRING_W) * 0.5 * PX, position.y)
			if sy != position.y:
				position.y = sy
		queue_redraw()


func warn_after_wall(min_m: float, box: Rect2) -> void:
	## D79: in the editor, a hurdle / gap inside a wall or too soon after one turns red:
	## inside a wall's hole the ceiling is 1.4 m, so you cannot jump until you are out of it.
	if not Engine.is_editor_hint():
		return
	var p := get_parent()
	if p == null:
		return
	for c in p.get_children():
		if c == self or not ("kind" in c) or not (c.kind in ["wall", "wood", "red", "dropwall"]):
			continue
		if absf(c.position.y - position.y) > 0.5 * PX:
			continue                       # on another level (a brick above / below)
		var end_px: float = c.position.x + c.wall_w() * PX
		var d := (position.x - end_px) / PX
		if position.x > c.position.x - 0.1 * PX and d < min_m:
			draw_rect(box, Color(1, 0.2, 0.2), false, 3.0)
			draw_string(ThemeDB.fallback_font, box.position + Vector2(0, -6), "too close to the wall (%.1f m, need %.1f)" % [maxf(d, 0.0), min_m], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.4, 0.4))
			return


func wall_w() -> float:
	## wall / glass: width_m (0.5 / 0.3 = normal; wider = a wide wall, D62). wood / red: fixed thickness.
	if kind in ["wood", "red"]:
		return Tuning.WALLS[kind]["thick"]
	return maxf(width_m, Tuning.WALLS["glass" if kind == "glass" else "brick"]["thick"])


func surface_y(x_px: float, near_y: float) -> float:
	## y (px) of the surface closest to near_y at x: the ground (0) or a brick / step top
	var best := 0.0
	var p := get_parent()
	if p == null:
		return best
	for c in p.get_children():
		if c == self or not ("kind" in c):
			continue
		var top := INF
		if c.kind in ["brick", "crumble"]:
			top = c.position.y
		elif c.kind == "step":
			top = -c.height_m * PX
		if top != INF and x_px >= c.position.x and x_px <= c.position.x + c.width_m * PX:
			if absf(top - near_y) < absf(best - near_y):
				best = top
	return best


func lands_on_me() -> bool:
	## brick only: does any take-off arc (hold or tap) come DOWN onto this brick's top?
	if position.y > 0.0:
		return true          # under the ground (inside a gap): you reach it by dropping in
	var p := get_parent()
	if p == null:
		return false
	for c in p.get_children():
		if not ("kind" in c) or c.kind != "takeoff":
			continue
		var y0: float = -c.position.y / PX
		for hold in [true, false]:
			var pts: PackedVector2Array = jump_points(design_speed(), hold, y0)
			var prev_feet := INF
			var g := Tuning.LAND_GRACE_X * PX
			for q in pts:
				var feet: float = c.position.y + q.y + Tuning.HITBOX_H * 0.5 * PX   # px, up = negative
				var left: float = c.position.x + q.x - Tuning.HITBOX_W * 0.5 * PX
				if prev_feet != INF and left + Tuning.HITBOX_W * PX + g > position.x and left - g < position.x + width_m * PX:
					var vy_m := (prev_feet - feet) / PX / Tuning.DT        # m/s, up = positive
					var crossing := vy_m <= 0.0 and prev_feet <= position.y and feet >= position.y
					var pop := vy_m <= Tuning.LAND_SNAP_VY and feet > position.y and feet <= position.y + Tuning.LAND_SNAP_UP * PX
					if crossing or pop:
						return true
				prev_feet = feet
	return false


func design_speed() -> float:
	var p := get_parent()
	if p != null and "design_speed" in p:
		return p.design_speed
	return Tuning.SPEED_START


static func jump_points(v: float, hold: bool, y_start: float) -> PackedVector2Array:
	## runner centre along a jump, in local pixels from the take-off spot (same physics as the game)
	var pts := PackedVector2Array()
	var y := y_start
	var vy := Tuning.JUMP_V
	var x := 0.0
	var top := y_start
	for i in 600:
		if vy > 0.0:
			vy -= (Tuning.G_HOLD if hold else Tuning.G_RELEASE) * Tuning.DT
		else:
			vy -= Tuning.G_FALL * Tuning.DT
		vy = maxf(vy, -Tuning.MAX_FALL)
		y += vy * Tuning.DT
		x += v * Tuning.DT
		top = maxf(top, y)
		# ends on the ground, or (from under the ground, when it cannot clear it) back where it started
		if vy < 0.0 and y <= (0.0 if top > 0.0 else y_start):
			break
		pts.append(Vector2((x + Tuning.HITBOX_W * 0.5) * PX, -(y - y_start + Tuning.HITBOX_H * 0.5) * PX))
	return pts


func _draw() -> void:
	match kind:
		"wall":
			var wh := (Tuning.WALL_H + position.y / PX) * PX       # walls reach the same top; on a brick they are shorter
			draw_rect(Rect2(0, -wh, wall_w() * PX, wh), Color(0.62, 0.3, 0.22))
			if wall_w() > 1.0:
				# wide wall: the hole is a tunnel; show the floor hole's height through it
				draw_rect(Rect2(0, -Tuning.HOLE_H * PX, wall_w() * PX, Tuning.HOLE_H * PX), Color(0.2, 0.1, 0.25, 0.35))
			if air:
				draw_rect(Rect2(-4, -2.6 * PX, wall_w() * PX + 8, 1.6 * PX), Color(0.75, 0.4, 1.0, 0.35))
		"wood", "red", "dropwall":
			var wh2 := (Tuning.WALL_H + position.y / PX) * PX
			var wc := Color(0.55, 0.37, 0.2) if kind == "wood" else (Color(0.72, 0.1, 0.14) if kind == "red" else Color(0.62, 0.3, 0.22))
			draw_rect(Rect2(0, -wh2, wall_w() * PX, wh2), wc)
			if kind == "dropwall":
				# falls from the sky just before you reach it: arrow down
				var mx := wall_w() * 0.5 * PX
				draw_line(Vector2(mx, -wh2 - 1.5 * PX), Vector2(mx, -wh2 - 0.3 * PX), Color(1, 0.4, 0.3), 4)
				draw_colored_polygon(PackedVector2Array([Vector2(mx, -wh2), Vector2(mx - 12, -wh2 - 18), Vector2(mx + 12, -wh2 - 18)]), Color(1, 0.4, 0.3))
			if air:
				draw_rect(Rect2(-4, -2.6 * PX, wall_w() * PX + 8, 1.6 * PX), Color(0.75, 0.4, 1.0, 0.35))
		"spring":
			draw_rect(Rect2(0, -Tuning.SPRING_H * PX, Tuning.SPRING_W * PX, Tuning.SPRING_H * PX), Color(0.3, 0.3, 0.35))
			draw_rect(Rect2(0, -(Tuning.SPRING_H + 0.08) * PX, Tuning.SPRING_W * PX, 0.08 * PX), Color(0.35, 1.0, 0.55))
			if Engine.is_editor_hint():
				# the launch arc (always the same): body-centre path
				var sp := Tuning.spring_path()
				var v2 := design_speed()
				var l0 := 0.1 - Tuning.HITBOX_W
				var pts := PackedVector2Array()
				for k in sp.size():
					pts.append(Vector2((l0 + v2 * Tuning.DT * (k + 1) + Tuning.HITBOX_W * 0.5) * PX, -(sp[k] + Tuning.HITBOX_H * 0.5) * PX))
				if pts.size() > 1:
					draw_polyline(pts, Color(0.5, 1.0, 0.7, 0.85), 3.0)
		"crumble":
			var cr := Rect2(0, 0, width_m * PX, (Tuning.BRICK_LOW[1] - Tuning.BRICK_LOW[0]) * PX)
			draw_rect(cr, Color(0.7, 0.42, 0.25))
			var cxp := 0.35 * PX
			while cxp < width_m * PX:
				draw_polyline(PackedVector2Array([Vector2(cxp, 0), Vector2(cxp + 6, 6), Vector2(cxp + 1, 12), Vector2(cxp + 7, cr.size.y)]), Color(0.35, 0.18, 0.1), 2.0)
				cxp += 0.7 * PX
			if Engine.is_editor_hint():
				draw_rect(cr.grow(3), Color(0.3, 1.0, 0.4) if lands_on_me() else Color(1.0, 0.25, 0.25), false, 3.0)
		"glass":
			var gh := (Tuning.WALL_H + position.y / PX) * PX
			draw_rect(Rect2(0, -gh, wall_w() * PX, gh), Color(0.6, 0.85, 1.0, 0.5))
		"hurdle":
			draw_rect(Rect2(0, -Tuning.HURDLE_H * PX, Tuning.HURDLE_W * PX, Tuning.HURDLE_H * PX), Color(0.95, 0.75, 0.2))
			warn_after_wall(Tuning.HURDLE_MIN_AFTER_WALL_M, Rect2(-4, -Tuning.HURDLE_H * PX - 4, Tuning.HURDLE_W * PX + 8, Tuning.HURDLE_H * PX + 8))
		"gap":
			warn_after_wall(Tuning.GAP_MIN_AFTER_WALL_M, Rect2(-4, -8, width_m * PX + 8, 16))
			# the hole goes down to the fall line; bricks can be placed inside it (under the ground)
			var deep := -Tuning.FALL_DEATH_Y * PX
			draw_rect(Rect2(0, 0, width_m * PX, deep), Color(0.09, 0.06, 0.1))
			draw_rect(Rect2(-5, 0, 5, deep), Color(0.3, 0.17, 0.15))              # cliff faces
			draw_rect(Rect2(width_m * PX, 0, 5, deep), Color(0.3, 0.17, 0.15))
			draw_rect(Rect2(0, -4, width_m * PX, 4), Color(1, 0.3, 0.3, 0.8))
		"brick":
			var br := Rect2(0, 0, width_m * PX, (Tuning.BRICK_LOW[1] - Tuning.BRICK_LOW[0]) * PX)
			draw_rect(br, Color(0.78, 0.45, 0.25))
			if Engine.is_editor_hint():
				# green = some jump arc lands on it; red = nothing can reach it
				draw_rect(br.grow(3), Color(0.3, 1.0, 0.4) if lands_on_me() else Color(1.0, 0.25, 0.25), false, 3.0)
		"step":
			draw_rect(Rect2(0, -height_m * PX, width_m * PX, height_m * PX), Color(0.45, 0.4, 0.42))
		"coin":
			draw_circle(Vector2.ZERO, Tuning.COIN_R * PX, Color(1.0, 0.82, 0.2))
		"power":
			draw_circle(Vector2.ZERO, Tuning.POWER_R * PX, Color(0.75, 0.5, 1.0))
		"takeoff":
			draw_line(Vector2(Tuning.HITBOX_W * 0.5 * PX, 0), Vector2(Tuning.HITBOX_W * 0.5 * PX, -0.4 * PX), Color(0.4, 1.0, 0.5), 4)
			if Engine.is_editor_hint():
				var v := design_speed()
				var y0 := -position.y / PX
				var hold_pts := jump_points(v, not tap, y0)
				if hold_pts.size() > 1:
					# feet path: from the ground, up, and back to the ground (the real "n")
					var feet := PackedVector2Array([Vector2(Tuning.HITBOX_W * 0.5 * PX, 0)])
					var top_i := 0
					for i in hold_pts.size():
						feet.append(hold_pts[i] + Vector2(0, Tuning.HITBOX_H * 0.5 * PX))
						if hold_pts[i].y < hold_pts[top_i].y:
							top_i = i
					feet.append(Vector2(hold_pts[-1].x + v * Tuning.DT * PX, y0 * PX))
					draw_polyline(feet, Color(0.5, 1.0, 0.6, 0.5), 2.0)
					# ghost runner at the top of the jump
					var c := hold_pts[top_i]
					draw_rect(Rect2(c - Vector2(Tuning.DRAW_W, Tuning.DRAW_H) * 0.5 * PX, Vector2(Tuning.DRAW_W, Tuning.DRAW_H) * PX), Color(0.5, 0.95, 1.0, 0.25))
					# body-centre path: coins on this line are collected
					draw_polyline(hold_pts, Color(1, 1, 1, 0.85) if not tap else Color(0.7, 0.7, 0.7, 0.85), 3.0)
				if not tap:
					var tap_pts := jump_points(v, false, y0)
					if tap_pts.size() > 1:
						draw_polyline(tap_pts, Color(0.7, 0.7, 0.7, 0.4), 2.0)
