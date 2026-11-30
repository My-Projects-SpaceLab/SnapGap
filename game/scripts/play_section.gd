extends "res://scripts/main.gd"
## Section test bench: plays ONE hand-made section on a loop.
## Open scenes/play_section.tscn, pick a section in the Inspector (Section), press F6.
## Keys: + / - change speed by 0.5 m/s, B autopilot, N autopilot skill, F3 dev numbers, R restart.
## White lines = the jump path from each take-off marker at the current speed.

## the section to test (drag a file from res://sections/ here)
@export var section: PackedScene
## 0 = the section's own design speed
@export var speed_override := 0.0


func _ready() -> void:
	super._ready()
	if section != null:
		test_tpl = section_template(section)
		test_speed = speed_override if speed_override > 0.0 else float(test_tpl["design_speed"])
	tutorial_done = true
	show_debug = true
	start_run()
	speed = test_speed
