extends Control
## SOUND LAB (test only, not part of the game; delete the sound_lab folder when done).
## Open scenes: sound_lab/sound_lab.tscn and press F6. Click a sound to hear it.
## "Perfect streak" plays the 5 Perfect chimes in a row (rising), like 5 Perfects in the game.
## The sounds are made by tools/make_sfx.py: change them there and run it again.

var player: AudioStreamPlayer
var sounds := {}


func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 20
	box.offset_top = 14
	box.offset_right = -20
	add_child(box)
	var title := Label.new()
	title.text = "SOUND LAB - click a sound (test only, not in the game)"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	var f := FileAccess.open("res://sound_lab/sfx/list.json", FileAccess.READ)
	if f == null:
		title.text = "No sounds: run  python3 tools/make_sfx.py"
		return
	var list = JSON.parse_string(f.get_as_text())
	for item in list:
		var n: String = item["name"]
		var st = load("res://sound_lab/sfx/%s.wav" % n)
		if st == null:
			continue
		sounds[n] = st
		var b := Button.new()
		b.text = "%s  -  %s" % [n, item["what"]]
		b.custom_minimum_size = Vector2(390, 34)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): play(n))
		grid.add_child(b)
	var streak := Button.new()
	streak.text = ">> Perfect streak (1 to 5 in a row)"
	streak.custom_minimum_size = Vector2(390, 34)
	streak.pressed.connect(play_streak)
	grid.add_child(streak)


func play(n: String) -> void:
	if sounds.has(n):
		player.stream = sounds[n]
		player.play()


func play_streak() -> void:
	for i in 5:
		play("perfect_%d" % (i + 1))
		await get_tree().create_timer(0.45).timeout
