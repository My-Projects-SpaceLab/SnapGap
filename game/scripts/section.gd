@tool
extends Node2D
## A hand-made section of track (20-40 m). Build it in the Godot editor:
##   1. Duplicate a file in sections/ (or make a new scene with a Node2D root and this script).
##   2. Drag piece scenes from scenes/pieces/ into the 2D view; move them with the mouse.
##   3. Put a TAKEOFF marker where the player should jump: it draws the jump path live
##      (white = full hold, grey = tap) at this section's design speed.
##   4. Press "Snap coins to jump paths" in the Inspector to put every coin exactly on a path.
##   5. Test it: with this section open, press F6 (Run Current Scene). It plays on a loop.
## The game stretches the section with speed, so its timing stays the same at any speed.
## 1 m = 64 px. The ground is y = 0; up is negative y.

const Tuning = preload("res://scripts/tuning.gd")
const PX := Tuning.SECTION_PX_PER_M

## first stage this section may appear in (0 = Warm-up, 1 = Leaps, 2 = Rhythm, 3 = Air holes, ...)
@export_range(0, 10) var stage_from := 0
## last stage this section may appear in (10 = to the end)
@export_range(0, 10) var stage_to := 10
## easy / medium / hard: each stage mixes them in its own amounts (tuning.gd STAGES "mix")
@export_enum("easy", "medium", "hard") var difficulty: String = "medium"
## intro: played first, once, when the run reaches stage_from (introduces something new)
@export var intro := false
## land = normal; water = the sea (5,000-7,000 m: placed end to end, start and end on a sea-level
## platform, a gap under the whole section); water_exit = the last one, climbs back onto land
@export_enum("land", "water", "water_exit") var zone: String = "land"
## how often it is picked compared to other sections
@export var weight := 1.0
## the speed you designed it at (m/s); the game stretches it for other speeds
@export var design_speed := 8.0:
	set(value):
		design_speed = value
		queue_redraw()
		for c in get_children():
			c.queue_redraw()
@export_multiline var notes := ""
@export_tool_button("Snap coins to jump paths") var snap_action = snap_coins


func _ready() -> void:
	# Pressing F6 on a section: open the test bench and play THIS section on a loop.
	if not Engine.is_editor_hint() and get_tree().current_scene == self and scene_file_path != "":
		_start_bench.call_deferred()


func _start_bench() -> void:
	var bench_scene := load("res://scenes/play_section.tscn") as PackedScene
	var mine := load(scene_file_path) as PackedScene
	if bench_scene == null or mine == null:
		return
	var bench := bench_scene.instantiate()
	bench.set("section", mine)
	get_tree().root.add_child(bench)
	get_tree().current_scene = bench
	queue_free()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()


func length_m() -> float:
	var end := 0.0
	for c in get_children():
		if "kind" in c:
			var w := 0.5
			if c.kind in ["gap", "brick", "step", "wall", "glass", "crumble"]:
				w = c.width_m
			elif c.kind in ["wood", "red"]:
				w = Tuning.WALLS[c.kind]["thick"]
			elif c.kind == "spring":
				w = Tuning.SPRING_W
			elif c.kind == "dropwall":
				w = maxf(c.width_m, 0.5)
			end = maxf(end, c.position.x / PX + w)
	return end


func snap_coins() -> void:
	## move every coin to the nearest point on any take-off marker's jump path
	var paths: Array = []
	for c in get_children():
		if "kind" in c and c.kind == "takeoff":
			var pts: PackedVector2Array = c.jump_points(design_speed, not c.tap, -c.position.y / PX)
			var moved := PackedVector2Array()
			for p in pts:
				moved.append(p + c.position)
			paths.append(moved)
	if paths.is_empty():
		return
	for c in get_children():
		if "kind" in c and c.kind == "coin":
			var best: Vector2 = c.position
			var best_d := INF
			for path in paths:
				for p in path:
					var d := absf(p.x - c.position.x)
					if d < best_d:
						best_d = d
						best = p
			if best_d < 1.5 * PX:
				c.position = best


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var L := maxf(length_m(), 10.0) + 2.0
	# ground and metre grid
	draw_line(Vector2(-2 * PX, 0), Vector2(L * PX, 0), Color(0.75, 0.45, 0.32), 3)
	for m in range(-2, int(L) + 1):
		var big := m % 5 == 0
		draw_line(Vector2(m * PX, 0), Vector2(m * PX, -(12 if big else 6)), Color(1, 1, 1, 0.5 if big else 0.25), 1)
	# height guides: runner, low bricks, high bricks, and under the ground (inside gaps) two brick layers
	for h in [Tuning.HITBOX_H, Tuning.BRICK_LOW[1], Tuning.BRICK_HIGH[1], Tuning.BRICK_UNDER[1], Tuning.BRICK_UNDER2[1]]:
		draw_dashed_line(Vector2(-2 * PX, -h * PX), Vector2(L * PX, -h * PX), Color(1, 1, 1, 0.12), 1, 8)
	# sea level (water sections): platforms go on SEA_TOP, the water is just below
	if zone != "land":
		draw_dashed_line(Vector2(-2 * PX, -Tuning.SEA_TOP * PX), Vector2(L * PX, -Tuning.SEA_TOP * PX), Color(0.5, 0.8, 1.0, 0.5), 2, 10)
		draw_rect(Rect2(-2 * PX, -Tuning.WATER_Y * PX, (L + 2) * PX, 2.0 * PX), Color(0.1, 0.3, 0.55, 0.35))
	# fall line: below this you are dead
	draw_dashed_line(Vector2(-2 * PX, -Tuning.FALL_DEATH_Y * PX), Vector2(L * PX, -Tuning.FALL_DEATH_Y * PX), Color(1, 0.3, 0.3, 0.35), 2, 10)
	# section start and end
	draw_line(Vector2(0, 0), Vector2(0, -5 * PX), Color(0.4, 1, 0.5, 0.5), 2)
	draw_line(Vector2(length_m() * PX, 0), Vector2(length_m() * PX, -5 * PX), Color(1, 0.5, 0.4, 0.5), 2)
