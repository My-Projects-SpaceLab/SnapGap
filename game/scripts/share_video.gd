extends Node
## D179 / D180: the replay as a real video to share (WhatsApp, Instagram, ...): the owner's share card (share_card.gd) with the
## replay playing in its window, with sound. The game draws the card frame by frame (not from the screen, so always 720 x 1280 and smooth), mixes the
## sound itself, and the phone's own encoder makes the mp4 (Android part: addons/snapgap_video, source in tools/android_video).
## On the PC in the Godot editor: the same video as an .avi file, to look at the card and the sound without a phone.

const Tuning = preload("res://scripts/tuning.gd")
const Card = preload("res://scripts/share_card.gd")
const Lines = preload("res://scripts/lines.gd")
const FPS := 30
const END_S := 1.0               # the last picture stays this much longer than in the game (time to read)
const MUSIC := 0.7               # the video always has its sound, also when the player has the music off

var m                            # the game (main.gd)
var busy := false
var stop := false
var clock_ms := 0                # the time for everything that twinkles in the video
var size := Vector2i(720, 1280)
var card_vp: SubViewport         # the card, 720 x 1280
var card: Node2D
var yuv_vp: SubViewport          # the same picture packed the way a video encoder wants it (NV12)
var layer: CanvasLayer
var bar: ProgressBar
var note: Label
var no: Label
var words := {}                  # what the card says
var all_cards := false           # checking tool: a picture of every heading
var raw_dir := ""                # checking tool: writes the exact encoder input to this folder

const YUV := "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D card : filter_nearest, repeat_disable;
uniform ivec2 sz;
vec3 px(int x, int y) { return texelFetch(card, ivec2(min(x, sz.x - 1), min(y, sz.y - 1)), 0).rgb; }
float one(int c, int y) {
	if (y < sz.y) { return 16.0 / 255.0 + dot(px(c, y), vec3(0.18259, 0.61423, 0.06201)); }
	int x = (c / 2) * 2;
	int r = (y - sz.y) * 2;
	vec3 a = (px(x, r) + px(x + 1, r) + px(x, r + 1) + px(x + 1, r + 1)) * 0.25;
	return 128.0 / 255.0 + dot(a, (c % 2 == 0) ? vec3(-0.10064, -0.33857, 0.43922) : vec3(0.43922, -0.39894, -0.04027));
}
void fragment() {
	ivec2 p = ivec2(floor(UV * vec2(float(sz.x / 3), float(sz.y * 3 / 2))));
	COLOR = vec4(one(p.x * 3, p.y), one(p.x * 3 + 1, p.y), one(p.x * 3 + 2, p.y), 1.0);
}"


func ready_to_share() -> bool:
	return raw_dir != "" or Engine.has_singleton("SnapGapVideo") or (OS.has_feature("editor") and OS.get_name() != "Web")


func share(text: String, w: Dictionary) -> bool:
	## makes the video of the last run and opens the phone's share menu. false = cannot here (then only the text is shared)
	if busy or m.replay_buf.size() < 20 or not ready_to_share():
		return busy
	words = w
	_run(text)
	return true


func _run(text: String) -> void:
	busy = true
	stop = false
	var from_state: String = m.state
	var from_t: float = m.replay_t
	if from_state != "replay":
		m.start_replay()
	var phone = Engine.get_singleton("SnapGapVideo") if Engine.has_singleton("SnapGapVideo") else null
	size = Vector2i(720, 1280)
	if phone != null and not phone.can(size.x, size.y):
		size = Vector2i(432, 768)
	var total: float = m.replay_duration() + END_S
	var n := int(total * FPS)
	_open_screen()
	await get_tree().process_frame
	await get_tree().process_frame
	var sound: PackedByteArray = sound_track(total)
	var rate := int(AudioServer.get_mix_rate())
	var avi = null
	var raw: FileAccess = null
	var ok := true
	if raw_dir != "":
		raw = FileAccess.open(raw_dir + "/video.nv12", FileAccess.WRITE)
		var sf := FileAccess.open(raw_dir + "/sound.f32", FileAccess.WRITE)
		sf.store_buffer(sound)
		sf.close()
	elif phone != null:
		ok = phone.start(size.x, size.y, FPS, sound, rate)
	else:
		avi = Avi.new()
		avi.open("user://snapgap_replay.avi", size, FPS, sound, rate)
	_open_card()
	if all_cards:
		await _cards()
		stop = true
	var i := 0
	while ok and not stop and i < n:
		var t := float(i) / FPS
		clock_ms = int(t * 1000.0)
		m.replay_t = minf(t, m.replay_duration())
		m.queue_redraw()
		await RenderingServer.frame_post_draw
		if avi != null:
			avi.add(card_vp.get_texture().get_image())
		else:
			var im := yuv_vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var data := im.get_data()
			if raw != null:
				raw.store_buffer(data)
			else:
				while not stop and phone.state() == 1 and not phone.addFrame(data):
					await get_tree().process_frame     # the encoder is still busy with the last pictures
				ok = phone.state() == 1
		i += 1
		bar.value = 100.0 * i / n
	var made := ok and not stop
	if raw != null:
		raw.close()
	elif avi != null:
		avi.close()
	elif phone != null:
		if not made:
			phone.cancel()
		else:
			phone.finish()
			while phone.state() == 1:
				await get_tree().process_frame
			made = phone.state() == 2
			if made:
				phone.share(text, "Share your run")
			else:
				push_warning("SnapGap video: " + str(phone.error()))
	_close()
	busy = false
	if from_state == "replay":
		m.replay_t = from_t
		m.replay_heard = m.replay_buf.size()
	else:
		m.end_replay()
	if stop:
		return
	if avi != null:
		m.say("TEST VIDEO SAVED (PC)", Color(0.6, 1.0, 0.8))
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path("user://snapgap_replay.avi"))
	elif not made:
		m.share_text(text)                 # this phone could not make the video: the text and the link, as before


func _cards() -> void:
	var i := 0
	for kind in Lines.SHARE:
		for l in Lines.SHARE[kind]:
			card.queue_free()
			card = Card.new()
			card.setup(m, Lines.share_words(l, kind, {"long": 2415, "short": 34, "best": 7078, "close": 6990}.get(kind, 850), 7078), float(size.x))
			card_vp.get_child(0).add_child(card)
			m.replay_t = [1.2, 5.0, 6.4, 8.0][i % 4]
			clock_ms = i * 370
			for f in 3:
				m.queue_redraw()
				await RenderingServer.frame_post_draw
			card_vp.get_texture().get_image().save_png(raw_dir + "/card_%02d.png" % i)
			i += 1


func _open_card() -> void:
	## a second view on the game's own drawing: only the card, exactly 720 x 1280
	yuv_vp = SubViewport.new()
	yuv_vp.size = Vector2i(size.x / 3, size.y * 3 / 2)
	yuv_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	yuv_vp.disable_3d = true
	card_vp = SubViewport.new()
	card_vp.size = size
	card_vp.disable_3d = true
	card_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# the replay is drawn for the game's own card window: move and size it so that it fills this card's window
	var from: Rect2 = m.replay_fr(m.get_viewport_rect().size, m.REPLAY_HOLE)
	var z := float(size.x) / Card.CARD.x
	var to := Rect2(Card.WINDOW.position * z, Card.WINDOW.size * z)
	var k := maxf(to.size.x / from.size.x, to.size.y / from.size.y)
	yuv_vp.add_child(card_vp)              # a child is drawn first: both show the same moment
	var over := CanvasLayer.new()          # the card itself, over the replay
	card_vp.add_child(over)
	card = Card.new()
	card.setup(m, words, float(size.x))
	over.add_child(card)
	var pack := ColorRect.new()
	pack.size = Vector2(yuv_vp.size)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = YUV
	mat.set_shader_parameter("card", card_vp.get_texture())
	mat.set_shader_parameter("sz", size)
	pack.material = mat
	yuv_vp.add_child(pack)
	card_vp.world_2d = m.get_viewport().world_2d     # the same drawing as on the screen
	add_child(yuv_vp)
	card_vp.canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, to.get_center() - from.get_center() * k)   # (only works once it is in the tree)


func _open_screen() -> void:
	## "Making your video" over the game (its own layer: it is not in the video)
	layer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var dark := ColorRect.new()
	dark.color = Color(0.025, 0.015, 0.07, 0.86)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dark)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size = Vector2(420, 0)
	box.add_theme_constant_override("separation", 22)
	layer.add_child(box)
	note = Label.new()
	note.text = "Making your video..."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_override("font", m.font)
	note.add_theme_font_size_override("font_size", 34)
	note.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	box.add_child(note)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(420, 14)
	for s in [["background", Color(1, 1, 1, 0.14)], ["fill", Color(0.55, 0.9, 1.0)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = s[1]
		sb.set_corner_radius_all(7)
		bar.add_theme_stylebox_override(s[0], sb)
	box.add_child(bar)
	no = Label.new()
	no.text = "Cancel"
	no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	no.add_theme_font_override("font", m.font)
	no.add_theme_font_size_override("font_size", 24)
	no.custom_minimum_size = Vector2(200, 60)
	no.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(no)


func on_cancel(p: Vector2) -> bool:
	return layer != null and no != null and no.get_global_rect().grow(16).has_point(p)


func _close() -> void:
	if yuv_vp != null:
		yuv_vp.queue_free()
	yuv_vp = null
	card_vp = null
	if layer != null:
		layer.queue_free()
	layer = null


# ---------------- the sound ----------------
func sound_track(total: float) -> PackedByteArray:
	## the run's song + every sound of the replay at its moment, lower in slow motion, like in the game. Stereo, 32-bit float
	var rate := AudioServer.get_mix_rate()
	var n := int(total * rate)
	var out := PackedVector2Array()
	out.resize(n)
	var slow: Vector2 = m.replay_slow_span()
	var s0 := slow.x
	var s1 := slow.x + (slow.y - slow.x) / Tuning.REPLAY_SLOW_SCALE
	var song: Array = m.replay_song
	var st = m.music_stream(String(song[0])) if song.size() == 2 else null
	if st != null:
		var pb: AudioStreamPlayback = st.instantiate_playback()
		pb.start(maxf(float(song[1]) - maxf(m.replay_crash_s, 0.0), 0.0))
		var a := pb.mix_audio(1.0, n)
		var full := db_to_linear(Tuning.MUSIC_DB + linear_to_db(MUSIC) - 1.0)
		var low := db_to_linear(-4.0)
		var y := Vector2.ZERO
		var k := 0.0                         # 0 = full song, 1 = slow motion (softer, far away)
		var step := 1.0 / (0.25 * rate)
		var cut := 1.0 - exp(-TAU * 1200.0 / rate)
		var i0 := int(s0 * rate)
		var i1 := int(s1 * rate)
		var fade := int(0.8 * rate)
		for i in mini(n, a.size()):
			var x := a[i]
			y += (x - y) * cut
			k = clampf(k + (step if i >= i0 and i < i1 else -step), 0.0, 1.0)
			var g := full * minf(1.0, minf(float(i) / (0.2 * rate), float(n - i) / fade))
			out[i] = (x * (1.0 - k) + y * low * k) * g
	var heard := -1
	var t := 0.0
	while t < m.replay_duration():
		var at := clampi(int(m.replay_clock(t) * m.replay_rate()), 0, m.replay_buf.size() - 1)
		var is_slow := t > s0 and t <= s1
		for i in range(heard + 1, at + 1):
			for e in m.replay_buf[i].get("snd", []):
				if m.sfx.has(e[0]):
					var g: float = db_to_linear(float(m.SFX_DB.get(e[0], 0.0)) + float(e[2]) - (3.0 if is_slow else 1.0))
					_add(out, int(t * rate), m.sfx[e[0]], float(e[1]) * (0.72 if is_slow else 1.0), g, rate)
		heard = maxi(heard, at)
		t += 1.0 / 120.0
	return out.to_byte_array()


func _add(out: PackedVector2Array, at: int, st: AudioStream, pitch: float, gain: float, rate: float) -> void:
	var n := mini(int(st.get_length() / pitch * rate), out.size() - at)
	if n <= 0:
		return
	var pb: AudioStreamPlayback = st.instantiate_playback()
	pb.start(0.0)
	var a := pb.mix_audio(pitch, n)
	for i in mini(n, a.size()):
		out[at + i] += a[i] * gain


# ---------------- PC test file (editor only): .avi with jpg pictures ----------------
class Avi:
	var f: FileAccess
	var pcm: PackedByteArray
	var idx := PackedByteArray()
	var frames := 0
	var per := 0
	var movi := 0
	var marks := []

	func _u32(b: PackedByteArray, v: int) -> void:
		b.resize(b.size() + 4)
		b.encode_u32(b.size() - 4, v)

	func _tag(s: String) -> void:
		f.store_buffer(s.to_ascii_buffer())

	func open(path: String, sz: Vector2i, fps: int, snd: PackedByteArray, rate: int) -> void:
		var fl := snd.to_float32_array()
		pcm.resize(fl.size() * 2)
		for i in fl.size():
			pcm.encode_s16(i * 2, int(clampf(fl[i], -1.0, 1.0) * 32767.0))
		per = int(rate / fps) * 4
		f = FileAccess.open(path, FileAccess.WRITE)
		_tag("RIFF"); marks.append(f.get_position()); f.store_32(0); _tag("AVI ")
		_tag("LIST"); f.store_32(4 + 64 + 124 + 100); _tag("hdrl")
		_tag("avih"); f.store_32(56)
		for v in [1000000 / fps, 0, 0, 0x10]: f.store_32(v)
		marks.append(f.get_position())
		for v in [0, 0, 2, 0, sz.x, sz.y, 0, 0, 0, 0]: f.store_32(v)
		_tag("LIST"); f.store_32(116); _tag("strl"); _tag("strh"); f.store_32(56); _tag("vids"); _tag("MJPG")
		for v in [0, 0, 0, 1, fps, 0]: f.store_32(v)
		marks.append(f.get_position())
		for v in [0, 0, 0xffffffff, 0]: f.store_32(v)
		f.store_16(0); f.store_16(0); f.store_16(sz.x); f.store_16(sz.y)
		_tag("strf"); f.store_32(40); f.store_32(40); f.store_32(sz.x); f.store_32(sz.y); f.store_16(1); f.store_16(24); _tag("MJPG")
		for v in [sz.x * sz.y * 3, 0, 0, 0, 0]: f.store_32(v)
		_tag("LIST"); f.store_32(92); _tag("strl"); _tag("strh"); f.store_32(56); _tag("auds"); f.store_32(0)
		for v in [0, 0, 0, 4, rate * 4, 0, pcm.size() / 4, 0, 0xffffffff, 4, 0, 0]: f.store_32(v)
		_tag("strf"); f.store_32(16); f.store_16(1); f.store_16(2); f.store_32(rate); f.store_32(rate * 4); f.store_16(4); f.store_16(16)
		_tag("LIST"); marks.append(f.get_position()); f.store_32(0); movi = f.get_position(); _tag("movi")

	func _chunk(id: String, d: PackedByteArray) -> void:
		idx.append_array(id.to_ascii_buffer()); _u32(idx, 0x10); _u32(idx, f.get_position() - movi); _u32(idx, d.size())
		_tag(id); f.store_32(d.size()); f.store_buffer(d)
		if d.size() % 2 == 1: f.store_8(0)

	func add(im: Image) -> void:
		im.convert(Image.FORMAT_RGB8)
		_chunk("00dc", im.save_jpg_to_buffer(0.92))
		if frames * per < pcm.size():
			_chunk("01wb", pcm.slice(frames * per, mini((frames + 1) * per, pcm.size())))
		frames += 1

	func close() -> void:
		var e := f.get_position()
		_tag("idx1"); f.store_32(idx.size()); f.store_buffer(idx)
		var whole := f.get_position()
		for q in [[marks[0], whole - 8], [marks[1], frames], [marks[2], frames], [marks[3], e - movi]]:
			f.seek(q[0]); f.store_32(q[1])
		f.close()
