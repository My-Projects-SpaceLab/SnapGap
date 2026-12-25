extends Node2D
## SnapGap prototype: runner, jump, magic hole, walls, glass, hurdles, gaps, bricks, steps,
## power-ups, stages, breathers, first-run tutorial, two control modes. Grey boxes only.
## Every number lives in tuning.gd. Piece and coin placement lives in placement.gd.
## Everything is drawn in _draw (no Control nodes). F3 = dev mode (extra info on screen).

const Tuning = preload("res://scripts/tuning.gd")
const Placement = preload("res://scripts/placement.gd")
const Piece = preload("res://scripts/piece.gd")
const Lines = preload("res://scripts/lines.gd")

# ---------------- saved data ----------------
var best := 0
var tutorial_done := false
var control_mode := "split"      # "split" (Mode A) or "buttons" (Mode B)
var dead_zone := 0.0             # Mode A: middle part of the screen that ignores touches (D118: Off by default)
# Step 4 (owner's friend): horizontal ovals BELOW the land, so they never cover Gappi or the action.
# Fractions of the screen. Width / height / see-through are set on the Buttons screen (Settings).
const BTN_JUMP_DEFAULT := Rect2(0.02, 0.805, 0.18, 0.175)
const BTN_THROW_DEFAULT := Rect2(0.80, 0.805, 0.18, 0.175)
var btn_jump := BTN_JUMP_DEFAULT   # Mode B touch areas (Mode A: the same ovals are drawn as a guide)
var btn_throw := BTN_THROW_DEFAULT
var btn_alpha := 0.8             # owner: 80% by default (0 = hidden, 1 = solid)
var btn_press := {}              # "jump"/"throw" -> time pressed (ms), for the press animation
var recharge_total := 0.1
var tut_jump_told := false
var combo_t := -9.0
var combo_shatter_t := -1.0      # A5: the broken combo chip flying apart
var combo_shatter_n := 0
var shards: Array = []
var trail: Array = []            # A5: Gappi's past screen positions for the combo trail
var death_info := ""             # A6: "0.06 s late  ·  212 m from your best"
# step 5: ego
var recent_runs: Array = []      # last 20 run distances (saved)
var shown_lines: Array = []      # last 10 game-over lines shown (saved)
var last_mock_run := -9          # run number of the last mocking / funny line (saved)
var death_marks: Array = []      # last 3 crashes: {m, pick} -> a see-through dizzy Gappi on the track (saved)
var last_death_sec := ""         # the section of the last crash and how many crashes there in a row (saved)
var death_sec_n := 0
var run_best_chain := 0
var runs_since_best := 0         # runs without a new best (saved)
var go_line := {}                # this game over's line: {text, box, col}
var revenge_next := false
# D137 owner (replaces the revenge run): the section that beat you comes back in the next run, at the
# same distance, until you get through it (max NEMESIS_TRIES runs). No button: it just comes.
const NEMESIS_TRIES := 3
var nemesis := {}                # {name, m, tries}
var nem_spans: Array = []        # this run's hand-made sections: {name, x0, x1}
var nem_live := {}               # the nemesis placed in this run: {x0, x1, warned, done}
var revenge := false             # retried within 3 s: x2 points for the first REVENGE_M metres
const REVENGE_M := 300.0
var run_mood := "mixed"          # step 6
var gauntlet_t := 0.0
var next_gauntlet_m := 1000.0              # when the combo last went up (the chip pops)
const FIRST_RUNS_HINTS := 3      # step 4: arrows point at the right oval during the first 3 runs
var show_debug := false          # dev mode (F3): stage names, death reasons, numbers

# ---------------- run state ----------------
var state := "ready"             # loading, ready (home), play, dead, pause, settings, skins, edit
var tutorial := false
var rng := RandomNumberGenerator.new()
var px := 0.0                    # runner hitbox left edge (m)
var ry := 0.0                    # runner feet height (m)
var prev_px := 0.0               # D149: where the runner was at the last physics tick (smooth drawing)
var prev_ry := 0.0
var vy := 0.0
var on_ground := true
var coyote := 0.0
var jbuffer := 0.0
var rise_t := 0.0
var jump_released := false       # D43: once you let go during a rise, the heavier gravity stays
var key_jump_held := false
var jump_fingers := {}           # touch index -> true
var finger_action := {}          # touch index -> "jump" / "throw"
var pending := []                # actions to run on the next physics tick
var recharge := 0.0
var throw_waiting := false
var objs: Array = []
var next_spawn_x := 0.0
var speed := 6.0
var points := 0
var combo := 1
var freeze := 0.0
var slowmo_t := 0.0
var msg := ""
var msg_t := 0.0
var msg_col := Color.WHITE
var banner := ""
var banner_t := 0.0
var last_stage := -1
var death_cause := ""
var dead_t := 0.0
var flash_t := 0.0
var last_grade := ""
var last_ttc := 0.0
var next_breather_m := Tuning.BREATHER_FIRST_M
var breather_t := -1.0
var dip_mul := 1.0
var run_time := 0.0
var origin := 0.0                # px where this run started (tutorial flows into the run)
var tscale := 1.0                # game time scale, eased (near-miss slow-mo)
var orb_fx := ""                 # D149: the Mystery Orb effect now (warning or active), "" = none
var orb_t := 0.0                 # seconds since the orb was taken
var orb_last := ""               # never the same effect twice in a row
var next_orb_m := 0.0
var last_orb_m := -1000.0         # D150: where the last orb / power-up went (they keep ORB_POWER_GAP_M apart)
var last_power_m := -1000.0
var calm_add_m := 0.0            # D150: breathing room to add before the next piece (after the orb)
var orb_calm_end_m := 0.0        # D150: where the effect ends (a short calm there), 0 = none
var world_xf := Transform2D.IDENTITY   # D149: upside down / mirror: the whole world is drawn through this
var cur_xf := Transform2D.IDENTITY
var world_flip := false
var belly_glow_tex: GradientTexture2D
var blackout_tex: GradientTexture2D
var replay_buf: Array = []       # D149: the last seconds of the run (one light copy per physics tick)
var replay_t := 0.0
var replay_tick := 0
var replay_auto := false         # play it by itself before the card (SO CLOSE)
var replay_after_t := 0.0        # D151: seconds recorded after the crash
var replay_crash_s := -1.0       # D151: where the crash is in the recording (seconds), -1 = no crash in it
var replay_drawing := false
var replay_xf := Transform2D.IDENTITY   # D150: the world drawn small inside the replay card's video window
var replay_card_tex: Texture2D
var replay_hold_t := 0.0
var replay_logo_tex: Texture2D
var replay_face_tex: Texture2D
var replay_gap := 0.0            # metres short of the record (0 = not a near miss)
var coins_run := 0
var perk_orbs := 0               # D161: Mystery Orbs taken this run (Lilac: the first is good)
var perk_combo_saves := 0        # D161: Peach: slips forgiven this run
var perk_powers := 0             # D161: power-ups placed this run (Snow: the first 2 are Shields)
var perk_coin_frac := 0.0          # D161 Gold: the half coins carried to the next coin
var perk_coin_n := 0             # D161: coins placed this run (Gold: every 10th is a lucky coin)
var run_ad_bonus := 0           # D113: Extra Life coins in this run (no Lucky Coins on them)
var coins_total := 0
var air_learned := 0             # air holes passed ever; coach shows until 3
var last_pattern := ""
var wall_streak := 0             # wall-only patterns in a row (max 2)
var rest_short := true           # rest between patterns alternates short / long
var last_kinds: Array = []       # C7: last pieces placed (max 2 of the same in a row)

# feel (visual only, updated in _process)
var particles: Array = []        # {x, y, vx, vy, t, life, col} in world metres
var popups: Array = []           # {x, y, text, t, col}
var squash := 0.0                # > 0 squashed (landing), < 0 stretched (take-off)
var shake := 0.0
var leg_t := 0.0
var spring_air := false         # D68: launched by a spring pad: light gravity until the top
var belly_t := 0.0               # the belly galaxy flares when a hole is thrown
var shake_off := Vector2.ZERO
var kick := Vector2.ZERO         # step 2: a short camera punch in one direction (px)
var fx: Array = []               # step 2: rings, comets, wall flashes (world positions)
var last_haptic := 0
var close_chain := 0             # close calls in a row
var zoom_kick := 0.0
var near_miss_n := 0             # close calls this run
var tip_t := -1.0                # D136: the gold tip at the start of a run (seconds shown)
var tip_text := ""
var form_chip_t := -1.0          # D136: "GAPSTER BONUS" chip at the start of a run
var od_perfects := 0             # D132 badge: Perfects in a row while the combo is x5 (overdrive)
var bad_throws := 0              # D132 badge: early or late throws this run (Clean Hands)
var greed_total := {}            # D132 badge: greed arc id -> coins in it
var greed_got := {}              # D132 badge: greed arc id -> coins taken
var last_close_t := -99.0
var form_seen := -1              # D64: evolution banner once per new form
var items := 0                   # D67: crystal shards (D130: the crystals you can SPEND on skins)
var crystals_ever := 0           # D130: every crystal ever earned (evolution + gold Gappi; never goes down)
var view_form := -1
var crystal_tokens: Array = []   # D130: crystal-pack purchases already paid out              # D130: the Gappi screen shows this (locked) form's skins as a preview
var runs_done := 0               # finished runs (saved): Auto Hole shows from 1,000 m in the first, 500 m after
var item_streak := 0             # Perfect throws in a row toward the next shard
var items_run := 0               # shards won this run (death screen)
var sfx := {}
# D40 autopilot + batch test (skill tiers from tuning.gd SKILLS)
var bot_on := false
var bot_skill := 2
var bot_hold := false
var batch_on := false
var focus_poll_t := 0.0          # D153: Android focus check while playing
var focus_activity = null
var batch_runs := Tuning.BATCH_RUNS   # checking tool options (--batch --runs= --skill= --cap=)
var batch_only := -1
var batch_cap := Tuning.BATCH_CAP_M
var batch_results := {}          # skill name -> Array of metres
var batch_report: Array = []     # lines shown on the start screen after a batch
var batch_quit := false
var shot_dir := ""              # --shots=DIR: autoplay and save screenshots (a checking tool)
var shot_t := 0.0
var px_k := 1.0                  # D151: real screen pixels per canvas pixel (window stretch)
var shot_state := ""
var landscape_tried := false
var badgesim_n := 0
var holelog_n := 0               # --holelog=N: log every hole of N runs (when it closes, where Gappi is)
var hole_log: Array = []
var badgesim_games := 0
var shot_n := 0
var shot_dead := 0
var assist := 0.0                # step 1b: help for struggling players this run (0 = none)
var short_runs := 0              # short runs in a row (this session)          # --batch on the command line: quit when the batch test is done
# D41 fever + best flag
var perfect_streak := 0
var fever_t := 0.0
var best_m := 0.0
var passed_best := false
var last_fail := ""
# power-ups
var next_power_m := Tuning.POWER_FIRST_M
var power_t := {}                # kind -> seconds left (magnet / auto / double)
var shield_on := false
var invuln_t := 0.0
var revive_shield := false         # D148: the invuln time comes from an extra life (show its chip)
var rescue_t := 0.0              # D74: shield saved a fall: keep bouncing up until you land
var slow_t := 0.0                # D74: after the shield is used, speed eases back over this time
# hand-made sections (res://sections/*.tscn) and the section test bench
var sections: Array = []
var last_section := ""
var in_water := false            # D69: building the sea right now
var sec_spans: Array = []        # D75: [x0, x1, name] of placed sections (where did you die?)
var section_deaths := {}         # D75: deaths per section name (saved)
var intros_seen: Array = []      # D76: intro sections are played once ever (saved)
var diff_plan: Array = []        # D76: the current difficulty run
var intro_queue: Array = []      # D69: intro sections waiting to be placed (new stage reached)
var intro_stage := -1            # highest stage whose intros were queued
var test_tpl := {}                # set by play_section.gd: play only this section, on a loop
var test_speed := 0.0
var players: Array = []
var next_player := 0

# tutorial
var tut_finish_x := 0.0
var tut_done_t := -1.0
var rewind_t := -1.0
var rewind_from := 0.0
var rewind_to := 0.0

# edit mode (Mode B layout)
var edit_drag := {}              # index -> {which, mode, grab}

var font: Font
var spr := {}                    # D78: the character's pictures: name -> Texture2D
var spr_gold := {}               # D89: the gold skin's pictures (art/gappi/gold/)
var spr_skins := {}              # D94: skin -> {frame: texture} (art/gappi/<skin>/)
var skins_owned: Array = ["normal"]   # D94 (saved)
var sound_on := true             # D94 settings (saved)
var tough_talk := true           # owner: the hard game-over lines (On by default); Off = gentle lines
var music_vol := 0.7
var vib_on := true
var settings_back := "ready"     # D94: where the settings screen returns to
var skin_sel := "normal"         # D96: the skin shown big on the Gappi screen
var form_skins := {}             # D105: form -> its chosen own skin id (saved)
var club_gift := false          # D154: the 1,500 m surprise was given (+2 gold cells on timed power-ups)
var upgrades := {}               # D98: power-up -> store level (saved)
var form_sel := -1               # D98: the evolution form the player picked (-1 = highest)
var forms_bought: Array = []     # D98: forms bought with coins (the king)
const Progress = preload("res://scripts/progress.gd")
var prog = Progress.new()        # D99: stats, badges, daily challenges, rewards (saved)
var run_used_power := false      # D99: for "Free Paws"
var shield_held := false         # D103: the shield already held one extra hit
var ads: Node                    # D108: scripts/ads.gd
var lives_used := 0              # D110: extra lives taken this run (max Tuning.EXTRA_LIVES.size())
var life_ads_left := 0           # D110: ads still to watch for the extra life being earned
var coins_doubled := false       # D108: double coins once per run (D110: then no more offers)
var home_ad_day := ""            # D110: the day of the home "+50 coins" ads, and how many today
var home_ad_count := 0
var ad_games_saved := 0
var billing: Node                # D125: scripts/billing.gd (Google Play purchases)
var packs_owned: Array = []      # D125: packs already paid out (each only once)
var no_ads := false              # D125: bought No Ads: no between-games ads
var btn_tex := {}                # D128: the round control button pictures
var session_runs := 0            # D129: games finished since the app was opened          # D110: games since the last ad (kept in ads.gd while playing)
var coins_raw := 0               # coins picked up this run before Lucky Coins
var trophy_tab := "journey"      # D99: Trophies screen tab
var trophy_sel := ""             # D99: the badge opened on the Trophies screen
var reward_t := 0.0              # D99: seconds the current reward popup has been open
var reward_heard := false        # D132: the popup's sound was played
var unlock_pending := ""         # D96: a skin unlocked this run: shown as a popup at game over
var last_ui_pos := Vector2.ZERO
# D142 owner: "Star Rail" home: a rail on the right; its pages open as a glass list next to it, and a
# tapped card opens its detail to the left, joined to the list. PLAY + logo glide toward Gappi.
const RAIL_PAGES := ["shop", "packs", "skins", "trophies", "challenges", "settings"]
var rail_mode := false           # the page was opened from the home rail (settings from pause: old card)
var rail_sel := ""               # the card whose detail is open ("" = none)
var rail_tab := {"shop": 0, "settings": 0}
var rail_scroll := 0.0           # the list's scroll (when the cards do not fit)
var rail_content_h := 0.0
var rail_drag := 0.0
var rail_k := 0.0                # 0 = home, 1 = a page is open (PLAY + logo glide)
var rail_det_k := 0.0            # 1 = a detail is open (PLAY + logo hide under it)
var rail_open_t := 9.0           # seconds since the page opened (slide + cards in)
var rail_det_t := 9.0            # seconds since the detail opened
var daily_idx := 0               # D142 daily reward: the next calendar day to claim (0..6); a missed day is not lost
var daily_day := ""              # the date it was last claimed
var daily_show := false          # the calendar opened by hand (from Today)
var daily_claim_t := -1.0        # the claim moment (the calendar closes itself after it)
var news_seen := ""              # D142: the announcement text the player closed
var new_best_run := false        # D94: this run beat the best distance (game over panel)
var ui_t := 0.0                  # D94: seconds since the current screen opened
var ui_state_was := ""
var loading_t := 0.0
var menu_layer: Node2D           # D94: scripts/menu.gd draws the menus over the game
var blur_rect: ColorRect
var gold_unlocked := false       # D89: gold Gappi, unlocked at GOLD_SKIN_ITEMS crystals (saved)
var skin := "normal"             # D89: "normal" or "gold" (saved)
var spr_meta := {}               # sprites.json: art_ppm, belly_y_m, per sprite size + anchor
var form_spr := {}               # D135: Gapster's own run pictures: skin id ("gapster", "gapster_coral"..) -> {frame: tex}
var form_meta := {}              # D135: art/gappi/gapster/sprites.json
var lord_spr := {}               # D161: Gaplord's own pictures (one look, no skins yet)
var lord_meta := {}              # D161: art/gappi/gaplord/sprites.json
var wtex := {}                   # D80: wall and hole pictures (art/world/*.png)
var zoom_goal := Tuning.ZOOM_NEAR_H   # D163: where the zoom rests
var view_h := Tuning.ZOOM_NEAR_H  # D86: metres visible top to bottom (smart zoom)
var sky_fx: Array = []           # D87: shooting stars / comets / meteors / sparkles on screen
var sky_fx_t := 1.0
var victory_t := -1.0            # D78: the little celebration when you pass your best
var daze_pick := "dazed"         # D79: which dazed ending this death shows (random)
var death_wall := {}             # D82: the wall you got stuck in (drawn over your legs)
var last_wall_end := -INF        # D82: where the last wall placed ends (jumps start after it)


func _ready() -> void:
	font = ThemeDB.fallback_font
	var ff = load("res://fonts/fredoka-600.woff")      # D94: the game's rounded font (OFL, fonts/OFL.txt)
	if ff is Font:
		font = ff
	Input.use_accumulated_input = false
	load_save()
	build_sounds()
	load_sections()
	load_sprites()
	use_clean_shield()
	reset_world()
	setup_ads()
	setup_menu_layer()
	state = "loading"                  # D94: loading picture, then the home screen
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-state="):
			shot_state = a.substr(13)       # with --shots: picture one screen (edit, settings, ready, dead)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			# checking tool: godot -- --shots=/some/dir  (the bot plays; pictures are saved; quits)
			# extra: --set=best_m=300;crystals_ever=48  --power=double,magnet  --line-id=best  --start-m=980
			shot_dir = a.substr(8)
			for b2 in OS.get_cmdline_user_args():
				if b2.begins_with("--set="):
					for kv in b2.substr(6).split(";"):
						var p2: PackedStringArray = kv.split("=")
						if p2.size() == 2:
							set(p2[0], float(p2[1]))
			for b3 in OS.get_cmdline_user_args():
				if b3.begins_with("--section="):     # checking tool: picture one section on a loop
					var ps3 = load("res://sections/%s.tscn" % b3.substr(10))
					if ps3 is PackedScene:
						test_tpl = section_template(ps3)
						test_speed = maxf(test_speed, 9.0)   # D150: a real speed for the pictures
			tutorial_done = true
			bot_on = true
			bot_skill = 1
			for b4 in OS.get_cmdline_user_args():
				if b4.begins_with("--skill="):
					bot_skill = int(b4.substr(8))      # checking tool: a better autopilot for the pictures
			state = "ready"
			return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secsim="):
			# D150 measuring tool: godot --headless -- --secsim=all|s300_x,s301_y [--skill=2]: every section on a
			# loop at 8 / 10.5 / 13 m/s with the autopilot; prints passes and deaths per section, then quits
			var want := a.substr(9)
			for f in DirAccess.get_files_at("res://sections/"):
				var nm := f.trim_suffix(".remap").trim_suffix(".tscn")
				if f.contains(".tscn") and (want == "all" or want.split(",").has(nm) or (want.ends_with("*") and nm.begins_with(want.trim_suffix("*")))):
					secsim_list.append(nm)
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--skill="):
					bot_skill = int(b.substr(8))
			tutorial_done = true
			bot_on = true
			Engine.time_scale = 2.0          # faster makes the autopilot miss gaps (big steps)
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--ts="):
					Engine.time_scale = float(b.substr(5))
			secsim_next()
			return
		if a.begins_with("--holelog="):
			holelog_n = int(a.substr(10))
			badgesim_n = holelog_n
			tutorial_done = true
			bot_on = true
			bot_skill = 1
			Engine.time_scale = 4.0
			start_run()
			return
		if a.begins_with("--badgesim="):
			# measuring tool: godot --headless -- --badgesim=15 [--skill=1]  a new player's first N games:
			# which badges / challenges / coins come in which game (prints, then quits)
			badgesim_n = int(a.substr(11))
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--skill="):
					bot_skill = int(b.substr(8))
			tutorial_done = true
			bot_on = true
			Engine.time_scale = 4.0
			start_run()
			return
	if OS.get_cmdline_user_args().has("--musictest"):
		music_test.call_deferred()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--soundshow="):
			sound_show.call_deferred(a.substr(12))
			return
	if OS.get_cmdline_user_args().has("--uitest"):
		ui_test.call_deferred()
		return
	if OS.get_cmdline_user_args().has("--audiocheck"):
		# checking tool: which sounds are loaded and whether the sound is muted
		var files := 0
		for k in sfx:
			if sfx[k] is AudioStreamWAV and String(sfx[k].resource_path).begins_with("res://sound/"):
				files += 1
		print("AUDIO sound_on=%s  sounds=%d  from files=%d  master muted=%s  master dB=%.1f  players=%d" % [sound_on, sfx.size(), files, AudioServer.is_bus_mute(0), AudioServer.get_bus_volume_db(0), players.size()])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--batch"):
		# measuring tool: godot --headless -- --batch  (the bot plays every skill level, prints, quits)
		# options (checking tool only): --fixspeed=10 (lock the speed), --runs=20, --skill=3 (one level),
		# --ts=2 (time speed), --cap=5000 (stop a run at this many metres)
		tutorial_done = true
		batch_quit = true
		for b in OS.get_cmdline_user_args():
			if b.begins_with("--fixspeed="):
				test_speed = float(b.substr(11))
			elif b.begins_with("--runs="):
				batch_runs = int(b.substr(7))
			elif b.begins_with("--skill="):
				batch_only = int(b.substr(8))
			elif b.begins_with("--cap="):
				batch_cap = float(b.substr(6))
			elif b.begins_with("--wear="):          # D161 checking tool: play as this skin / form (gaplord, gapster_plum, pink...)
				var wid := b.substr(7)
				form_sel = skin_form(wid)
				crystals_ever = maxi(crystals_ever, 200)
				wear_skin(wid)
		start_batch()
		for b in OS.get_cmdline_user_args():
			if b.begins_with("--ts="):
				Engine.time_scale = float(b.substr(5))
		return
	if test_tpl.is_empty():
		prog.new_day_check(best_m)    # D99: a new day: streak, today's challenges (D142: the coins come from the daily calendar)
		write_save()


func sound_show(part: String) -> void:
	## D173 checking tool: godot --write-movie x.avi -- --soundshow=retry|land2|land3|madness[,old]  plays one song change
	## with the key 2 test on (or the old way with ,old); prints what happens when, then quits
	tutorial_done = true
	bot_skill = Tuning.SKILLS.size() - 1
	prog.queue.clear()
	daily_day = Time.get_date_string_from_system()
	best_m = 9000.0
	music_vol = 0.7
	set_sound_test(not part.contains(",old"))
	msg_t = 0.0
	state = "ready"
	var t0 := Engine.get_process_frames()
	var step := func(label: String, sec: float) -> void:
		print("SHOW %.2f %s" % [float(Engine.get_process_frames() - t0) * get_process_delta_time(), label])
		var t := 0.0
		while t < sec:
			await get_tree().process_frame
			t += get_process_delta_time()
			if int(t * 4.0) != int((t - get_process_delta_time()) * 4.0):
				var o := ""
				for i in 2:
					var p: AudioStreamPlayer = mus_players[i]
					o += "  %s%s %5.1fs x%.2f vol %.2f cut %5.0f" % ["*" if i == mus_front else " ", mus_ids[i] if p.playing else "-", p.get_playback_position(), p.pitch_scale, mus_k[i], (song_lp[i] as AudioEffectLowPassFilter).cutoff_hz]
				print("   %.2f %s %s %dm%s" % [float(Engine.get_process_frames() - t0) * get_process_delta_time(), state, dj_key, int(run_m()), o])
	bot_on = true
	if part.begins_with("retry"):
		await step.call("HOME", 3.0)
		bot_on = true
		start_run()
		await step.call("PLAY: song 1 goes on", 5.0)
		bot_on = false
		die("BONK", null)
		await step.call("CRASH: the song slows down and sinks", 1.5)
		await step.call("CARD: calm and slow", 4.0)
		start_run()
		bot_on = true
		await step.call("PLAY AGAIN: starts slow, speeds up, then the beat", 10.0)
	elif part.begins_with("land"):
		start_at_m(1680.0 if part.begins_with("land2") else 3470.0)
		next_gauntlet_m = 1.0e9
		await step.call("SONG %s" % ("1" if part.begins_with("land2") else "2"), 5.5)
		await step.call("NEW LAND: song %s slows and sinks, song %s rises, then its beat" % (["1", "2"] if part.begins_with("land2") else ["2", "3"]), 16.0)
	else:
		start_at_m(300.0)
		next_gauntlet_m = 1.0e9
		await step.call("SONG 1", 6.0)
		madness_t = 6.0
		await step.call("MADNESS", 6.0)
		await step.call("MADNESS OVER", 5.0)
	get_tree().quit()


func music_test() -> void:
	## D144 checking tool: godot -- --musictest  each place in the game, which music plays, how loud
	tutorial_done = true
	daily_day = Time.get_date_string_from_system()
	var show := func(label: String) -> void:
		for k in 150:
			await get_tree().process_frame
		var p: AudioStreamPlayer = mus_players[mus_front]
		print("%-22s want=%-10s playing=%-10s pos=%6.1f  vol=%5.1f dB  bus=%5.1f dB  lowpass=%5.0f Hz" % [label, music_want(), mus_ids[mus_front],
			p.get_playback_position(), p.volume_db, AudioServer.get_bus_volume_db(mus_bus), mus_lp.cutoff_hz])
		print("    playing=%s stream=%s len=%.1f state=%s" % [p.playing, p.stream.resource_path if p.stream else "none", p.stream.get_length() if p.stream else 0.0, state])
	state = "ready"
	await show.call("home")
	start_at_m(100.0)
	await show.call("run frost 100 m")
	start_at_m(2000.0)
	await show.call("run purple 2000 m")
	start_at_m(3800.0)
	await show.call("run tile 3800 m")
	start_at_m(5200.0)
	await show.call("run sea 5200 m")
	madness_t = 10.0
	await show.call("MADNESS x2")
	madness_t = 0.0
	await show.call("madness over")
	state = "pause"
	await show.call("pause")
	state = "dead"
	await show.call("crash")
	state = "ready"
	await show.call("home again")
	var p: AudioStreamPlayer = mus_players[mus_front]
	var ln: float = p.stream.get_length()
	p.seek(ln - 1.0)
	for k in 180:
		await get_tree().process_frame
	print("LOOP: length %.1f s, jumped near the end, now at %.1f s (loop start %.1f)" % [ln, p.get_playback_position(), float(Tuning.MUSIC["midnight"]["loop_start"])])
	music_vol = 0.0
	await show.call("music off")
	get_tree().quit()


func ui_test() -> void:
	## D142 checking tool: godot -- --uitest  presses every rail / page / detail button in order, one per
	## frame (so every screen is drawn too), and prints PASS / FAIL for what each must do
	var fails := 0
	var step := func(id: String) -> void:
		ui_press(id)
		await get_tree().process_frame
		await get_tree().process_frame
	var check := func(name: String, ok: bool) -> void:
		print(("PASS  " if ok else "FAIL  ") + name)
	tutorial_done = true
	state = "ready"
	daily_day = ""
	daily_idx = 0
	coins_total = 6000
	items = 20
	await get_tree().process_frame
	check.call("daily shows", daily_visible())
	var c0 := coins_total
	await step.call("daily_claim")
	check.call("daily paid 100", coins_total == c0 + 100 and not daily_pending())
	daily_claim_t = -1.0
	daily_show = false
	await step.call("rail_shop")
	check.call("store opens", state == "shop" and rail_mode)
	await step.call("rt_1")
	check.call("packs tab", rail_tab_i() == 1)
	await step.call("rt_2")
	await step.call("rt_0")
	await step.call("rc_magnet")
	check.call("magnet detail", rail_sel == "magnet")
	var lv := int(upgrades.get("magnet", 0))
	await step.call("rd_act")
	check.call("magnet upgraded", int(upgrades.get("magnet", 0)) == lv + 1)
	await step.call("rd_close")
	check.call("detail closes", rail_sel == "")
	await step.call("rail_skins")
	check.call("gappi opens", state == "skins")
	await step.call("rt_0")
	await step.call("rc_pink")
	var c1 := coins_total
	await step.call("rd_act")
	check.call("pink bought + worn", skins_owned.has("pink") and coins_total == c1 - 1000)
	await step.call("rt_1")
	await step.call("rc_gapster")
	await step.call("rt_2")
	await step.call("rc_gaplord")
	await step.call("rd_act")
	check.call("gaplord stays locked", not form_unlocked(2))
	await step.call("rail_trophies")
	for i in Progress.TABS.size():
		await step.call("rt_%d" % i)
		for b in trophy_cards():
			await step.call("rc_" + String(b["id"]))
	check.call("trophies all tabs + details", state == "trophies")
	await step.call("rail_settings")
	var snd := sound_on
	await step.call("set_sound")
	check.call("sound toggles", sound_on != snd)
	await step.call("set_sound")
	await step.call("rt_1")
	await step.call("rc_set_controls")
	await step.call("rd_buttons")
	check.call("two buttons", control_mode == "buttons")
	await step.call("rc_set_layout")
	await step.call("rd_act")
	check.call("edit buttons opens", state == "edit")
	await step.call("edit_done")
	check.call("back to settings", state == "settings" and rail_mode)
	await step.call("rc_set_controls")
	await step.call("rd_split")
	check.call("split screen", control_mode == "split")
	await step.call("rt_2")
	for r in settings_tab_rows(2):
		await step.call("rc_" + String(r[0]))
	await step.call("rt_0")
	await step.call("rc_set_lang")
	await step.call("rail_challenges")
	check.call("today opens", state == "challenges")
	await step.call("daily_open")
	check.call("calendar from today", daily_visible())
	await step.call("daily_close")
	check.call("calendar closes", not daily_visible())
	await step.call("chip_coins")
	check.call("coins + opens packs", state == "shop" and rail_tab_i() == 1)
	await step.call("chip_crystals")
	check.call("crystals + opens crystals", state == "shop" and rail_tab_i() == 2)
	await step.call("rail_shop")
	check.call("tap store again closes", state == "ready")
	await step.call("chip_badges")
	check.call("badges chip opens trophies", state == "trophies")
	await step.call("rail_close")
	check.call("close", state == "ready")
	for k in 40:
		await get_tree().process_frame
	await step.call("rail_skins")
	await step.call("play")
	check.call("play from a page starts a run", state == "play")
	state = "pause"
	await step.call("pause_settings")
	check.call("settings from pause = old card", state == "settings" and not rail_mode)
	await step.call("settings_close")
	check.call("back to pause", state == "pause")
	for line in ["", "x"]:
		fails += 0
	print("UITEST DONE")
	get_tree().quit()


func dev_ok() -> bool:
	## D117: test keys, F3 dev mode and "Dev numbers" work only when run from the Godot editor (your PC).
	## Exported builds (CrazyGames, Poki, Android) hide them. Nothing is removed: set
	## Tuning.DEV_TOOLS_IN_EXPORT = true to have them in an exported build again.
	return OS.has_feature("editor") or Tuning.DEV_TOOLS_IN_EXPORT


func setup_ads() -> void:
	ads = Node.new()
	ads.set_script(load("res://scripts/ads.gd"))
	add_child(ads)
	ads.games_since_ad = ad_games_saved
	ads.remove_ads = no_ads
	billing = Node.new()
	billing.set_script(load("res://scripts/billing.gd"))
	add_child(billing)
	billing.granted.connect(grant_pack)
	billing.message.connect(_billing_msg)


func setup_menu_layer() -> void:
	## D94: a blur of the game behind the pause / game-over panels, and the menu layer on top
	blur_rect = ColorRect.new()
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh = load("res://shaders/blur.gdshader")
	if sh is Shader:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		blur_rect.material = mat
	blur_rect.visible = false
	add_child(blur_rect)
	menu_layer = Node2D.new()
	menu_layer.set_script(load("res://scripts/menu.gd"))
	add_child(menu_layer)


func menu_covers() -> bool:
	## the home picture covers the whole screen: no need to draw the game under it
	return state in ["loading", "ready", "skins", "shop", "packs", "trophies", "challenges"] or (state == "settings" and settings_back == "ready")


func blur_on() -> bool:
	return state == "pause" or (state == "dead" and dead_t > 0.6 and not tutorial) or (state == "settings" and settings_back == "pause")


func use_clean_shield() -> void:
	## the shield picture with the grey cut-out halo removed (art/gappi/shield_clean.png; shield.png kept)
	var t = load("res://art/gappi/shield_clean.png")
	if t is Texture2D:
		spr["shield"] = smooth_tex(t)


func load_world_art() -> void:
	for n in ["wall_stone", "wall_wood", "wall_lava", "wall_glass", "wall_drop", "hole_ring", "hole_swirl", "hole_tunnel",
			"coin_0", "coin_1", "coin_2", "coin_3", "coin_4", "coin_5", "coin_6", "coin_7",
			"hurdle_thorn", "hurdle_egg", "hurdle_log", "hurdle_crystal", "hurdle_jelly", "hurdle_black", "hurdle_ice",
			"power_magnet", "power_double", "power_shield", "power_auto", "spring_up", "spring_down",
			"orb_mystery", "orb_goldrush", "orb_slowmo", "orb_swapped", "orb_blackout", "orb_upside", "orb_speed", "orb_mirror",
			"brick_float", "brick_stone", "brick_sea", "brick_bridge", "crumble_cracked", "crumble_breaking",
			"ground_mid_frost", "ground_end_right_frost", "ground_end_left_frost",
			"ground_mid_purple", "ground_end_right_purple", "ground_end_left_purple",
			"ground_mid_tile", "ground_end_right_tile", "ground_end_left_tile", "sea", "sea_clean",
			"ground_calm_frost", "ground_calm_purple", "ground_calm_tile",
			"bg_sky", "bg_hills", "bg_island_0", "bg_island_1", "bg_island_2", "bg_island_3",
			"fx_meteor", "fx_star", "fx_comet", "fx_sparkles", "fx_magic", "fx_celebrate",
			"pillar_vine", "pillar_lava_dark", "pillar_wood_gold", "pillar_brick_lava", "pillar_slime", "pillar_sand_blue", "pillar_fire_chain", "pillar_vine_bloom"]:
		var file: String = n
		if n == "orb_mystery" and ResourceLoader.exists("res://art/world/orb_mystery_red.png"):
			file = "orb_mystery_red"                        # D151 owner: the Mystery Orb is red (original kept)
		var tex = load("res://art/world/%s.png" % file)
		if art_hd() and ResourceLoader.exists("res://art/world/hd/%s.png" % file):
			tex = load("res://art/world/hd/%s.png" % file)    # D151 owner: top quality on every screen (art/world/hd/)
		if tex is Texture2D:
			wtex[n] = smooth_tex(tex)
	# D89: each land's own dark colour under it (tools/make_world.py)
	var lf := FileAccess.open("res://art/world/lands.json", FileAccess.READ)
	if lf != null:
		var lj = JSON.parse_string(lf.get_as_text())
		if typeof(lj) == TYPE_DICTIONARY and lj.has("sea_deep"):
			sea_deep = Color(lj["sea_deep"][0], lj["sea_deep"][1], lj["sea_deep"][2])
		if typeof(lj) == TYPE_DICTIONARY and lj.has("soil"):
			for k in lj["soil"]:
				var c: Array = lj["soil"][k]
				land_soil[k] = Color(c[0], c[1], c[2])
	# D88: pictures drawn smaller than they are use their smaller copies (clean, not grainy)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func art_hd() -> bool:
	## D151 owner: the big pictures (art/world/hd/, ~300 px per metre: sharp up to 4K) on every screen,
	## phones too. Smaller screens use their sharp smaller copies (mipmaps), so they stay clean.
	return not OS.get_cmdline_user_args().has("--sd")     # checking tool: --sd = the old smaller set


func smooth_tex(tex: Texture2D) -> Texture2D:
	## the same picture with mipmaps (smaller copies), so it stays sharp and clean at any zoom
	var img := tex.get_image()
	if img == null or img.is_compressed():
		return tex
	# D147 owner: "crystal clear" small pictures: each smaller copy is made from the full picture with
	# Lanczos (sharp) instead of the soft 2x2 average, so icons drawn small stay crisp, not grainy/blurry
	img = img.duplicate()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var data := PackedByteArray()
	data.append_array(img.get_data())
	var lw := w
	var lh := h
	var lv := img
	while lw > 1 or lh > 1:
		lw = maxi(lw >> 1, 1)
		lh = maxi(lh >> 1, 1)
		lv = lv.duplicate()
		lv.resize(lw, lh, Image.INTERPOLATE_LANCZOS)   # each from the one before: fast on phones
		data.append_array(lv.get_data())
	var full := Image.create_from_data(w, h, true, Image.FORMAT_RGBA8, data)
	if full == null or full.is_empty():
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	return ImageTexture.create_from_image(full)


func load_sprites() -> void:
	load_world_art()
	## D78: art/gappi/*.png + sprites.json (made by tools/make_sprites.py). Missing -> the drawn character.
	var f := FileAccess.open("res://art/gappi/sprites.json", FileAccess.READ)
	if f == null:
		return
	var j = JSON.parse_string(f.get_as_text())
	if typeof(j) != TYPE_DICTIONARY:
		return
	spr_meta = j
	for n in (spr_meta["sprites"] as Dictionary):
		var tex = load("res://art/gappi/%s.png" % n)
		if tex is Texture2D:
			spr[n] = smooth_tex(tex)
		for sk in ["gold", "pink", "lilac", "cream", "peach"]:
			if ResourceLoader.exists("res://art/gappi/%s/%s.png" % [sk, n]):
				var gt = load("res://art/gappi/%s/%s.png" % [sk, n])
				if gt is Texture2D:
					if not spr_skins.has(sk):
						spr_skins[sk] = {}
					spr_skins[sk][n] = smooth_tex(gt)
	spr_gold = spr_skins.get("gold", {})
	# D135: Gapster's own pictures in the run (one folder per skin, same frame names as Gappi)
	var gf := FileAccess.open("res://art/gappi/gapster/sprites.json", FileAccess.READ)
	if gf != null:
		var gj = JSON.parse_string(gf.get_as_text())
		if typeof(gj) == TYPE_DICTIONARY:
			form_meta = gj
			for sd in Tuning.FORM_SKINS[1]:
				var sid: String = sd["id"]
				for n in (form_meta["sprites"] as Dictionary):
					var path := "res://art/gappi/%s/%s.png" % [sid, n]
					if ResourceLoader.exists(path):
						var t = load(path)
						if t is Texture2D:
							if not form_spr.has(sid):
								form_spr[sid] = {}
							form_spr[sid][n] = smooth_tex(t)
	# D161: Gaplord's own pictures (tools/make_gaplord_frames.py)
	var lf := FileAccess.open("res://art/gappi/gaplord/sprites.json", FileAccess.READ)
	if lf != null:
		var lj = JSON.parse_string(lf.get_as_text())
		if typeof(lj) == TYPE_DICTIONARY:
			lord_meta = lj
			for n in (lord_meta["sprites"] as Dictionary):
				var lp := "res://art/gappi/gaplord/%s.png" % n
				if ResourceLoader.exists(lp):
					var lt = load(lp)
					if lt is Texture2D:
						lord_spr[n] = smooth_tex(lt)


func runner_art(fr: String) -> Dictionary:
	## D135: the picture + its size data for a frame: Gapster's own when playing Gapster, else Gappi's
	if gappi_form() == 2 and lord_spr.has(fr):
		return {"tex": lord_spr[fr], "m": lord_meta["sprites"][fr], "ppm": float(lord_meta["art_ppm"]), "belly": float(lord_meta["belly_y_m"])}
	if gappi_form() == 1 and not form_meta.is_empty():
		var sid := current_skin()
		var set: Dictionary = form_spr.get(sid, form_spr.get("gapster", {}))
		if set.has(fr) and (form_meta["sprites"] as Dictionary).has(fr):
			return {"tex": set[fr], "m": form_meta["sprites"][fr], "ppm": float(form_meta["art_ppm"]), "belly": float(form_meta["belly_y_m"])}
	var tex: Texture2D = spr.get(fr)
	if gappi_form() == 0 and spr_skins.has(skin) and spr_skins[skin].has(fr):
		tex = spr_skins[skin][fr]        # D105: skins are only for Gappi (not Gapster / Gaplord)
	return {"tex": tex, "m": spr_meta["sprites"][fr], "ppm": float(spr_meta["art_ppm"]), "belly": float(spr_meta["belly_y_m"])}


# ================= save =================
func load_save(text := "") -> void:
	## D114: text = a save from the CrazyGames account (Data Module); otherwise the file on this device
	var cf := ConfigFile.new()
	if text != "":
		if cf.parse(text) != OK:
			return
	elif cf.load(Tuning.SAVE_PATH) != OK:
		return
	best = cf.get_value("p", "best", 0)
	tutorial_done = cf.get_value("p", "tutorial_done", false)
	control_mode = cf.get_value("p", "control_mode", "split")
	dead_zone = cf.get_value("p", "dead_zone", 0.0)
	btn_jump = cf.get_value("p", "btn_jump", btn_jump)
	btn_throw = cf.get_value("p", "btn_throw", btn_throw)
	btn_alpha = cf.get_value("p", "btn_alpha", btn_alpha)
	if is_equal_approx(btn_alpha, 0.6):
		btn_alpha = 0.8                   # owner: the new default (a value the player set stays)
	if btn_jump.is_equal_approx(Rect2(0.03, 0.60, 0.17, 0.32)) or btn_jump.is_equal_approx(Rect2(0.015, 0.775, 0.20, 0.20)):
		btn_jump = BTN_JUMP_DEFAULT       # step 4: the old default sat on the land: move it below
	if btn_throw.is_equal_approx(Rect2(0.80, 0.60, 0.17, 0.32)) or btn_throw.is_equal_approx(Rect2(0.785, 0.775, 0.20, 0.20)):
		btn_throw = BTN_THROW_DEFAULT
	show_debug = cf.get_value("p", "show_debug", false) and dev_ok()
	coins_total = cf.get_value("p", "coins_total", 0)
	air_learned = cf.get_value("p", "air_learned", 0)
	best_m = cf.get_value("p", "best_m", 0.0)
	items = cf.get_value("p", "items", 0)
	crystals_ever = maxi(int(cf.get_value("p", "crystals_ever", items)), items)   # D130: old saves start from items
	gold_unlocked = cf.get_value("p", "gold_unlocked", false)
	club_gift = cf.get_value("p", "club_gift", false)
	skin = cf.get_value("p", "skin", "gold" if gold_unlocked else "normal")
	skins_owned = cf.get_value("p", "skins_owned", ["normal"])
	if gold_unlocked and not skins_owned.has("gold"):
		skins_owned.append("gold")
	sound_on = cf.get_value("p", "sound_on", true)
	tough_talk = cf.get_value("p", "tough_talk", true)
	music_vol = cf.get_value("p", "music_vol", 0.7)
	vib_on = cf.get_value("p", "vib_on", true)
	upgrades = cf.get_value("p", "upgrades", {})
	form_sel = cf.get_value("p", "form_sel", -1)
	forms_bought = cf.get_value("p", "forms_bought", [])
	form_skins = cf.get_value("p", "form_skins", {})
	prog.from_dict(cf.get_value("p", "progress", {}))
	runs_done = cf.get_value("p", "runs_done", 0)
	ad_games_saved = cf.get_value("p", "ad_games", 0)
	home_ad_day = cf.get_value("p", "home_ad_day", "")
	home_ad_count = cf.get_value("p", "home_ad_count", 0)
	packs_owned = cf.get_value("p", "packs_owned", [])
	daily_idx = int(cf.get_value("p", "daily_idx", 0))
	daily_day = String(cf.get_value("p", "daily_day", ""))
	news_seen = String(cf.get_value("p", "news_seen", ""))
	crystal_tokens = cf.get_value("p", "crystal_tokens", [])
	no_ads = cf.get_value("p", "no_ads", false)
	section_deaths = cf.get_value("p", "section_deaths", {})
	recent_runs = cf.get_value("p", "recent_runs", [])
	shown_lines = cf.get_value("p", "shown_lines", [])
	last_mock_run = cf.get_value("p", "last_mock_run", -9)
	death_marks = cf.get_value("p", "death_marks", [])
	last_death_sec = cf.get_value("p", "last_death_sec", "")
	death_sec_n = cf.get_value("p", "death_sec_n", 0)
	runs_since_best = cf.get_value("p", "runs_since_best", 0)
	intros_seen = cf.get_value("p", "intros_seen", [])


func write_save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("p", "best", best)
	cf.set_value("p", "tutorial_done", tutorial_done)
	cf.set_value("p", "control_mode", control_mode)
	cf.set_value("p", "dead_zone", dead_zone)
	cf.set_value("p", "btn_jump", btn_jump)
	cf.set_value("p", "btn_throw", btn_throw)
	cf.set_value("p", "btn_alpha", btn_alpha)
	cf.set_value("p", "show_debug", show_debug)
	cf.set_value("p", "coins_total", coins_total)
	cf.set_value("p", "air_learned", air_learned)
	cf.set_value("p", "best_m", best_m)
	cf.set_value("p", "items", items)
	cf.set_value("p", "crystals_ever", crystals_ever)
	cf.set_value("p", "gold_unlocked", gold_unlocked)
	cf.set_value("p", "club_gift", club_gift)
	cf.set_value("p", "skin", skin)
	cf.set_value("p", "skins_owned", skins_owned)
	cf.set_value("p", "sound_on", sound_on)
	cf.set_value("p", "tough_talk", tough_talk)
	cf.set_value("p", "music_vol", music_vol)
	cf.set_value("p", "vib_on", vib_on)
	cf.set_value("p", "upgrades", upgrades)
	cf.set_value("p", "form_sel", form_sel)
	cf.set_value("p", "forms_bought", forms_bought)
	cf.set_value("p", "form_skins", form_skins)
	cf.set_value("p", "progress", prog.to_dict())
	cf.set_value("p", "runs_done", runs_done)
	cf.set_value("p", "ad_games", ads.games_since_ad if ads != null else ad_games_saved)
	cf.set_value("p", "home_ad_day", home_ad_day)
	cf.set_value("p", "home_ad_count", home_ad_count)
	cf.set_value("p", "packs_owned", packs_owned)
	cf.set_value("p", "daily_idx", daily_idx)
	cf.set_value("p", "daily_day", daily_day)
	cf.set_value("p", "news_seen", news_seen)
	cf.set_value("p", "crystal_tokens", crystal_tokens)
	cf.set_value("p", "no_ads", no_ads)
	cf.set_value("p", "section_deaths", section_deaths)
	cf.set_value("p", "recent_runs", recent_runs)
	cf.set_value("p", "shown_lines", shown_lines)
	cf.set_value("p", "last_mock_run", last_mock_run)
	cf.set_value("p", "death_marks", death_marks)
	cf.set_value("p", "last_death_sec", last_death_sec)
	cf.set_value("p", "death_sec_n", death_sec_n)
	cf.set_value("p", "runs_since_best", runs_since_best)
	cf.set_value("p", "intros_seen", intros_seen)
	cf.save(Tuning.SAVE_PATH)
	if ads != null:
		ads.portal_save(cf.encode_to_text())   # D114: on CrazyGames also into the player's account


func portal_data(text: String) -> void:
	## D114: the CrazyGames account's save arrived (a moment after start). It wins over this device's
	## save; an empty account gets this device's save.
	if text != "":
		load_save(text)
		if ads != null:
			ads.games_since_ad = ad_games_saved
	write_save()


# ================= run setup =================
func nemesis_on_death() -> void:
	## D137: died inside a hand-made section -> it comes back next run at the same distance
	if tutorial or not test_tpl.is_empty() or batch_on:
		return
	if not nem_live.is_empty() and not nem_live.get("done", false) and px >= float(nem_live["x0"]) - 3.0 \
			and (float(nem_live["x1"]) < 0.0 or px <= float(nem_live["x1"]) + 2.0):
		nemesis["tries"] = int(nemesis.get("tries", 1)) + 1        # the same one got you again
		if badgesim_n > 0:
			print("NEMESIS got you again: %s (try %d)" % [nemesis.get("name", ""), int(nemesis["tries"])])
		if int(nemesis["tries"]) > NEMESIS_TRIES:
			nemesis = {}
		return
	for sp in nem_spans:
		if px >= float(sp["x0"]) - 3.0 and px <= float(sp["x1"]) + 2.0:
			var m0: float = float(sp["x0"]) - origin
			if m0 >= Tuning.WATER_FROM_M and m0 < Tuning.WATER_TO_M:
				return
			nemesis = {"name": sp["name"], "m": m0, "tries": 1}
			if badgesim_n > 0:
				print("NEMESIS set: %s at %d m" % [sp["name"], int(m0)])
			return


func update_nemesis() -> void:
	## D137: a warning just before the section that beat you, a cheer when you get through it
	if nem_live.is_empty() or nem_live.get("done", false) or state != "play":
		return
	if not nem_live["warned"] and float(nem_live["x0"]) - px < 4.0 * maxf(speed, 1.0):
		nem_live["warned"] = true
		if badgesim_n > 0:
			print("NEMESIS coming back at %d m" % int(nem_live["x0"] - origin))
		show_banner("THIS ONE GOT YOU LAST TIME")
		play("hole_warn" if sfx.has("hole_warn") else "whoosh", 0.8)
	if float(nem_live["x1"]) > 0.0 and px > float(nem_live["x1"]) + 0.5:
		nem_live["done"] = true
		if badgesim_n > 0:
			print("NEMESIS beaten: %s" % nemesis.get("name", ""))
		nemesis = {}
		points += 50
		popup(px + Tuning.HITBOX_W * 0.5 + 0.3, ry + 2.3, "BEATEN!  +50", Color(0.55, 1.0, 0.6), 44, true)
		play("streak_bonus" if sfx.has("streak_bonus") else "bullseye", 1.1)
		haptic(Tuning.HAPTIC_BEST)


func reset_world() -> void:
	nem_spans.clear()
	nem_live = {}
	px = 0.0
	ry = 0.0
	vy = 0.0
	on_ground = true
	coyote = 0.0
	jbuffer = 0.0
	rise_t = 0.0
	pending.clear()
	recharge = 0.0
	throw_waiting = false
	objs.clear()
	points = 0
	combo = 1
	freeze = 0.0
	slowmo_t = 0.0
	msg_t = 0.0
	banner_t = 0.0
	last_stage = -1
	flash_t = 0.0
	last_grade = ""
	next_breather_m = Tuning.BREATHER_FIRST_M
	breather_t = -1.0
	dip_mul = 1.0
	run_time = 0.0
	tut_done_t = -1.0
	rewind_t = -1.0
	next_spawn_x = Tuning.FIRST_PIECE_M
	in_water = false
	last_wall_end = -INF
	sec_spans.clear()
	diff_plan.clear()
	intro_queue.clear()
	intro_stage = -1
	speed = 0.0                    # D26: every run starts from standing and speeds up smoothly
	origin = 0.0
	tscale = 1.0
	coins_run = 0
	run_ad_bonus = 0
	last_pattern = ""
	wall_streak = 0
	rest_short = true
	last_kinds.clear()
	particles.clear()
	popups.clear()
	squash = 0.0
	shake = 0.0
	perfect_streak = 0
	run_best_chain = 0
	go_line = {}
	death_info = ""
	combo_shatter_t = -1.0
	close_chain = 0
	near_miss_n = 0
	od_perfects = 0
	bad_throws = 0
	greed_total.clear()
	greed_got.clear()
	last_close_t = -99.0
	fx.clear()
	kick = Vector2.ZERO
	item_streak = 0
	items_run = 0
	fever_t = 0.0
	passed_best = false
	last_fail = ""
	bot_hold = false
	next_power_m = Tuning.POWER_FIRST_M
	next_orb_m = Tuning.ORB_INTRO_M
	last_orb_m = -1000.0
	last_power_m = -1000.0
	calm_add_m = 0.0
	orb_calm_end_m = 0.0
	orb_clear()
	replay_buf.clear()
	replay_snd = []
	replay_auto = false
	power_t = {}
	perk_orbs = 0
	perk_combo_saves = 0
	perk_powers = 0
	perk_coin_n = 0
	perk_coin_frac = 0.0
	shield_held = false
	shield_on = false
	invuln_t = 0.0
	rescue_t = 0.0
	slow_t = 0.0


func run_m() -> float:
	## metres run in THIS run (stages, speed curve and score use this)
	return px - origin


func start_run() -> void:
	reset_world()
	tutorial = false
	rng.seed = randi()             # D13: every normal run starts on a random seed
	state = "play"
	music_new_run()                    # D146
	later.clear()                      # D163: a new run: no late sound from the last one
	run_used_power = false
	speed = Tuning.RUN_START_SPEED     # step 1: already moving (the curve takes over within a second)
	zoom_goal = Tuning.ZOOM_NEAR_H
	view_h = Tuning.ZOOM_NEAR_H        # owner: the view starts where it belongs (no slow slide of the background)
	revenge = revenge_next
	revenge_next = false
	var moods: Array = Tuning.MOODS.keys()
	run_mood = moods[randi() % moods.size()]
	gauntlet_t = 0.0
	next_gauntlet_m = Tuning.GAUNTLET_EVERY_M + randf_range(-Tuning.GAUNTLET_JITTER_M, Tuning.GAUNTLET_JITTER_M)
	if revenge:
		show_banner("REVENGE RUN  -  x2 POINTS FOR %d m" % int(REVENGE_M))
	# D136 owner: a short gold tip in the middle; the evolution bonus chip at the top
	tip_t = 0.0 if test_tpl.is_empty() and not batch_on else -1.0
	tip_text = String(Tuning.TIPS[randi() % Tuning.TIPS.size()])
	form_chip_t = 0.0 if form_bonus_cells() > 0 else -1.0
	perk_run_start()                   # D161: skin perks that start a run with a power-up on
	assist = assist_level()
	lives_used = 0
	life_ads_left = 0
	coins_doubled = false
	prog.queue.clear()                 # rewards not looked at were already paid
	if test_tpl.is_empty():
		check_unlocks()                # D89: players who already have 5+ crystals get gold Gappi now
	if counting():
		prog.new_day_check(best_m)
		write_save()


func assist_level() -> float:
	## step 1b: invisible help (0..1+) for players who struggle; 0 for anyone whose best is 600 m or more
	if not test_tpl.is_empty() or batch_on or best_m >= Tuning.ASSIST_BEST_M:
		return 0.0
	var a := clampf((Tuning.ASSIST_BEST_M - best_m) / (Tuning.ASSIST_BEST_M - Tuning.ASSIST_FULL_M), 0.0, 1.0)
	if short_runs >= Tuning.ASSIST_SHORT_RUNS:
		a *= 1.0 + Tuning.ASSIST_STREAK_BONUS
	return a


func continue_into_run() -> void:
	## After the tutorial: no reset, no jump in position or speed. The run just carries on.
	tutorial = false
	rng.seed = randi()
	objs.clear()
	origin = px
	points = 0
	combo = 1
	last_stage = -1
	last_pattern = ""
	wall_streak = 0
	coins_run = 0
	run_ad_bonus = 0
	next_breather_m = Tuning.BREATHER_FIRST_M
	next_power_m = Tuning.POWER_FIRST_M
	next_orb_m = Tuning.ORB_INTRO_M
	last_orb_m = -1000.0
	last_power_m = -1000.0
	calm_add_m = 0.0
	orb_calm_end_m = 0.0
	orb_clear()
	replay_buf.clear()
	replay_snd = []
	replay_auto = false
	next_spawn_x = px + 20.0
	tut_done_t = -1.0


func start_tutorial() -> void:
	## D25: every piece gets its own segment: [seg start] -- 3 s run-up -- [piece] -- landing room --
	## A fail rewinds to the start of THAT piece's segment, so you never go back past a piece you cleared.
	reset_world()
	tutorial = true
	state = "play"
	var v := Tuning.speed_at(0.0) * Tuning.TUTORIAL_SPEED
	var runup := Tuning.TUT_RUNUP_S * v
	var seg := 0.0
	var x := runup + 9.0           # + ~9 m while speeding up from standing
	for i in 3:
		var w := Placement.make_wall(x, "brick", Tuning.TUT_WALL_OPEN_M, true)
		w["seg"] = seg
		objs.append(w)
		seg = x + w["w"] + Tuning.RECHARGE_M
		x = seg + runup
	for i in 3:
		objs.append({"t": "hurdle", "x": x, "w": Tuning.HURDLE_W, "tut": true, "passed": false, "seg": seg})
		seg = x + Tuning.HURDLE_W + Tuning.LAND_FRAC * Tuning.jump_len(v)
		x = seg + runup
	tut_finish_x = seg + 2.0
	tut_jump_told = false
	show_banner("TAP RIGHT SIDE TO SNAP A HOLE" if control_mode == "split" else "TAP THE HOLE BUTTON TO SNAP A HOLE")


# ================= world generation =================
func pick(weights: Dictionary) -> String:
	var total := 0.0
	for k in weights:
		total += weights[k]
	var r := rng.randf() * total
	for k in weights:
		r -= weights[k]
		if r <= 0.0:
			return k
	return weights.keys()[0]


func spawn_ahead() -> void:
	## D32: the track is built from authored patterns, not single random pieces.
	var first_new := objs.size()
	spawn_loop()
	roll_risk(first_new)


func roll_risk(from_i: int) -> void:
	## A9: random risk / reward on what was just placed: gold walls and greed coins
	if tutorial or not test_tpl.is_empty():
		return
	var arc_x := -INF
	var arc_gold := false
	var arc_id := greed_total.size() * 1000 + from_i         # D132: a new id per arc (for the badge)
	for i in range(from_i, objs.size()):
		var o: Dictionary = objs[i]
		var om := float(o["x"]) - origin
		if o["t"] == "wall" and o["mat"] == "brick" and float(o.get("drop_y", 0.0)) <= 0.0 and float(o["open_m"]) > 0.0:
			if om >= Tuning.GOLD_WALL_FROM_M and rng.randf() < Tuning.GOLD_WALL_P:
				o["gold"] = true
				o["open_m"] = float(o["open_m"]) * Tuning.GOLD_WALL_OPEN
		elif o["t"] == "coin" and om >= Tuning.GOLD_WALL_FROM_M:
			var risky: bool = float(o["y"]) >= 1.0 or not pit_at(float(o["x"])).is_empty()
			if not risky:
				continue
			if float(o["x"]) - arc_x > 2.0:
				arc_gold = rng.randf() < Tuning.GREED_COIN_P    # one roll per arc: the whole arc turns gold
				arc_id += 1
			arc_x = float(o["x"])
			if arc_gold:
				o["big"] = true
				o["arc"] = arc_id
				greed_total[arc_id] = int(greed_total.get(arc_id, 0)) + 1


func spawn_loop() -> void:
	while next_spawn_x < px + Tuning.SPAWN_AHEAD_M:
		# D150: breathing room after the orb's piece, and a short calm where its effect ends
		if calm_add_m > 0.0:
			next_spawn_x += calm_add_m
			calm_add_m = 0.0
		if orb_calm_end_m > 0.0 and next_spawn_x - origin >= orb_calm_end_m:
			next_spawn_x += maxf(Tuning.speed_at(next_spawn_x - origin), 1.0) * Tuning.ORB_CALM_AFTER_S
			orb_calm_end_m = 0.0
		var m := next_spawn_x - origin
		var st: Dictionary = Tuning.stage_at(m)
		var v := maxf(Tuning.speed_at(m), 1.0)
		if not test_tpl.is_empty():
			v = maxf(test_speed, 1.0)
		# D69: the sea (water sections end to end), and the way back onto land
		var si := Tuning.stage_index(m)
		var sea := m >= Tuning.WATER_FROM_M and m < Tuning.WATER_TO_M and test_tpl.is_empty()
		if sea or (not test_tpl.is_empty() and test_tpl["zone"] != "land") or (in_water and test_tpl.is_empty()):
			var wt: Dictionary = test_tpl
			if wt.is_empty():
				wt = pick_section(si, "water" if sea else "water_exit")
			if wt.is_empty():
				in_water = false
			else:
				in_water = sea or not test_tpl.is_empty()
				var wend := place_section(wt, next_spawn_x, st, v)
				last_section = wt["name"]
				next_spawn_x = wend
				if not in_water:              # just climbed back onto land
					next_spawn_x = wend + (Tuning.LAND_FRAC * Tuning.jump_len(v) + Tuning.REACTION_S * v)
				continue
		# a hand-made section, or a generated pattern
		var tpl: Dictionary = test_tpl
		if tpl.is_empty() and not nemesis.is_empty() and nem_live.is_empty() and test_tpl.is_empty() and not tutorial \
				and m >= float(nemesis["m"]) - 2.0 and m < float(nemesis["m"]) + 60.0:
			for t in sections:
				if t["name"] == nemesis["name"] and t["zone"] == "land":
					tpl = t
					nem_live = {"x0": next_spawn_x, "x1": -1.0, "warned": false, "done": false}
					break
		if tpl.is_empty():
			queue_intros(si)
			if not intro_queue.is_empty():
				tpl = intro_queue.pop_front()
				intros_seen.append(tpl["name"])
			elif rng.randf() < float(st.get("sections", Tuning.SECTION_SHARE)):
				tpl = pick_section(si)
		if not tpl.is_empty():
			var start_s := next_spawn_x
			var end_s := place_section(tpl, next_spawn_x, st, v)
			last_section = tpl["name"]
			nem_spans.append({"name": tpl["name"], "x0": start_s, "x1": end_s})
			if not nem_live.is_empty() and float(nem_live["x1"]) < 0.0 and is_equal_approx(float(nem_live["x0"]), start_s):
				nem_live["x1"] = end_s
			last_kinds.clear()
			wall_streak = 0
			last_pattern = ""
			var need := Tuning.LAND_FRAC * Tuning.jump_len(v) + Tuning.REACTION_S * v
			next_spawn_x = end_s + need * (1.0 + rng.randf_range(0.0, Tuning.GAP_RANDOM))
			continue
		var pname := pick_pattern(st, v)
		var pat: Dictionary = Tuning.PATTERNS[pname]
		var pieces: Array = pat["pieces"]
		var x := next_spawn_x
		var pat_first := objs.size()
		var last_need := 0.0
		for piece in pieces:
			var kind: String = piece[0]
			var extra: float = piece[1]
			# D82: a jump never starts inside / right after a wall: its take-off is at least 0.6 m after it
			var lead := Placement.jump_lead(kind, v)
			if lead >= 0.0 and x - lead < last_wall_end + Tuning.JUMP_AFTER_WALL_M:
				x = last_wall_end + Tuning.JUMP_AFTER_WALL_M + lead
			var res: Dictionary = Placement.place(objs, kind, x, st, v, rng)
			if kind in Placement.WALL_PIECES:
				last_wall_end = res["end"]
			var end_x: float = res["end"]
			last_need = Placement.need_after(kind, v)
			x = end_x + last_need + extra * v
			last_kinds.append(kind)
			if last_kinds.size() > 2:
				last_kinds.pop_front()
		maybe_power(pat_first, next_spawn_x - origin, "")
		maybe_orb(pat_first, next_spawn_x - origin)
		mark_lucky(pat_first)
		# never less than physics needs, plus up to 50% random extra
		x += last_need * rng.randf_range(0.0, Tuning.GAP_RANDOM)
		# rest between patterns alternates short / long: tension, release, tension...
		var r0: float = st["rest_s"][0]
		var r1: float = st["rest_s"][1]
		var mid := (r0 + r1) * 0.5
		var rest := rng.randf_range(r0, mid) if rest_short else rng.randf_range(mid, r1)
		rest_short = not rest_short
		next_spawn_x = x + rest * v
		last_pattern = pname
		if pat["wall_only"]:
			wall_streak += 1
		else:
			wall_streak = 0


# ================= hand-made sections =================
func load_sections() -> void:
	## every scene in res://sections/ becomes a section template
	sections.clear()
	var dir := DirAccess.open("res://sections")
	if dir == null:
		return
	for f in dir.get_files():
		var fname := f.trim_suffix(".remap")
		if not fname.ends_with(".tscn"):
			continue
		var ps := load("res://sections/" + fname) as PackedScene
		if ps != null:
			var t := section_template(ps)
			if not (t["items"] as Array).is_empty():
				sections.append(t)


func section_template(ps: PackedScene) -> Dictionary:
	## read a section scene into plain data, in metres (x from the section start, y up)
	var root := ps.instantiate()
	var items: Array = []
	var k_px: float = Tuning.SECTION_PX_PER_M
	for c in root.get_children():
		if not ("kind" in c):
			continue
		var pos: Vector2 = c.position
		items.append({"kind": c.kind, "x": pos.x / k_px, "y": -pos.y / k_px, "w": c.width_m,
			"h": c.height_m, "air": c.air, "tap": c.tap})
	items.sort_custom(func(a, b): return a["x"] < b["x"])
	var t := {"name": ps.resource_path.get_file().get_basename(), "items": items,
		"stage_from": root.get("stage_from") if "stage_from" in root else 0,
		"weight": root.get("weight") if "weight" in root else 1.0,
		"design_speed": root.get("design_speed") if "design_speed" in root else Tuning.SPEED_START,
		"difficulty": root.get("difficulty") if "difficulty" in root else "medium",
		"intro": root.get("intro") if "intro" in root else false,
		"stage_to": root.get("stage_to") if "stage_to" in root else 10,
		"zone": root.get("zone") if "zone" in root else "land",
		"length": root.call("length_m") if root.has_method("length_m") else 20.0}
	root.free()
	return t


func pick_section(stage_i: int, zone := "land") -> Dictionary:
	## D69: sections of this zone unlocked by this stage, weighted by weight x the stage's
	## easy / medium / hard mix. Never the same section twice in a row.
	var mix: Dictionary = Tuning.STAGES[stage_i].get("mix", {})
	# D76: the next difficulty comes from a run (easy-easy-medium, hard-hard-easy, ...)
	var want := ""
	if zone == "land":
		if diff_plan.is_empty():
			var rr: Array = Tuning.DIFF_RHYTHMS[rng.randi() % Tuning.DIFF_RHYTHMS.size()]
			for d in rr:
				diff_plan.append(allowed_diff(d, mix))
		want = diff_plan.pop_front()
		if gauntlet_t > 0.0:
			want = allowed_diff("hard", mix)            # step 6: the gauntlet is hard pieces only
	var pool: Array = []
	var ws: Array = []
	var total := 0.0
	for pass_i in 2:
		for t in sections:
			if t["zone"] != zone or t["stage_from"] > stage_i or int(t.get("stage_to", 10)) < stage_i or t["name"] == last_section:
				continue
			if String(t["name"]).begins_with("s147") and speed > 15.6:
				continue                 # step 1: this one cannot be passed at 16 m/s (tools/human_test.py)
			if pass_i == 0 and want != "" and t["difficulty"] != want:
				continue
			var w: float = float(t["weight"])
			if pass_i == 1 and zone == "land":
				w *= float(mix.get(t["difficulty"], 1.0))
			if w <= 0.0:
				continue
			pool.append(t)
			ws.append(w)
			total += w
		if not pool.is_empty():
			break
	if pool.is_empty():
		return {}
	var r := rng.randf() * total
	for i in pool.size():
		r -= ws[i]
		if r <= 0.0:
			return pool[i]
	return pool[-1]


func allowed_diff(d: String, mix: Dictionary) -> String:
	## the nearest difficulty this stage uses
	var order := ["easy", "medium", "hard"]
	if float(mix.get(d, 1.0)) > 0.0:
		return d
	var i := order.find(d)
	for step in [1, -1, 2, -2]:
		var j: int = i + step
		if j >= 0 and j < 3 and float(mix.get(order[j], 1.0)) > 0.0:
			return order[j]
	return d


func queue_intros(stage_i: int) -> void:
	## D69: when the track reaches a new stage, its intro sections come first (introduce -> hold -> tighten)
	while intro_stage < stage_i:
		intro_stage += 1
		for t in sections:
			if t["intro"] and t["zone"] == "land" and int(t["stage_from"]) == intro_stage and not intros_seen.has(t["name"]):
				intro_queue.append(t)


func add_water(x: float, w: float) -> void:
	## the sea under water sections: one pit, grown end to end
	for o in objs:
		if o["t"] == "pit" and o.get("water", false) and absf(o["x"] + o["w"] - x) < 0.05:
			o["w"] = x + w - o["x"]
			return
	objs.append({"t": "pit", "x": x, "w": w, "water": true, "drop": true})


func place_section(t: Dictionary, x0: float, st: Dictionary, v: float) -> float:
	## Builds a section at x0. Positions stretch with speed (v / design speed), so every jump,
	## coin and gap keeps its timing at any speed. Heights never change.
	var sc: float = v / float(t["design_speed"])
	var sec_first := objs.size()
	var last_take := -1.0
	var last_tap := false
	var bstyle := "sea" if t.get("zone", "land") != "land" else ("bridge" if absi(str(t["name"]).hash()) % 2 == 0 else "float")
	var brick_t: float = Tuning.BRICK_LOW[1] - Tuning.BRICK_LOW[0]
	# D65: flat ground before every section (it may start with a gap or a take-off before x = 0)
	var first := INF
	for it in t["items"]:
		first = minf(first, float(it["x"]))
	var wet: bool = t.get("zone", "land") != "land"
	if not wet:
		x0 += maxf(0.0, Tuning.SECTION_LEAD_S * v - first * sc)
	# walls keep their real width at any speed, so coins inside a wall stay inside it
	var wall_spans: Array = []
	for it in t["items"]:
		if it["kind"] in Tuning.WALL_KINDS:
			wall_spans.append(Vector2(float(it["x"]), float(it["x"]) + maxf(float(it["w"]), 0.3)))
	for it in t["items"]:
		var x: float = x0 + float(it["x"]) * sc
		if it["kind"] in ["coin", "power"]:
			for span: Vector2 in wall_spans:
				if float(it["x"]) >= span.x and float(it["x"]) <= span.y:
					x = x0 + span.x * sc + (float(it["x"]) - span.x)
		var y: float = it["y"]
		match it["kind"]:
			"takeoff":
				last_take = x
				last_tap = it["tap"]
				objs.append({"t": "mark", "x": x, "y": y, "w": 0.0, "take": x, "tap": it["tap"]})
			"wall":
				var w := Placement.make_wall(x, "brick", st["brick_open_m"], false, float(it["w"]))
				w["base"] = y
				last_wall_end = maxf(last_wall_end, x + float(w["w"]))
				if it["air"]:
					w["air"] = true
					if last_take >= 0.0:
						w["take"] = last_take
				objs.append(w)
			"wood", "red", "dropwall":
				var mat2 := "brick" if it["kind"] == "dropwall" else String(it["kind"])
				var om2: float = st["brick_open_m"] if mat2 == "brick" else Tuning.WALLS[mat2]["open_m"] * float(st.get("tight", 1.0))
				var w3 := Placement.make_wall(x, mat2, om2, false, float(it["w"]) if mat2 == "brick" else -1.0)
				w3["base"] = y
				if it["kind"] == "dropwall":
					w3["drop_y"] = Tuning.DROP_FROM_Y
				if it["air"]:
					w3["air"] = true
				objs.append(w3)
			"spring":
				objs.append(Placement.make_spring(x, y))
			"crumble":
				var cb2 := Placement.make_block(x, float(it["w"]) * sc, y - brick_t, y, false)
				cb2["crumble"] = true
				objs.append(cb2)
			"glass" when not wet and absf(y) < 0.01 and Tuning.stage_index(x - origin) >= 2 and absi(int(x * 3.0)) % 2 == 0 and not test_tpl.has("keep_glass"):
				# D151 owner: fewer glass walls on land: about half become a normal wall (same place, same width)
				var gb := Placement.make_wall(x, "brick", st["brick_open_m"], false, float(it["w"]))
				gb["base"] = y
				last_wall_end = maxf(last_wall_end, x + float(gb["w"]))
				objs.append(gb)
			"glass":
				var gl := Placement.make_wall(x, "glass", -1.0, false, float(it["w"]))
				gl["base"] = y
				objs.append(gl)
			"hurdle":
				var hd := Placement.make_hurdle(x)
				hd["base"] = y
				hd["tap"] = last_take >= 0.0 and last_tap and x - last_take < 4.0 * sc
				objs.append(hd)
			"gap" when wet:
				add_water(x, float(it["w"]) * sc)
			"gap":
				# a gap with bricks under the ground inside it is meant to be dropped into
				var drop := false
				for it2 in t["items"]:
					if it2["kind"] == "brick" and float(it2["y"]) < 0.0 and float(it2["x"]) >= float(it["x"]) and float(it2["x"]) < float(it["x"]) + float(it["w"]):
						drop = true
				objs.append({"t": "pit", "x": x, "w": float(it["w"]) * sc, "drop": drop})
			"brick":
				var bk := Placement.make_block(x, float(it["w"]) * sc, y - brick_t, y, false)
				bk["style"] = bstyle               # D81: one bridge style per section
				objs.append(bk)
			"step":
				objs.append(Placement.make_block(x, float(it["w"]) * sc, 0.0, it["h"], true))
			"coin":
				Placement.coin(objs, x, y)
			"power":
				Placement.coin(objs, x, y)
				objs[-1]["pspot"] = true          # a designer's power-up spot: preferred
	var x_end: float = x0 + float(t["length"]) * sc
	sec_spans.append([x0, x_end, t["name"]])
	maybe_power(sec_first, x0 - origin, t["name"])
	maybe_orb(sec_first, x0 - origin)
	mark_lucky(sec_first)
	return x_end


func pick_pattern(st: Dictionary, v: float) -> String:
	## Variety rules: never the same pattern twice in a row, never 3 wall-only patterns in a row,
	## groups only from their speed (C8), never 3 of the same piece in a row across patterns (C7).
	var w: Dictionary = (st["p"] as Dictionary).duplicate()
	if w.size() > 1:
		w.erase(last_pattern)
	for k in w.keys():
		var pat: Dictionary = Tuning.PATTERNS[k]
		if pat.get("min_speed", 0.0) > v:
			w.erase(k)
			continue
		var first: String = pat["pieces"][0][0]
		if last_kinds.size() >= Tuning.MAX_SAME_IN_ROW and last_kinds.all(func(q): return q == first):
			w.erase(k)
	if wall_streak >= 2:
		for k in w.keys():
			if Tuning.PATTERNS[k]["wall_only"]:
				w.erase(k)
	if w.is_empty():
		return "hop"
	var mood_w: Dictionary = Tuning.MOODS.get(run_mood, {})
	for k in w.keys():
		w[k] = float(w[k]) * float(mood_w.get(k, 1.0))   # step 6: this run's mood
	return pick(w)


# ================= input =================
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			touch_down(st.index, st.position)
		else:
			touch_up(st.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and state == "play":
			pending.append(swap_act("throw"))
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and rail_mode and state in RAIL_PAGES:
			rail_step(-1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if state == "edit":
			edit_move(sd.index, sd.position)
		elif rail_mode and state in RAIL_PAGES and rail_list_rect().has_point(sd.position):
			rail_drag -= sd.relative.y                    # D142: drag the list (a row at a time)
			if absf(rail_drag) > 46.0:
				rail_step(1 if rail_drag > 0.0 else -1)
				rail_drag = 0.0
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.echo:
			return
		var code := k.physical_keycode
		if code in [KEY_SPACE, KEY_W, KEY_UP] and state == "play" and orb_on("swapped"):
			if k.pressed:
				pending.append("throw")        # D149: SWAPPED: the jump key snaps
		elif code in [KEY_D, KEY_RIGHT, KEY_ENTER] and state == "play" and orb_on("swapped"):
			key_jump_held = k.pressed          # D149: SWAPPED: the snap key jumps (hold = higher)
			if k.pressed:
				pending.append("jump")
		elif code in [KEY_SPACE, KEY_W, KEY_UP]:
			if k.pressed:
				key_jump_held = true
				press_jump_or_ui()
			else:
				key_jump_held = false
		elif code in [KEY_D, KEY_RIGHT, KEY_ENTER] and k.pressed:
			if state == "play":
				pending.append("throw")
			else:
				press_jump_or_ui()
		elif code == KEY_ESCAPE and k.pressed:
			if rail_mode and state in RAIL_PAGES:
				if rail_sel != "":
					rail_sel = ""
				else:
					close_rail()
			else:
				toggle_pause()
		elif code == KEY_R and k.pressed and state in ["dead", "play", "pause"]:
			if state == "dead":
				if can_retry():
					retry()
			else:
				begin()
		elif code == KEY_2 and k.pressed and not k.shift_pressed and dev_ok():
			set_sound_test(not snd_test)        # D173 dev: the new sound set + the new song change, off / on (Shift+2 = stage 2)
		elif not dev_ok() and code in [KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_Z, KEY_B, KEY_N, KEY_M, KEY_F3, KEY_H, KEY_J, KEY_K, KEY_L, KEY_G, KEY_T, KEY_I, KEY_O, KEY_U, KEY_P, KEY_V, KEY_X, KEY_F10, KEY_F9]:
			pass                            # D117: test keys are off in exported builds (players)
		elif k.pressed and code >= KEY_0 and code <= KEY_9 and state in ["ready", "dead"]:
			# test shortcut: start the run at stage 1..9 (0 = the sea)
			var i := mini(int(code - KEY_1), Tuning.STAGES.size() - 1) if code != KEY_0 else Tuning.stage_index(Tuning.WATER_FROM_M)
			start_at_m(float(Tuning.STAGES[i]["from"]))
		elif k.pressed and code == KEY_Z and state in ["ready", "dead"]:
			# D89 test: Z = start at the next land (frost 0, purple 1800, tile 3600, sea 5000, loop 7000)
			zone_pick = (zone_pick + 1) % TEST_ZONES.size()
			start_at_m(TEST_ZONES[zone_pick])
			say("TEST ZONE: %d m  (%s)" % [int(TEST_ZONES[zone_pick]), Tuning.land_at(TEST_ZONES[zone_pick]).to_upper()], Color(0.6, 1.0, 0.8))
		elif code == KEY_O and k.pressed and state in ["play", "ready", "dead"]:
			# D150 dev: O = the next Mystery Orb effect right now (all of them in turn, spare ones too)
			var all: Array = Tuning.ORB_POOL + Tuning.ORB_SPARE
			orb_test_i = (orb_test_i + 1) % all.size()
			if state != "play":
				begin()
			orb_clear()
			take_orb(all[orb_test_i])
		elif code == KEY_P and k.pressed:
			new_walls = not new_walls           # D150 dev: compare the new pillar walls with the old ones
			say("WALLS: " + ("NEW PILLARS" if new_walls else "OLD"), Color(0.6, 1.0, 0.8))
		elif code == KEY_U and k.pressed and state in ["ready", "dead"]:
			# D150 dev: U = start at 560 m: the first orb (600 m) comes in a few seconds
			start_at_m(Tuning.ORB_INTRO_M - 40.0)
			say("ORB TEST: first orb at %d m" % int(Tuning.ORB_INTRO_M), Color(0.75, 0.6, 1.0))
		elif code == KEY_X and k.pressed:
			calm_on = not calm_on               # D163 dev: the calm ground + steady zoom, off / on
			say("CALM GROUND: " + ("ON" if calm_on else "OFF"), Color(0.6, 1.0, 0.8))
		elif code == KEY_V and k.pressed:
			voice_on = not voice_on             # D163 dev: try the new short sounds + Gappi's voice in a real run
			say("NEW SOUNDS: " + ("ON" if voice_on else "OFF"), Color(0.6, 1.0, 0.8))
		elif code == KEY_I and k.pressed:
			music_fresh = not music_fresh    # D146 dev: compare music modes
			say("MUSIC: " + ("FRESH EACH RUN" if music_fresh else "GOES ON"), Color(0.6, 1.0, 0.8))
		elif code == KEY_B and k.pressed:
			bot_on = not bot_on
			bot_hold = false
			say("AUTOPILOT " + (Tuning.SKILLS[bot_skill]["name"] if bot_on else "OFF"), Color(0.6, 1.0, 0.8))
		elif code == KEY_N and k.pressed:
			bot_skill = (bot_skill + 1) % Tuning.SKILLS.size()
			say("AUTOPILOT SKILL: " + Tuning.SKILLS[bot_skill]["name"], Color(0.6, 1.0, 0.8))
		elif code == KEY_M and k.pressed and state in ["ready", "dead"]:
			start_batch()
		elif k.pressed and not test_tpl.is_empty() and code in [KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
			test_speed = clampf(test_speed + (0.5 if code in [KEY_EQUAL, KEY_KP_ADD] else -0.5), 4.0, 16.0)
			say("SPEED %.1f m/s" % test_speed, Color(0.6, 1.0, 0.8))
		elif k.pressed and show_debug and code in [KEY_H, KEY_J, KEY_K, KEY_L] and state == "play":
			# D79 dev mode test keys: H shield, J auto hole, K magnet, L double score
			activate_power({KEY_H: "shield", KEY_J: "auto", KEY_K: "magnet", KEY_L: "double"}[code])
		elif k.pressed and show_debug and code in [KEY_G, KEY_T]:
			# D79 dev mode: G = +10 crystals (30 = Gapster, 70 = Gaplord), T = back to 0
			items = 0 if code == KEY_T else items + 10
			crystals_ever = 0 if code == KEY_T else crystals_ever + 10
			if code == KEY_T:
				gold_unlocked = false
				skin = "normal"
				skins_owned = ["normal"]
			check_unlocks()
			write_save()
			say("CRYSTALS %d  (%s)" % [crystals_ever, Tuning.FORMS[gappi_form()]["name"]], Color(0.75, 0.65, 1.0))
		elif k.pressed and code == KEY_Y and skins_owned.size() > 1:
			# D89 / D94: switch to the next skin you own (the Skins screen does the same)
			skin = skins_owned[(skins_owned.find(skin) + 1) % skins_owned.size()]
			write_save()
			say("SKIN: " + skin.to_upper(), Color(1.0, 0.82, 0.4))
		elif code == KEY_F11 and k.pressed:
			# D165: real full screen (on Windows the picture timing is often more even than in a window)
			var fs := DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		elif code == KEY_F9 and k.pressed:
			cam_mode = (cam_mode + 1) % 3       # D166 dev: compare the 3 camera ways
			say("CAMERA: " + ["WHOLE PIXELS (now)", "SMOOTH", "EVEN STEPS"][cam_mode], Color(0.6, 1.0, 0.8))
		elif code == KEY_F10 and k.pressed:
			# D165 dev: try each vsync way on this device (watch the late frames in the F3 graph)
			var nv := (DisplayServer.window_get_vsync_mode() + 1) % 4
			DisplayServer.window_set_vsync_mode(nv)
			say("VSYNC: " + ["OFF", "ON", "ADAPTIVE", "MAILBOX"][nv], Color(0.6, 1.0, 0.8))
		elif code == KEY_F3 and k.pressed:
			show_debug = not show_debug
			write_save()


var orb_test_i := -1

const TEST_ZONES := [0.0, 1800.0, 3600.0, 5000.0, 7000.0]   # D153: the lands as they are now (frost, purple, tile, sea, loop)
var zone_pick := -1


func start_at_m(m: float) -> void:
	## test: start a run as if you had already run m metres (stage, speed, land, sea all as there)
	start_run()
	intro_stage = Tuning.stage_index(m) - 1
	origin = -m
	speed = Tuning.speed_at(run_m())
	next_spawn_x = px + 25.0
	next_breather_m = maxf(Tuning.BREATHER_FIRST_M, run_m() + 200.0)


func press_jump_or_ui() -> void:
	if state == "replay":
		end_replay()
	elif state == "play":
		pending.append("jump")
	elif state == "ready":
		if daily_visible():
			if daily_pending():
				daily_claim()
			elif daily_claim_t < 0.0:
				daily_show = false
			return
		begin()
	elif state == "dead" and can_retry():
		retry()


func can_retry() -> bool:
	## step 1: instant retry. Not during the tutorial or while a new skin surprise is showing.
	return state == "dead" and dead_t > Tuning.RETRY_TAP_S and not tutorial and unlock_pending == "" and not (ads != null and ads.showing)


func retry() -> void:
	## every "again" goes through here (tap, Space, R, Play Again): the between-games ad keeps its rule,
	## but never right after a new best (that moment belongs to the player)
	revenge_next = false                                 # D137 owner: the nemesis section replaces the revenge run
	if ads != null and not new_best_run and ads.interstitial_due(runs_done):
		ads.show_interstitial(_after_break_ad)
	else:
		begin()


func begin() -> void:
	if zone_pick > 0 and dev_ok():
		start_at_m(TEST_ZONES[zone_pick])     # D156 dev: Z land stays for every new run until Z again (back to 0 m = normal)
	elif tutorial_done or not test_tpl.is_empty():
		start_run()
	else:
		start_tutorial()


func jump_held() -> bool:
	return key_jump_held or bot_hold or not jump_fingers.is_empty()


func try_landscape() -> void:
	## mobile web (not on a portal): ask the browser for fullscreen + landscape on the first tap.
	## Android Chrome allows it; iPhone Safari does not (it keeps the "turn your phone" screen).
	if landscape_tried or not OS.has_feature("web") or (ads != null and ads.portal() != ""):
		return
	landscape_tried = true
	JavaScriptBridge.eval("try{var d=document.documentElement;(d.requestFullscreen?d.requestFullscreen():Promise.reject()).then(function(){return screen.orientation.lock('landscape');}).catch(function(){});}catch(e){}")


func touch_down(index: int, pos: Vector2) -> void:
	var size := get_viewport_rect().size
	try_landscape()
	if is_portrait():
		return
	if ads != null and ads.showing:
		ads.close_dev_ad()               # D108: the fake ad's close button (after its countdown)
		return
	# UI buttons first
	last_ui_pos = pos
	for b in ui_buttons():
		if b["rect"].has_point(pos):
			ui_press(b["id"])
			return
	match state:
		"loading":
			after_loading()              # tap skips the loading picture
		"edit":
			edit_start(index, pos)
		"replay":
			if not replay_card_rect(get_viewport_rect().size).has_point(pos):
				end_replay()                 # D150: tap outside the card = back to the game over card
		"dead":
			# step 1: tap anywhere (not on a button, not on the card) = run again
			if can_retry() and (dead_t < 0.6 or not dead_panel().grow(-10).has_point(pos)):
				retry()
		"play":
			var action := ""
			if control_mode == "split":
				var fx := pos.x / size.x
				if fx < 0.5 - dead_zone * 0.5:
					action = "jump"
				elif fx > 0.5 + dead_zone * 0.5:
					action = "throw"
			else:
				if touch_rect(btn_jump).has_point(pos):
					action = "jump"
				elif touch_rect(btn_throw).has_point(pos):
					action = "throw"
			if action == "":
				return
			action = swap_act(action)          # D149: SWAPPED: the two buttons trade jobs
			finger_action[index] = action
			if action == "jump":
				jump_fingers[index] = true   # D07: each finger tracked on its own
			pending.append(action)


func touch_up(index: int) -> void:
	jump_fingers.erase(index)
	finger_action.erase(index)
	edit_drag.erase(index)


func toggle_pause() -> void:
	if state == "play":
		state = "pause"
	elif state == "pause":
		state = "play"


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:     # D151: notification bar, home, recent apps
		focus_lost_pause()
		if ads != null and OS.has_feature("web"):
			ads.set_focus_mute(true)              # web portals: silent while the tab is in the background
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if ads != null:
			ads.set_focus_mute(false)             # (always un-mute when the window comes back)


func focus_lost_pause() -> void:
	if state == "play":
		state = "pause"
	jump_fingers.clear()
	key_jump_held = false


func android_focus_check(delta: float) -> void:
	## D153 owner: pause AT ONCE when the notification bar comes down or the recent-apps list opens.
	## Android tells the game nothing for the bar and tells it late for recent apps, so while you play
	## the game asks Android itself 10 times a second: "does my window still have the focus?"
	if state != "play" or OS.get_name() != "Android":
		return
	focus_poll_t -= delta
	if focus_poll_t > 0.0:
		return
	focus_poll_t = 0.1
	if focus_activity == null:
		if not Engine.has_singleton("AndroidRuntime"):
			return
		focus_activity = Engine.get_singleton("AndroidRuntime").getActivity()
		if focus_activity == null:
			return
	if not bool(focus_activity.hasWindowFocus()):
		focus_lost_pause()


# ---------- on-screen UI buttons (pause, menus) ----------
func ui_buttons() -> Array:
	## D94: every button on screen: {id, rect, label}. scripts/menu.gd draws them from this list,
	## so what you see and what you tap are always the same.
	var size := get_viewport_rect().size
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	var out := []
	match state:
		"replay":
			# D150: the Instant Replay card: its buttons are part of the owner's frame picture
			out.append({"id": "replay_back", "rect": replay_fr(size, Rect2(75, 1134, 182, 64)), "label": ""})
			out.append({"id": "play_again", "rect": replay_fr(size, Rect2(278, 1134, 200, 64)), "label": ""})
			out.append({"id": "share", "rect": replay_fr(size, Rect2(500, 1134, 184, 64)), "label": ""})
			out.append({"id": "replay_again", "rect": replay_fr(size, Rect2(78, 297, 600, 611)), "label": ""})
		"play":
			out.append({"id": "pause", "rect": Rect2(size.x - 78, 18, 58, 58), "label": ""})
		"ready", "shop", "packs", "skins", "trophies", "challenges", "settings":
			if state == "settings" and not rail_mode:
				_settings_buttons(out)                 # opened from pause: the old card
				return out
			if state == "ready" and daily_visible():
				_daily_buttons(out)
				return out
			if state == "ready" and unlock_pending != "":
				# D129 owner: a new skin unlocked outside a game over: the surprise shows on home
				out.append({"id": "unlock_use", "rect": Rect2(cx - 200, cy + 150, 190, 64), "label": "Use"})
				out.append({"id": "unlock_ok", "rect": Rect2(cx + 10, cy + 150, 190, 64), "label": "Continue"})
				return out
			if state != "ready":
				_rail_page_buttons(out)            # detail + list first (they sit over the home)
			_rail_home_buttons(out)
		"pause":
			var pr := pause_panel()
			var labels := [["resume", "Resume"], ["restart", "Restart"], ["home", "Home"]]
			for k in labels.size():
				out.append({"id": labels[k][0], "rect": Rect2(cx - 130, pr.position.y + 130 + k * 92 - 33, 260, 66), "label": labels[k][1]})
			out.append({"id": "pause_settings", "rect": Rect2(pr.end.x - 70, pr.position.y + 20, 50, 50), "label": ""})
		"dead":
			if dead_t > 0.6 and not tutorial and unlock_pending == "" and not prog.queue.is_empty():
				out.append({"id": "reward_ok", "rect": Rect2(cx - 140, cy + 222, 280, 70), "label": "Next" if prog.queue.size() > 1 else "Continue"})
			elif dead_t > 0.6 and not tutorial and unlock_pending != "":
				out.append({"id": "unlock_use", "rect": Rect2(cx - 200, cy + 150, 190, 64), "label": "Use"})
				out.append({"id": "unlock_play", "rect": Rect2(cx + 10, cy + 150, 190, 64), "label": "Play Again"})
			elif dead_t > 0.6 and not tutorial:
				var dp := dead_panel()
				var gy: float = go_layout()["play_y"]
				out.append({"id": "play_again", "rect": Rect2(cx - 260, gy, 520, 80), "label": "Play Again"})
				# D110: 1st crash: Extra Life + x2 Coins side by side; 2nd / 3rd: Extra Life (+coins) alone
				var two := lives_used == 0 and coins_run > 0
				if life_offer():
					var lr := Rect2(cx - 260, gy + 94, 254, 60) if two else Rect2(cx - 260, gy + 94, 520, 60)
					out.append({"id": "second_life", "rect": lr, "label": "Extra Life"})
				if two and not coins_doubled and ads_ok():
					out.append({"id": "double_coins", "rect": Rect2(cx + 6, gy + 94, 254, 60), "label": "Coins x2"})
				out.append({"id": "dead_home", "rect": Rect2(dp.end.x - 124, dp.position.y + 30, 64, 64), "label": ""})   # inside the frame
				out.append({"id": "share", "rect": Rect2(dp.end.x - 200, dp.position.y + 30, 64, 64), "label": ""})   # D131
				if replay_buf.size() >= 20:
					# D149: top left, opposite the home button (after the NEW BEST tag when it shows)
					var rpx := dp.position.x + (190.0 if new_best_run else 60.0)
					out.append({"id": "replay_run", "rect": Rect2(rpx, dp.position.y + 30, 64, 64), "label": ""})
		"settings_old_unused":
			var sp := settings_panel()
			out.append({"id": "settings_close", "rect": Rect2(sp.end.x - 72, sp.position.y + 20, 50, 50), "label": ""})
			var rows := settings_rows()
			for k in rows.size():
				var rh := settings_row_h()
				out.append({"id": rows[k][0], "rect": Rect2(sp.position.x + 30, sp.position.y + 92 + k * rh, sp.size.x - 60, rh), "label": rows[k][1]})
		"skins_old_unused":
			# D96: one page: Gappi big on the left (action button under it), evolution path and the
			# skin tiles on the right
			out.append({"id": "back", "rect": Rect2(24, 22, 56, 56), "label": ""})
			var gp := gappi_panel()
			out.append({"id": "skin_action", "rect": Rect2(gp.position.x * 0.5 - 150, gp.end.y - 70, 300, 64), "label": ""})
			for k in Tuning.FORMS.size():
				var fx := lerpf(gp.position.x + 120, gp.end.x - 120, float(k) / float(Tuning.FORMS.size() - 1))
				out.append({"id": "form_%d" % k, "rect": Rect2(fx - 42, gp.position.y + 78, 84, 84), "label": ""})
			var sl := skin_list()
			var rh2 := 142.0 if sl.size() <= 6 else 106.0     # D135: 7+ skins -> 3 shorter rows, all inside the frame
			for k in sl.size():
				var col := k % 3
				var row := k / 3
				out.append({"id": "skin_" + sl[k]["id"], "rect": Rect2(gp.position.x + 40 + col * 214.0, gp.position.y + 254 + row * rh2, 200, rh2 - 12.0), "label": sl[k]["name"]})   # D112: inside the frame
		"shop_old_unused":
			out.append({"id": "back", "rect": Rect2(24, 22, 56, 56), "label": ""})
			out.append({"id": "packs", "rect": Rect2(cx - 140, 26, 280, 52), "label": "Special Packs"})   # D125
			var sp := shop_panel()
			for k in Tuning.UPGRADABLE.size():
				out.append({"id": "up_" + Tuning.UPGRADABLE[k], "rect": Rect2(sp.end.x - 250, sp.position.y + 70 + k * 104.0 + 20, 200, 56), "label": ""})
		"trophies_old_unused":
			out.append({"id": "back", "rect": Rect2(24, 22, 56, 56), "label": ""})
			if trophy_sel != "":
				var dp := trophy_detail_panel()
				out.append({"id": "trophy_close", "rect": Rect2(dp.end.x - 86, dp.position.y + 30, 56, 56), "label": ""})
			else:
				for k in Progress.TABS.size():
					out.append({"id": "tab_" + Progress.TABS[k][0], "rect": Rect2(cx - 400 + k * 162.0, 96, 152, 50), "label": Progress.TABS[k][1]})
				var cards := trophy_cards()
				for k in cards.size():
					out.append({"id": "badge_" + cards[k]["id"], "rect": Rect2(cx - 600 + (k % 4) * 302.0, 166 + (k / 4) * 182.0, 290, 170), "label": ""})
		"packs_old_unused":
			# D125: 4 pack cards (Buy) and Restore Purchases
			out.append({"id": "packs_back", "rect": Rect2(24, 22, 56, 56), "label": ""})
			for k in Tuning.PACKS.size():
				var pr := pack_card(k)
				out.append({"id": "pack_" + String(Tuning.PACKS[k]["id"]), "rect": Rect2(pr.position.x + 24, pr.end.y - 74, pr.size.x - 48, 56), "label": ""})
			for k in Tuning.CRYSTAL_PACKS.size():                # D130: crystal packs (buy again and again)
				out.append({"id": "pack_" + String(Tuning.CRYSTAL_PACKS[k]["id"]), "rect": Rect2(cx - 330 + k * 340.0, 532, 320, 62), "label": ""})
			out.append({"id": "restore", "rect": Rect2(cx - 130, size.y - 74, 260, 50), "label": "Restore Purchases"})
		"edit":
			out.append({"id": "edit_done", "rect": Rect2(cx - 110, 20, 220, 56), "label": "DONE"})
			out.append({"id": "edit_reset", "rect": Rect2(cx - 110, 86, 220, 46), "label": "RESET"})
	return out


# ================= D142: Star Rail (home rail + glass pages) =================
func _settings_buttons(out: Array) -> void:
	var sp := settings_panel()
	out.append({"id": "settings_close", "rect": Rect2(sp.end.x - 72, sp.position.y + 20, 50, 50), "label": ""})
	var rows := settings_rows()
	for k in rows.size():
		var rh := settings_row_h()
		out.append({"id": rows[k][0], "rect": Rect2(sp.position.x + 30, sp.position.y + 92 + k * rh, sp.size.x - 60, rh), "label": rows[k][1]})


func home_foot() -> Vector3:
	## Gappi's feet on the home picture (x, y) and the picture's scale (z): the owner's exact place
	var s := get_viewport_rect().size
	var ts := Vector2(1376, 768)
	var k := maxf(s.x / ts.x, s.y / ts.y)
	var off := (s - ts * k) * 0.5
	return Vector3(off.x + 235.0 * k, off.y + 493.0 * k, k)


func rail_ease() -> float:
	return ease(rail_k, -2.2)


func play_center() -> Vector2:
	## PLAY glides toward Gappi (a little smaller) while a rail page is open
	var s := get_viewport_rect().size
	var f := home_foot()
	var tx := (f.x + 94.0 * f.z + rail_list_rect().position.x) * 0.5
	return Vector2(home_x(), s.y * 0.548).lerp(Vector2(tx, s.y * 0.6), rail_ease())


func play_scale() -> float:
	return lerpf(1.0, 0.78, rail_ease())


func rail_rect() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x - 112, 116, 94, s.y - 134)


func rail_list_rect() -> Rect2:
	var rr := rail_rect()
	var w := clampf(get_viewport_rect().size.x * 0.40, 440.0, 560.0)
	return Rect2(rr.position.x - 14 - w, rr.position.y, w, rr.size.y)


func rail_detail_rect() -> Rect2:
	var lr := rail_list_rect()
	var w := clampf(lr.position.x - 40.0, 300.0, 430.0)
	return Rect2(lr.position.x - w, lr.position.y, w, lr.size.y)


func rail_content_rect() -> Rect2:
	var lr := rail_list_rect()
	var top := 80.0 if rail_tabs().is_empty() else 124.0
	if rail_page() == "skins":
		top += 82.0                                  # D146: the EVOLUTION bar (names + counts under it)
	return Rect2(lr.position.x + 18, lr.position.y + top, lr.size.x - 36, lr.size.y - top - 14)


func rail_item_rect(k: int) -> Rect2:
	var rr := rail_rect()
	var h := rr.size.y / rail_items().size()
	return Rect2(rr.position.x + 4, rr.position.y + k * h + (h - 88.0) * 0.5, rr.size.x - 8, 88)


func rail_items() -> Array:
	return [["shop", "Store", "shop"], ["skins", "Gappi", "skins"], ["trophies", "Trophies", "trophy"], ["challenges", "Today", "challenges"], ["settings", "Settings", "gear"]]


func rail_page() -> String:
	return "shop" if state == "packs" else state


func top_chip_rects() -> Dictionary:
	## D143 owner: chips as wide as what they hold, close together (8 px)
	var s := get_viewport_rect().size
	var tw := func(t: String, sz: int) -> float:
		return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var tl: Vector2i = prog.total_levels()
	var bw: float = 56.0 + tw.call("BEST", 15) + tw.call("%d m" % int(best_m) + "  ", 22)
	var gw: float = 66.0 + tw.call("Badges", 15) + tw.call("%d / %d" % [tl.x, tl.y], 20)
	var d := {"best": Rect2(24, 20, bw, 44)}
	d["badges"] = Rect2(32 + bw, 20, gw, 44)
	if prog.stat("streak") >= 2.0:
		d["streak"] = Rect2(40 + bw + gw, 20, 52.0 + tw.call("%d-day streak" % int(prog.stat("streak")), 17), 44)
	var kw: float = 86.0 + tw.call(str(coins_total) + "00", 22)
	var cw: float = 80.0 + tw.call(str(items) + "0", 22)
	d["coins"] = Rect2(s.x - 24 - kw, 20, kw, 44)
	d["crystals"] = Rect2(s.x - 32 - kw - cw, 20, cw, 44)
	var aw: float = 70.0 + tw.call("+%d coins" % Tuning.HOME_AD_COINS, 16) + tw.call("Watch ad", 16)
	d["ad"] = Rect2(s.x - 24 - aw, 70, aw, 32)
	return d


func news_rect() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(24, s.y - 74, minf(560.0, s.x * 0.42), 50)


func news_on() -> bool:
	return Tuning.NEWS != "" and news_seen != Tuning.NEWS and state == "ready" and rail_k < 0.5


func rail_tabs() -> Array:
	match rail_page():
		"shop":
			return ["Power-ups", "Special Packs", "Crystals"]
		"skins":
			var t := []
			for f in Tuning.FORMS:
				t.append(String(f["name"]).capitalize())
			return t
		"trophies":
			var t2 := []
			for tb in Progress.TABS:
				t2.append(tb[1])
			return t2
		"settings":
			return ["Game", "Controls", "About", "Guide"]
	return []


func rail_tab_i() -> int:
	match rail_page():
		"skins":
			return view_form if view_form >= 0 else gappi_form()
		"trophies":
			for i in Progress.TABS.size():
				if Progress.TABS[i][0] == trophy_tab:
					return i
			return 0
	return int(rail_tab.get(rail_page(), 0))


func rail_tab_rects() -> Array:
	var lr := rail_list_rect()
	var out := []
	var x := lr.position.x + 18
	for t in rail_tabs():
		var w := font.get_string_size(String(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 30.0
		if rail_page() == "skins" and not form_unlocked(out.size()):
			w += 18.0                                # room for the lock
		out.append(Rect2(x, lr.position.y + 72, w, 38))
		x += w + 6
	return out


func settings_tab_rows(tab: int) -> Array:
	## D142: the same rows as before, in three groups (D151: + the Guide)
	match tab:
		3:
			var g := []
			for it in GUIDE:
				g.append([it[0], it[1]])
			return g
		0:
			var r := [["set_sound", "Sound"], ["set_music", "Music"], ["set_vib", "Vibration"], ["set_tough", "Tough talk"], ["set_lang", "Language"]]
			if dev_ok():
				r.append(["set_debug", "Dev numbers"])
			return r
		1:
			var r2 := [["set_controls", "Controls"]]
			if control_mode == "split":
				r2.append(["set_zone", "Middle gap"])
			else:
				r2.append(["set_layout", "Buttons"])   # D153: only with buttons (screen control shows none)
			r2.append(["set_tutorial", "Tutorial"])
			return r2
	var r3 := []
	if ads != null and ads.privacy_options_needed():
		r3.append(["set_privacy", "Privacy options"])
	r3.append(["set_policy", "Privacy policy"])
	r3.append(["set_terms", "Terms of use"])
	return r3


# D151 owner: the Guide (Settings): every wall, obstacle and power-up: its picture, how it works, a small story
const GUIDE := [
	["guide_wall_stone", "Stone Wall", "pillar_sand_blue", "Walls stand on your path. Tap HOLE to open a galaxy hole in the wall, then run through before it closes. Throw it just in time for a PERFECT.",
		"The old towers of the Gap were built to keep runners out. Gappi's belly holds a tiny galaxy, and it opens any stone."],
	["guide_wall_glass", "Glass Wall", "wall_glass", "A thin wall of frozen light. Its hole never closes, so open it early and run through calm. A good place to catch your breath.",
		"Starlight that fell and froze. It still shines for every runner who passes."],
	["guide_wall_vine", "Vine Wall", "pillar_vine_bloom", "A thick wall wrapped in old vines. Its hole closes sooner, so open it early and keep running. Stop inside and you get stuck.",
		"The vines grew for a hundred years. Their flowers glow brighter when Gappi runs by."],
	["guide_wall_lava", "Lava Wall", "pillar_lava_dark", "Thin, but its hole snaps shut fast. Throw your hole late, close to the wall. A late throw is often a PERFECT.",
		"Lava from the deep Gap. It does not like to stay open."],
	["guide_wall_falling", "Falling Wall", "pillar_fire_chain", "It falls from the sky before you reach it. Its shadow on the ground shows where. You can open it only after it lands.",
		"A fire tower that sleeps in the clouds. It wakes up when it hears small feet."],
	["guide_wall_wide", "Wide Wall", "pillar_brick_lava", "One wide tower. Its hole is a tunnel and stays open longer. Run through without stopping: be out before it closes.",
		"The builders of the Gap made their walls wider every year. Gappi only ran faster."],
	["guide_obstacle_hurdle", "Hurdles", "hurdle_ice", "Ice rocks, crystals and jelly on the ground. Jump over them. Touching one ends the run.",
		"The ice rocks grow in the cold nights of the frost land, one crystal at a time."],
	["guide_obstacle_log", "Log", "hurdle_log", "Hurdles side by side become one long log. Hold JUMP for a long jump over all of it.",
		"A fallen star-tree. It is still warm inside."],
	["guide_obstacle_egg", "Lava Egg", "hurdle_egg", "A lava egg with a wall right after it. Jump the egg, then open the wall while you are still in the air.",
		"Nobody knows what hatches from it. Nobody waits to find out."],
	["guide_obstacle_crumble", "Crumbling Bricks", "crumble_cracked", "They fall soon after you land on them. Keep moving and jump on.",
		"Old bridge stones, tired from carrying runners for too long."],
	["guide_obstacle_spring", "Mushroom Spring", "spring_up", "Run onto it and it throws you high, always the same arc. Use it to reach high places.",
		"The mushrooms love to bounce. Gappi loves it too."],
	["guide_obstacle_float", "Floating Bricks", "brick_float", "Platforms in the air. Land on them and jump on to the next one.",
		"Pieces of the old land, floating since the Gap opened."],
	["guide_item_coin", "Coins", "coin_0", "Collect them as you run. Spend them in the Store. Coins on risky jumps are worth more.",
		"Each coin holds a little swirl of the galaxy Gappi came from."],
	["guide_power_magnet", "Magnet", "power_magnet", "Pulls the coins near you to you, for a few seconds.",
		"A gift from the crystal miners."],
	["guide_power_double", "Double Score", "power_double", "Your score and your coins count double, for a few seconds.",
		"Two stars that always shine together."],
	["guide_power_shield", "Shield", "power_shield", "A bubble around Gappi. It saves you from one hit.",
		"Made from the first bubble Gappi ever blew."],
	["guide_power_auto", "Auto Hole", "power_auto", "Holes snap open by themselves, on the ground or in a jump. You still jump.",
		"For a few seconds the galaxy on Gappi's belly does the work."],
	["guide_orb_mystery", "Mystery Orb", "orb_mystery", "Good or bad? Take it and see: 3, 2, 1, GO. Some effects help you, some make the run harder for a while.",
		"Nobody knows who leaves these orbs on the road. Some say the Gap itself."],
]

const SET_OPENS := ["set_controls", "set_layout", "set_tutorial", "set_lang", "set_privacy", "set_policy", "set_terms"]


func rail_cards() -> Array:
	## the cards of the open page / tab: {key, id, rect (content space, y from 0)}; sets rail_content_h
	var cr := rail_content_rect()
	var w := cr.size.x
	var out := []
	var y := 0.0
	var page := rail_page()
	var tab := rail_tab_i()
	var two := func(keys: Array, h: float, prefix: String) -> void:
		var cw := (w - 10.0) * 0.5
		for i in keys.size():
			out.append({"key": keys[i], "id": prefix + String(keys[i]), "rect": Rect2((i % 2) * (cw + 10.0), (i / 2) * (h + 10.0), cw, h)})
	match page:
		"shop":
			if tab == 0:
				for k in Tuning.UPGRADABLE:
					out.append({"key": k, "id": "rc_" + k, "rect": Rect2(0, y, w, 78)})
					y += 84.0
			else:
				var list: Array = Tuning.PACKS if tab == 1 else Tuning.CRYSTAL_PACKS
				var h := 136.0
				for i in list.size():
					out.append({"key": String(list[i]["id"]), "id": "pack_" + String(list[i]["id"]), "rect": Rect2(0, y, w, h)})
					y += h + 10.0
				out.append({"key": "restore", "id": "restore", "rect": Rect2(w * 0.5 - 120, y + 4, 240, 40)})
				y += 54.0
		"skins":
			var keys := []
			for d in skin_list():
				keys.append(d["id"])
			two.call(keys, 84.0, "rc_")
			y = ceil(keys.size() / 2.0) * 94.0
		"trophies":
			var keys2 := []
			for b in trophy_cards():
				keys2.append(b["id"])
			two.call(keys2, 96.0, "rc_")
			y = ceil(keys2.size() / 2.0) * 106.0
		"settings":
			for r in settings_tab_rows(tab):
				var id: String = r[0]
				var gh := 64.0 if id.begins_with("guide_") else 54.0
				out.append({"key": id, "id": ("rc_" + id) if (id in SET_OPENS or id.begins_with("guide_")) else id, "rect": Rect2(0, y, w, gh)})
				y += gh + 6.0
		"challenges":
			for i in prog.challenges.size():
				out.append({"key": str(i), "id": "rc_ch%d" % i, "rect": Rect2(0, y, w, 76)})
				y += 84.0
			out.append({"key": "daily", "id": "daily_open", "rect": Rect2(0, y + 34, w, 54)})
			y += 96.0
	rail_content_h = y
	return out


func rail_max_scroll() -> float:
	rail_cards()
	return maxf(rail_content_h - rail_content_rect().size.y, 0.0)


func rail_row_tops() -> Array:
	var tops := [0.0]
	for c in rail_cards():
		var y: float = (c["rect"] as Rect2).position.y
		if not tops.has(y):
			tops.append(y)
	tops.sort()
	return tops


func rail_stops() -> Array:
	## the scroll positions: the top of each card row, until the last row fits
	var mx := rail_max_scroll()
	var out := [0.0]
	if mx <= 0.0:
		return out
	for y in rail_row_tops():
		if y <= 0.0:
			continue
		out.append(y)
		if y >= mx - 0.5:
			break
	return out


func rail_shown_scroll() -> float:
	## D143 owner: the list scrolls a whole row at a time: the first card shown is always whole
	var best := 0.0
	for y in rail_stops():
		if y <= rail_scroll + 0.5:
			best = y
	return best


func rail_step(dir: int) -> void:
	var st := rail_stops()
	var i := clampi(st.find(rail_shown_scroll()) + dir, 0, st.size() - 1)
	rail_scroll = st[i]


func _rail_page_buttons(out: Array) -> void:
	var lr := rail_list_rect()
	if rail_sel != "":
		var dr := rail_detail_rect()
		out.append({"id": "rd_close", "rect": Rect2(dr.position.x + 14, dr.position.y + 14, 44, 44), "label": ""})
		if rail_page() == "settings" and rail_sel == "set_controls":
			out.append({"id": "rd_split", "rect": Rect2(dr.position.x + 24, dr.position.y + 150, dr.size.x - 48, 120), "label": ""})
			out.append({"id": "rd_buttons", "rect": Rect2(dr.position.x + 24, dr.position.y + 284, dr.size.x - 48, 120), "label": ""})
		elif rail_page() != "trophies" and not rail_sel.begins_with("guide_"):
			out.append({"id": "rd_act", "rect": Rect2(dr.position.x + 34, dr.end.y - 86, dr.size.x - 68, 60), "label": ""})
	out.append({"id": "rail_close", "rect": Rect2(lr.position.x + 14, lr.position.y + 14, 44, 44), "label": ""})
	var tr := rail_tab_rects()
	for i in tr.size():
		out.append({"id": "rt_%d" % i, "rect": tr[i], "label": ""})
	var cr := rail_content_rect()
	var sc := rail_shown_scroll()
	for c in rail_cards():
		var r: Rect2 = c["rect"]
		r.position += cr.position - Vector2(0, sc)
		var vis := r.intersection(cr)
		if vis.size.y > 20.0:
			out.append({"id": c["id"], "rect": vis, "label": ""})
	# a tap anywhere else on the list / detail does nothing (it never reaches the home behind)
	out.append({"id": "rail_block", "rect": lr, "label": ""})
	if rail_sel != "":
		out.append({"id": "rail_block", "rect": rail_detail_rect(), "label": ""})


func _rail_home_buttons(out: Array) -> void:
	var tc := top_chip_rects()
	out.append({"id": "chip_badges", "rect": tc["badges"], "label": ""})
	out.append({"id": "chip_crystals", "rect": tc["crystals"], "label": ""})
	out.append({"id": "chip_coins", "rect": tc["coins"], "label": ""})
	if home_ads_left() > 0 and ads_ok():
		out.append({"id": "home_ad", "rect": tc["ad"], "label": "+%d" % Tuning.HOME_AD_COINS})
	var items := rail_items()
	for k in items.size():
		out.append({"id": "rail_" + String(items[k][0]), "rect": rail_item_rect(k), "label": items[k][1]})
	if rail_det_k < 0.5 and rail_sel == "":
		var pc := play_center()
		var ps := 88.0 * play_scale()
		out.append({"id": "play", "rect": Rect2(pc - Vector2(ps, ps), Vector2(ps, ps) * 2.0), "label": "PLAY"})
	if news_on():
		out.append({"id": "news", "rect": news_rect(), "label": ""})


func open_rail(page: String) -> void:
	if rail_mode and rail_page() == page and state != "ready":
		close_rail()
		return
	rail_mode = true
	rail_sel = ""
	rail_scroll = 0.0
	rail_open_t = 0.0
	settings_back = "ready"
	match page:
		"skins":
			view_form = gappi_form()
			skin_sel = current_skin()
		"trophies":
			trophy_sel = ""
	state = page


func close_rail() -> void:
	rail_sel = ""
	state = "ready"
	write_save()


func rail_pick_tab(i: int) -> void:
	rail_sel = ""
	rail_scroll = 0.0
	rail_open_t = 0.25
	match rail_page():
		"skins":
			view_form = i
		"trophies":
			trophy_tab = Progress.TABS[i][0]
		_:
			if state == "packs":
				state = "shop"
			rail_tab[rail_page()] = i


func rail_act() -> void:
	## the detail's big button: what it says is what it does
	match rail_page():
		"shop":
			press_upgrade(rail_sel)
		"skins":
			skin_sel = rail_sel
			press_skin(rail_sel)
		"challenges":
			pass
		"settings":
			match rail_sel:
				"set_layout":
					state = "edit"
				"set_tutorial":
					rail_sel = ""
					rail_mode = false
					start_tutorial()
				"set_lang":
					say("More languages soon", Color(0.8, 0.9, 1.0))
				"set_privacy":
					ads.show_privacy_options()
				"set_policy":
					OS.shell_open(Tuning.SITE_URL + "/privacy.html")
				"set_terms":
					OS.shell_open(Tuning.SITE_URL + "/terms.html")


# ---- D142 daily reward calendar
func daily_pending() -> bool:
	return tutorial_done and daily_day != Time.get_date_string_from_system()


func daily_visible() -> bool:
	return state == "ready" and unlock_pending == "" and (daily_pending() or daily_show or daily_claim_t >= 0.0)


func daily_rect() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x * 0.5 - 450, s.y * 0.5 - 220, 900, 440)


func _daily_buttons(out: Array) -> void:
	var dr := daily_rect()
	if daily_claim_t >= 0.0:
		return
	if daily_pending():
		out.append({"id": "daily_claim", "rect": Rect2(dr.get_center().x - 150, dr.end.y - 88, 300, 62), "label": "Claim"})
	else:
		out.append({"id": "daily_close", "rect": Rect2(dr.get_center().x - 120, dr.end.y - 88, 240, 62), "label": "Close"})


func daily_claim() -> void:
	if not daily_pending():
		return
	var r: Dictionary = Tuning.DAILY_REWARDS[daily_idx % Tuning.DAILY_REWARDS.size()]
	if r.has("coins"):
		coins_total += int(r["coins"])
		say("DAY %d  +%d COINS" % [daily_idx + 1, int(r["coins"])], Color(1.0, 0.85, 0.45))
	if r.has("crystals"):
		items += int(r["crystals"])
		say("DAY %d  +%d CRYSTALS" % [daily_idx + 1, int(r["crystals"])], Color(0.8, 0.72, 1.0))
	daily_day = Time.get_date_string_from_system()
	daily_idx = (daily_idx + 1) % Tuning.DAILY_REWARDS.size()
	daily_claim_t = 0.0
	play("unlock" if sfx.has("unlock") else "bullseye")
	haptic(Tuning.HAPTIC_BEST)
	write_save()


func shop_panel() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x * 0.5 - 500, 96, 1000, 604)


func gappi_panel() -> Rect2:
	## D96: the right-hand panel of the Gappi screen (evolution + skins)
	var s := get_viewport_rect().size
	return Rect2(s.x - 742, 100, 712, 590)


func home_x() -> float:
	## the column of the logo and the PLAY button on the home screen
	return get_viewport_rect().size.x * 0.635


func pause_panel() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x * 0.5 - 180, s.y * 0.5 - 225, 360, 450)


func go_layout() -> Dictionary:
	## owner's card: everything placed from the top, no empty gap above Play Again (menu.gd uses the same)
	var dp := dead_panel()
	var top_box: bool = not go_line.is_empty() and go_line["box"] != "bubble"
	var y0: float = dp.position.y + (190.0 if top_box else 116.0)
	var info_h := 30.0 if death_info != "" else 0.0
	var content_end: float = (y0 + 170.0 if top_box else y0 + 144.0 + 74.0 + 46.0) + info_h
	return {"top_box": top_box, "y0": y0, "play_y": content_end + 22.0, "info_h": info_h}


func dead_panel() -> Rect2:
	var s := get_viewport_rect().size
	var h := minf(626.0, s.y - 70.0)      # D136: room under Extra Life, inside the frame
	return Rect2(s.x * 0.5 - 360, s.y * 0.5 - h * 0.5 - 12.0, 720, h)      # owner's card: title + line inside


func trophy_cards() -> Array:
	## D99: the badges shown in the current tab (hidden ones are shown as "?")
	var out := []
	for b in Progress.BADGES:
		if b["tab"] == trophy_tab:
			out.append(b)
	return out


func trophy_detail_panel() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x * 0.5 - 560, 110, 1120, 560)


func settings_row_h() -> float:
	## step 4b: rows shrink a little on short screens so the whole panel always fits, with room at the bottom
	var s := get_viewport_rect().size
	return clampf((s.y - 60.0 - 150.0) / float(settings_rows().size()), 40.0, 54.0)


func settings_panel() -> Rect2:
	var s := get_viewport_rect().size
	var h := 110.0 + settings_rows().size() * settings_row_h() + 40.0
	return Rect2(s.x * 0.5 - 340, maxf(s.y * 0.5 - h * 0.5 - 14.0, 10.0), 680, h)


func settings_rows() -> Array:
	var rows := [["set_sound", "Sound"], ["set_music", "Music"], ["set_vib", "Vibration"], ["set_tough", "Tough talk"], ["set_controls", "Controls"]]
	if control_mode == "split":
		rows.append(["set_zone", "Middle gap"])
	if control_mode == "buttons":
		rows.append(["set_layout", "Buttons"])   # step 4: size, see-through, place (D153: only with buttons)
	rows.append(["set_tutorial", "Tutorial"])
	if dev_ok():
		rows.append(["set_debug", "Dev numbers"])   # D117: hidden in exported builds
	rows.append(["set_lang", "Language"])
	if ads != null and ads.privacy_options_needed():
		rows.append(["set_privacy", "Privacy options"])   # D123: ad consent can be changed (EU / UK, phone)
	rows.append(["set_policy", "Privacy policy"])          # D141 owner: the website's pages
	rows.append(["set_terms", "Terms of use"])
	return rows


func music_slider(row: Rect2) -> Rect2:
	return Rect2(row.end.x - 270, row.get_center().y - 6, 250, 12)


func skin_list() -> Array:
	## D105: the skins shown on the Gappi screen: Gappi's, or the chosen form's own
	var f := view_form if view_form >= 0 else gappi_form()     # D130: a tapped locked form shows its skins
	var all: Array = Tuning.SKINS if f == 0 else Tuning.FORM_SKINS[mini(f, 2)]
	return all.filter(func(d): return not d.get("hidden", false))   # D143: hidden skins wait for their art


func current_skin() -> String:
	var f := gappi_form()
	if f == 0:
		return skin
	return String(form_skins.get(str(f), Tuning.FORM_SKINS[mini(f, 2)][0]["id"]))


func skin_owned(id: String) -> bool:
	return id == "normal" or skins_owned.has(id) or (id == "gapster" and form_unlocked(1)) or (id == "gaplord" and form_unlocked(2))


func wear_skin(id: String) -> void:
	if id.begins_with("gapster") or id.begins_with("gaplord"):
		form_skins[str(skin_form(id))] = id
	else:
		skin = id


func skin_def(id: String) -> Dictionary:
	for f in Tuning.FORM_SKINS:
		for d in Tuning.FORM_SKINS[f]:
			if d["id"] == id:
				return d
	for d in Tuning.SKINS:
		if d["id"] == id:
			return d
	return {}


func ui_press(id: String) -> void:
	if id == "rail_block":
		return
	play("ui_tap")
	if id.begins_with("rail_") and id != "rail_close":
		open_rail(id.substr(5))
		return
	if id.begins_with("rt_"):
		rail_pick_tab(int(id.substr(3)))
		return
	if id.begins_with("rc_"):
		var key := id.substr(3)
		if rail_page() == "challenges":
			return
		if rail_sel == key:
			rail_sel = ""
		else:
			if rail_sel == "":
				rail_det_t = 0.0                 # D143: it slides in once; switching cards changes only what is inside
			rail_sel = key
			if rail_page() == "skins":
				skin_sel = key
		return
	if id == "skin_action":
		press_skin(skin_sel)
		return
	if id.begins_with("tab_"):
		trophy_tab = id.substr(4)
		return
	if id.begins_with("badge_"):
		var bd: Dictionary = prog.badge(id.substr(6))
		if not bd.is_empty() and (prog.visible(bd) and (bd["tab"] != "secret" or prog.level_of(bd["id"]) > 0)):
			trophy_sel = bd["id"]
		return
	if id.begins_with("form_"):
		press_form(int(id.substr(5)))
		return
	if id.begins_with("up_"):
		press_upgrade(id.substr(3))
		return
	if id.begins_with("skin_"):
		skin_sel = id.substr(5)              # D96: a tile shows that skin big; the button acts
		return
	if id.begins_with("pack_"):
		var pid := id.substr(5)
		if not packs_owned.has(pid):
			billing.buy(pid)                 # D125
		return
	match id:
		"pause":
			state = "pause"
			jump_fingers.clear()
		"resume":
			state = "play"
		"play":
			rail_sel = ""
			if state != "ready":
				state = "ready"
			if ads != null and session_runs > 0 and ads.interstitial_due(runs_done):   # D129: never on the first Play   # D110: the 4th-game rule counts from home too
				ads.show_interstitial(_after_break_ad)
			else:
				begin()
		"restart":
			begin()
		"play_again":
			retry()
		"packs":
			if not (rail_mode and rail_page() == "shop" and state != "ready"):
				open_rail("shop")
			rail_pick_tab(1)
		"packs_back":
			state = "shop"
		"restore":
			billing.restore()
		"share":
			share_score()
		"replay_run":
			start_replay()                   # D149: watch the last seconds again
		"replay_back":
			end_replay()
		"replay_again":
			replay_t = 0.0                   # D150: tap the video = watch it again
		"home_ad":
			if home_ads_left() > 0 and ads_ok():
				ads.show_rewarded("home_coins", _after_home_ad)
		"home", "dead_home":
			reset_world()
			rail_sel = ""
			state = "ready"
		"shop":
			open_rail("shop")
		"trophies":
			open_rail("trophies")
		"trophy_close":
			trophy_sel = ""
		"challenges":
			open_rail("challenges")
		"rail_close":
			close_rail()
		"rd_close":
			rail_sel = ""
		"rd_act":
			rail_act()
		"rd_split":
			control_mode = "split"
			write_save()
		"rd_buttons":
			control_mode = "buttons"
			write_save()
		"chip_badges":
			open_rail("trophies")
		"chip_coins", "chip_crystals":
			if not (rail_mode and rail_page() == "shop" and state != "ready"):
				open_rail("shop")
			rail_pick_tab(1 if id == "chip_coins" else 2)
		"daily_claim":
			daily_claim()
		"daily_open":
			state = "ready"
			rail_sel = ""
			daily_show = true
		"daily_close":
			daily_show = false
		"news":
			news_seen = Tuning.NEWS
			write_save()
		"reward_ok":
			if not prog.queue.is_empty():
				prog.queue.pop_front()
				reward_t = 0.0
				reward_heard = false
				write_save()
		"second_life":
			if life_offer():
				life_ads_left = int(Tuning.EXTRA_LIVES[lives_used]["ads"])
				ads.show_rewarded("extra_life", _after_life_ad, life_ad_part())
		"double_coins":
			if not coins_doubled and lives_used == 0 and coins_run > 0:
				ads.show_rewarded("double_coins", _after_coins_ad)
		"skins":
			open_rail("skins")
		"unlock_use":
			skin = unlock_pending
			unlock_pending = ""
			write_save()
		"unlock_ok":
			unlock_pending = ""
			write_save()
		"unlock_play":
			unlock_pending = ""
			begin()
		"back":
			close_rail()
		"settings":
			open_rail("settings")
		"pause_settings":
			rail_mode = false
			settings_back = state
			state = "settings"
		"settings_close":
			state = settings_back
			write_save()
		"set_sound":
			sound_on = not sound_on
			write_save()
		"set_music":
			var sr := Rect2()
			for b in ui_buttons():
				if b["id"] == "set_music":
					sr = music_slider(b["rect"])
			music_vol = clampf((last_ui_pos.x - sr.position.x) / sr.size.x, 0.0, 1.0)
			write_save()
		"set_tough":
			tough_talk = not tough_talk
			write_save()
		"set_vib":
			vib_on = not vib_on
			if vib_on:
				Input.vibrate_handheld(Tuning.HAPTIC_SHIELD, Tuning.HAPTIC_AMP)
			write_save()
		"set_controls", "mode":
			control_mode = "buttons" if control_mode == "split" else "split"
			write_save()
		"set_zone", "zone":
			# cycle 10% -> 12% -> 15% -> 0% -> 10%
			var opts := [0.10, 0.12, 0.15, 0.0]
			var i := 0
			for j in opts.size():
				if absf(opts[j] - dead_zone) < 0.001:
					i = j
			dead_zone = opts[(i + 1) % opts.size()]
			write_save()
		"set_layout", "edit":
			state = "edit"
		"set_debug", "debug":
			show_debug = not show_debug
			write_save()
		"set_tutorial", "tutorial":
			start_tutorial()
		"set_privacy":
			ads.show_privacy_options()
		"set_policy":
			OS.shell_open(Tuning.SITE_URL + "/privacy.html")
		"set_terms":
			OS.shell_open(Tuning.SITE_URL + "/terms.html")
		"set_lang":
			say("More languages later", Color(0.8, 0.9, 1.0))
		"edit_done":
			write_save()
			state = "settings"
			rail_sel = "set_layout" if rail_mode else ""
		"edit_reset":
			btn_jump = BTN_JUMP_DEFAULT
			btn_throw = BTN_THROW_DEFAULT
			btn_alpha = 0.8


func ads_ok() -> bool:
	## D115: ads allowed here (not on CrazyGames Basic launch)
	return ads != null and ads.ads_ok()


func pack_card(k: int) -> Rect2:
	## D125: the 4 pack cards side by side
	var size := get_viewport_rect().size
	var w := minf(290.0, (size.x - 120.0) / 4.0 - 16.0)
	var x0 := size.x * 0.5 - (w * 4.0 + 16.0 * 3.0) * 0.5
	return Rect2(x0 + k * (w + 16.0), 112, w, 400)   # D130: shorter, the crystal packs go below


func grant_pack(pid: String, token := "") -> void:
	## D125: pay out a pack once (a bought pack, or Restore Purchases)
	for cpk in Tuning.CRYSTAL_PACKS:
		if cpk["id"] == pid:
			# D130: crystal packs can be bought again and again; each purchase (token) pays once
			if token != "" and crystal_tokens.has(token):
				return
			if token != "":
				crystal_tokens.append(token)
			items += int(cpk["crystals"])        # spendable crystals (evolution is earned by playing)
			say("+%d CRYSTALS" % int(cpk["crystals"]), Color(0.75, 0.65, 1.0))
			write_save()
			return
	if packs_owned.has(pid):
		return
	var d: Dictionary = {}
	for pk in Tuning.PACKS:
		if pk["id"] == pid:
			d = pk
	if d.is_empty():
		return
	packs_owned.append(pid)
	coins_total += int(d.get("coins", 0))
	if d.has("crystals"):
		items += int(d["crystals"])
		check_unlocks()
	if d.get("no_ads", false):
		no_ads = true
		if ads != null:
			ads.remove_ads = true
	if d.get("evolve", false):
		for i in range(1, Tuning.FORMS.size()):
			if not form_unlocked(i):
				forms_bought.append(i)                       # the next evolution
				var fs: Array = Tuning.FORM_SKINS[mini(i, 2)]
				if fs.size() > 1 and not skins_owned.has(fs[1]["id"]):
					skins_owned.append(fs[1]["id"])          # and its first skin
				break
	for _n in int(d.get("skins", 0)):
		var best := ""
		var cost := 1 << 30
		for sd in skin_list():                               # the cheapest skin you don't have yet
			if sd.has("coins") and not skin_owned(sd["id"]) and int(sd["coins"]) < cost:
				best = sd["id"]
				cost = int(sd["coins"])
		if best != "":
			skins_owned.append(best)
	say("THANK YOU!  %s" % String(d["name"]).to_upper(), Color(1.0, 0.85, 0.45))
	write_save()


func share_score() -> void:
	## D131 owner: share the run with a dare + the Play Store link (phone share menu: WhatsApp, Instagram...)
	var m := maxi(int(run_m()), 0)
	var line := "I ran %s m in SnapGap. Beat that. I dare you." % str(m)
	if m >= int(best_m) and m > 0:
		line = "New best: %s m in SnapGap. You can't touch this." % str(m)
	var text := "%s\n%s" % [line, Tuning.STORE_URL]
	if _android_share(text):
		return
	DisplayServer.clipboard_set(text)        # PC / web: copied, paste it anywhere
	say("Copied! Paste it to a friend", Color(0.8, 0.9, 1.0))


func _android_share(text: String) -> bool:
	## Android's own share menu, without a plugin: an Intent made from an intent: link
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return false
	var rt = Engine.get_singleton("AndroidRuntime")
	var activity = rt.getActivity()
	var intent_c = JavaClassWrapper.wrap("android.content.Intent")
	if activity == null or intent_c == null:
		return false
	var uri := "intent:#Intent;action=android.intent.action.SEND;type=text/plain;S.android.intent.extra.TEXT=%s;end" % text.uri_encode()
	var send = intent_c.parseUri(uri, 0)
	if send == null:
		return false
	var chooser = intent_c.createChooser(send, "Share your run")
	activity.startActivity(chooser)
	return true


func _billing_msg(text: String) -> void:
	say(text, Color(0.8, 0.9, 1.0))


func life_offer() -> bool:
	## D110: an Extra Life can be offered (not after x2 Coins, at most 3 in a run)
	return ads_ok() and not coins_doubled and lives_used < Tuning.EXTRA_LIVES.size()


func life_ad_part() -> String:
	var n := int(Tuning.EXTRA_LIVES[lives_used]["ads"])
	return "" if n < 2 else "%d / %d" % [n - life_ads_left + 1, n]


func _after_life_ad(ok: bool) -> void:
	if not ok:
		life_ads_left = 0
		say("No ad right now, try again", Color(0.8, 0.9, 1.0))
		return
	life_ads_left -= 1
	if life_ads_left > 0:
		ads.show_rewarded("extra_life", _after_life_ad, life_ad_part())   # the second ad
	else:
		revive()


func home_ads_left() -> int:
	if home_ad_day != Time.get_date_string_from_system():
		return Tuning.HOME_AD_PER_DAY
	return maxi(Tuning.HOME_AD_PER_DAY - home_ad_count, 0)


func _after_home_ad(ok: bool) -> void:
	if not ok:
		return
	var today := Time.get_date_string_from_system()
	if home_ad_day != today:
		home_ad_day = today
		home_ad_count = 0
	home_ad_count += 1
	coins_total += Tuning.HOME_AD_COINS
	say("+%d COINS" % Tuning.HOME_AD_COINS, Color(1.0, 0.85, 0.45))
	write_save()


func _after_coins_ad(ok: bool) -> void:
	if ok:
		double_coins()


func _after_break_ad(_ok: bool) -> void:
	begin()


func revive() -> void:
	## D108 extra life (after an ad): the run goes on from here. The crash is not counted; nearby
	## obstacles and gaps are cleared, a short safe time, the speed eases back like after a shield.
	if state != "dead" or not life_offer():
		return
	var bonus := int(Tuning.EXTRA_LIVES[lives_used]["bonus"])
	lives_used += 1
	var rm := run_m()
	if counting():
		prog.undo_run(rm, coins_run)
	coins_total -= coins_run
	coins_run = coins_raw
	runs_done = maxi(runs_done - 1, 0)
	prog.queue.clear()
	var keep: Array = []
	for o in objs:
		var ox: float = float(o.get("x", 0.0))
		if ox > px - 3.0 and ox < px + 18.0 and o["t"] in ["wall", "hurdle", "block", "spring", "pit"]:
			continue
		keep.append(o)
	objs = keep
	# D148 owner: the extra life always starts on something solid: over a gap or the sea a safe
	# platform appears under Gappi (a long sea that started earlier was still under him)
	var under := pit_at(px + Tuning.HITBOX_W * 0.5)
	if not under.is_empty() or not pit_at(px + 10.0).is_empty():
		var pf := Placement.make_block(px - 3.0, 24.0, -0.5, 0.0, false)
		pf["style"] = "sea" if under.get("water", false) or pit_at(px + 10.0).get("water", false) else "bridge"
		pf["revive"] = true
		objs.append(pf)
	ry = 0.0
	vy = 0.0
	on_ground = true
	invuln_t = Tuning.REVIVE_SHIELD_S       # D148 owner: a shield for a few seconds (shown top left)
	revive_shield = true
	slow_t = Tuning.SHIELD_RECOVER_S * 0.5
	state = "play"
	if bonus > 0:
		coins_run += bonus                   # D113: into this run's coins (seen while playing and on the card)
		run_ad_bonus += bonus
		say("EXTRA LIFE!  +%d COINS" % bonus, Color(0.5, 1.0, 0.7))
	else:
		say("EXTRA LIFE!", Color(0.5, 1.0, 0.7))
	write_save()


func double_coins() -> void:
	## D108: this run's coins once more (after an ad)
	if coins_doubled:
		return
	coins_doubled = true
	coins_total += coins_run
	if counting():
		prog.add("coins_earned", coins_run)
		prog.add("coins", coins_run)
	coins_run *= 2
	say("COINS x2!", Color(1.0, 0.85, 0.45))
	write_save()


func press_form(i: int) -> void:
	## D98: an unlocked form becomes the one you play with; the king can be bought (hard)
	if form_unlocked(i):
		form_sel = i
		view_form = -1
		skin_sel = current_skin()
		write_save()
		return
	# D130 owner: a locked form can be looked at (big picture + its skins), not played
	view_form = i
	skin_sel = String(Tuning.FORM_SKINS[mini(i, 2)][0]["id"])
	if Tuning.FORM_COINS.has(i):
		var price: int = Tuning.FORM_COINS[i]
		if coins_total >= price:
			coins_total -= price
			forms_bought.append(i)
			form_sel = i
			write_save()
			say("%s IS YOURS!" % String(Tuning.FORMS[i]["name"]), Color(1.0, 0.85, 0.45))
		else:
			say("%d crystals, or %d coins" % [int(Tuning.FORMS[i]["items"]), price], Color(1.0, 0.8, 0.8))
	else:
		say("Collect %d crystals" % int(Tuning.FORMS[i]["items"]), Color(0.8, 0.75, 1.0))


func upgrade_price(k: String, cell: int) -> int:
	var steps: Array = Tuning.UPGRADE_STEP_PRICES.get(k, Tuning.UPGRADE_STEP_PRICES["default"])
	return int(steps[clampi(cell / 3, 0, steps.size() - 1)])


func store_open(k: String) -> bool:
	## D100: opens when ANY of its conditions is met (e.g. shield: 10 games or one 2,000 m run)
	var r: Dictionary = Tuning.STORE_OPEN.get(k, {})
	if r.is_empty():
		return true
	if r.has("best_m") and best_m >= float(r["best_m"]):
		return true
	if r.has("games") and prog.stat("games") >= float(r["games"]):
		return true
	return false


func store_lock_text(k: String) -> String:
	var r: Dictionary = Tuning.STORE_OPEN.get(k, {})
	if r.has("games") and r.has("best_m"):
		return "After %d games or %d m" % [int(r["games"]), int(r["best_m"])]
	if r.has("best_m"):
		return "Opens at %d m" % int(r["best_m"])
	return "After %d games" % int(r.get("games", 0))


func press_upgrade(k: String) -> void:
	## D99: the next cell of a power-up
	if not store_open(k):
		var r: Dictionary = Tuning.STORE_OPEN.get(k, {})
		say(store_lock_text(k), Color(0.85, 0.85, 1.0))
		return
	var lvl := int(upgrades.get(k, 0))
	if lvl >= Tuning.UPGRADE_CELLS:
		return
	var price := upgrade_price(k, lvl)
	if coins_total >= price:
		coins_total -= price
		upgrades[k] = lvl + 1
		write_save()
		play("bullseye", 1.4)
	else:
		say("You need %d more coins" % (price - coins_total), Color(1.0, 0.7, 0.7))


func skin_form(id: String) -> int:
	## D130: 0 Gappi, 1 Gapster, 2 Gaplord
	if id.begins_with("gapster"):
		return 1
	if id.begins_with("gaplord"):
		return 2
	return 0


func press_skin(id: String) -> void:
	## D94: owned -> wear it; coins -> buy it if you have enough; gold -> collect crystals
	var d := skin_def(id)
	if d.is_empty():
		return
	var sf := skin_form(id)
	if not form_unlocked(sf):
		say("Unlock %s first: %d crystals" % [String(Tuning.FORMS[sf]["name"]).capitalize(), int(Tuning.FORMS[sf]["items"])], Color(0.8, 0.75, 1.0))
		return
	if skin_owned(id):
		if sf != gappi_form():
			form_sel = sf                    # wearing a form's skin plays that form
		wear_skin(id)
		write_save()
		return
	if d.has("crystals"):
		# D130 owner: these skins are bought with crystals (the spendable ones; evolution is not touched)
		var cp: int = d["crystals"]
		if items >= cp:
			items -= cp
			skins_owned.append(id)
			if sf != gappi_form():
				form_sel = sf
			wear_skin(id)
			write_save()
			say("%s IS YOURS!" % String(d["name"]).to_upper(), Color(1.0, 0.85, 0.45))
		else:
			say("You need %d more crystals" % (cp - items), Color(0.85, 0.75, 1.0))
		return
	if d.has("coins"):
		var price: int = d["coins"]
		if coins_total >= price:
			coins_total -= price
			skins_owned.append(id)
			wear_skin(id)
			write_save()
			say("%s IS YOURS!" % String(d["name"]).to_upper(), Color(1.0, 0.85, 0.45))
		else:
			say("You need %d more coins" % (price - coins_total), Color(1.0, 0.7, 0.7))
	elif d.has("unlock"):
		say("Gets unlocked at %d crystals in total" % int(d["unlock"]), Color(0.8, 0.75, 1.0))


# ---------- Mode B layout editor: drag to move, drag the corner to resize ----------
func frac_rect(r: Rect2) -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(r.position * s, r.size * s)


func touch_rect(r: Rect2) -> Rect2:
	## step 4: the touch area is 20% bigger than the oval you see (a thumb never misses)
	var fr := frac_rect(r)
	return fr.grow_individual(fr.size.x * 0.1, fr.size.y * 0.1, fr.size.x * 0.1, fr.size.y * 0.2)


func edit_sliders() -> Array:
	## step 4: the Buttons screen: see-through, width, height (id, label, rect, value 0..1)
	var s := get_viewport_rect().size
	var x0 := s.x * 0.5 - 230.0
	var out := []
	var vals := [btn_alpha, inverse_lerp(0.10, 0.32, btn_jump.size.x), inverse_lerp(0.10, 0.30, btn_jump.size.y)]
	var names := [["alpha", "See-through"], ["w", "Width"], ["h", "Height"]]
	for i in 3:
		out.append({"id": names[i][0], "label": names[i][1], "rect": Rect2(x0, 210.0 + i * 70.0, 460.0, 40.0), "v": clampf(vals[i], 0.0, 1.0)})
	return out


func set_edit_slider(id: String, v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if id == "alpha":
		btn_alpha = v
		return
	for which in ["jump", "throw"]:
		var r: Rect2 = btn_jump if which == "jump" else btn_throw
		var c := r.get_center()
		var sz := r.size
		if id == "w":
			sz.x = lerpf(0.10, 0.32, v)
		else:
			sz.y = lerpf(0.10, 0.30, v)
		r = Rect2(c - sz * 0.5, sz)
		r.position.x = clampf(r.position.x, 0.0, 1.0 - r.size.x)
		r.position.y = clampf(r.position.y, 0.0, 1.0 - r.size.y)
		if which == "jump":
			btn_jump = r
		else:
			btn_throw = r


func edit_start(index: int, pos: Vector2) -> void:
	for sl in edit_sliders():
		if sl["rect"].grow(14.0).has_point(pos):
			edit_drag[index] = {"which": "", "mode": "slider", "id": sl["id"], "rect": sl["rect"]}
			set_edit_slider(sl["id"], (pos.x - sl["rect"].position.x) / sl["rect"].size.x)
			return
	for which in ["jump", "throw"]:
		var r := frac_rect(btn_jump if which == "jump" else btn_throw)
		var corner := r.position + r.size
		if pos.distance_to(corner) < 50.0:
			edit_drag[index] = {"which": which, "mode": "resize", "grab": pos - corner}
			return
		if r.has_point(pos):
			edit_drag[index] = {"which": which, "mode": "move", "grab": pos - r.position}
			return


func edit_move(index: int, pos: Vector2) -> void:
	if not edit_drag.has(index):
		return
	var d: Dictionary = edit_drag[index]
	if d["mode"] == "slider":
		set_edit_slider(d["id"], (pos.x - d["rect"].position.x) / d["rect"].size.x)
		return
	var s := get_viewport_rect().size
	var r: Rect2 = btn_jump if d["which"] == "jump" else btn_throw
	if d["mode"] == "move":
		var p: Vector2 = (pos - d["grab"]) / s
		p.x = clampf(p.x, 0.0, 1.0 - r.size.x)
		p.y = clampf(p.y, 0.0, 1.0 - r.size.y)
		r.position = p
	else:
		var corner: Vector2 = (pos - d["grab"]) / s
		var sz := corner - r.position
		sz.x = clampf(sz.x, 0.08, 1.0 - r.position.x)
		sz.y = clampf(sz.y, 0.12, 1.0 - r.position.y)
		r.size = sz
	if d["which"] == "jump":
		btn_jump = r
	else:
		btn_throw = r


# ================= simulation =================
func _physics_process(delta: float) -> void:
	var real_dt := delta
	prev_px = px
	prev_ry = ry
	if is_portrait():
		pending.clear()
		return                          # A17: phone held upright: the game waits (menu.gd shows "turn your phone")
	if msg_t > 0.0:
		msg_t -= real_dt
	elif banner_t > 0.0 and not orb_revealing():
		banner_t -= real_dt             # D149 owner: one centre text at a time (a banner waits while a short message shows)
	if flash_t > 0.0:
		flash_t -= real_dt
	if secsim_on():
		secsim_tick(delta)
	if state == "dead" and badgesim_n > 0:
		badgesim_games += 1
		var got := []
		var coins_b := 0
		for q in prog.queue:
			got.append("%s%s" % [q["title"], " (%s)" % q.get("sub", "") if q["kind"] == "badge" else ""])
			coins_b += int(q.get("coins", 0))
		print("GAME %2d  %5d m  coins run %4d  reward coins %4d  | %s" % [badgesim_games, int(run_m()), coins_run, coins_b, ", ".join(got)])
		if badgesim_games >= badgesim_n and holelog_n > 0:
			for e in hole_log:
				print("HOLE %s" % JSON.stringify(e))
			get_tree().quit()
			return
		if badgesim_games >= badgesim_n:
			var tl: Vector2i = prog.total_levels()
			print("TOTAL badge levels %d / %d   coins now %d" % [tl.x, tl.y, coins_total])
			get_tree().quit()
			return
		start_run()
		return
	if state == "dead":
		dead_t += real_dt
		if replay_after_t <= Tuning.REPLAY_AFTER_S and replay_buf.size() > 0:
			replay_after_t += real_dt                # D151: the dizzy moments after the hit go in the video
			replay_record()

		if replay_auto and not tutorial and unlock_pending == "":
			# D151: the card waits while the dizzy moment is still being recorded, then the replay starts
			dead_t = minf(dead_t, 0.55)
			if replay_after_t > Tuning.REPLAY_AFTER_S or (dead_t >= 0.55 and replay_buf.size() < 20):
				start_replay()
			return
		if (bot_on and not batch_on and shot_dir == "" and dead_t > 1.0) or (not test_tpl.is_empty() and dead_t > 0.6):
			start_run()          # autopilot keeps playing
		return
	if state != "play":
		pending.clear()
		return

	# tutorial rewind animation (sim paused)
	if rewind_t >= 0.0:
		rewind_t += real_dt
		var k := clampf(rewind_t / Tuning.REWIND_TIME, 0.0, 1.0)
		px = lerpf(rewind_from, rewind_to, k * k * (3.0 - 2.0 * k))
		if k >= 1.0:
			rewind_t = -1.0
			pending.clear()
		return

	# tutorial finished -> ready banner -> real run
	if tut_done_t >= 0.0:
		tut_done_t += real_dt
		if tut_done_t > 1.6:
			continue_into_run()
		# keep running on the empty road
	# freeze frame pauses every game timer equally
	if freeze > 0.0:
		freeze -= real_dt
		return

	# near-miss slow-mo eases in and out (D26: no sudden changes)
	var ts_target := 1.0
	if slowmo_t > 0.0:
		slowmo_t -= real_dt
		ts_target = Tuning.NEAR_MISS_SCALE
	ts_target *= orb_time_scale()          # D149: SLOW-MO / SUPER SPEED (eased in and out)
	if tscale > ts_target:
		tscale = maxf(ts_target, tscale - Tuning.SLOWMO_IN_RATE * real_dt)
	else:
		tscale = minf(ts_target, tscale + Tuning.SLOWMO_OUT_RATE * real_dt)
	var dt := real_dt * tscale

	step(dt)
	if state == "play":
		replay_after_t = 0.0
		replay_record()
	elif state == "dead" and replay_after_t == 0.0:
		replay_record()                          # the moment of the hit


func step(dt: float) -> void:
	run_time += dt
	# ---- speed: smooth curve x breather dip x tutorial ----
	update_breather(dt)
	var target := Tuning.speed_at(run_m()) * dip_mul * (1.0 - Tuning.ASSIST_SPEED * assist)
	if slow_t > 0.0:
		# D74: shield used: speed dropped, eases back to the curve over SHIELD_RECOVER_S
		slow_t = maxf(0.0, slow_t - dt)
		var kk := 1.0 - slow_t / Tuning.SHIELD_RECOVER_S
		kk = kk * kk * (3.0 - 2.0 * kk)
		target *= Tuning.SHIELD_SLOW + (1.0 - Tuning.SHIELD_SLOW) * kk
	if test_speed > 0.0:
		target = test_speed
	if fever_t > 0.0:
		target *= Tuning.FEVER_SPEED      # D41: boost, eased by ACCEL like every speed change
	if tutorial:
		target = Tuning.speed_at(0.0) * Tuning.TUTORIAL_SPEED
	# D26: speed only ever moves gradually toward its target
	if speed < target:
		speed = minf(target, speed + Tuning.ACCEL * dt)
	else:
		speed = maxf(target, speed - Tuning.DECEL * dt)

	if not tutorial:
		spawn_ahead()
		var si := Tuning.stage_index(run_m())
		if si != last_stage:
			if last_stage >= 0 and show_debug:
				show_banner("STAGE: " + Tuning.STAGES[si]["name"])
			last_stage = si

	if not tutorial and test_tpl.is_empty():
		update_gauntlet(dt)
		update_nemesis()
	if bot_on and not tutorial:
		bot_think()
	if fever_t > 0.0:
		fever_t -= dt
	# power-up timers and effects
	if rescue_t > 0.0:
		rescue_t = 0.0 if on_ground else rescue_t - dt   # landed on something: rescue over
	if invuln_t > 0.0:
		invuln_t -= dt
	for k in power_t.keys():
		power_t[k] -= dt
		if power_t[k] <= 0.0:
			power_t.erase(k)
	update_orb(dt)
	if power_t.has("magnet"):
		var cx := px + Tuning.HITBOX_W * 0.5
		var cy := ry + Tuning.HITBOX_H * 0.5
		for o in objs:
			if o["t"] == "coin" and not o["taken"]:
				var d := Vector2(cx - o["x"], cy - o["y"])
				if d.length() < Tuning.MAGNET_R + float(Tuning.FORM_MAGNET_R.get(gappi_form(), 0.0)) and d.length() > 0.01:
					var mv := d.normalized() * Tuning.MAGNET_PULL * dt
					o["x"] += mv.x
					o["y"] += mv.y
	if power_t.has("auto") and recharge <= 0.0:
		# holes open by themselves at the Perfect moment; jumping is still yours
		var tg: Dictionary = find_target()
		if not tg.is_empty():
			var st_a: Dictionary = Tuning.stage_at(run_m())
			var aim: float = (Tuning.HOLE_OPEN_S + st_a["perfect"]) * 0.5
			if (tg["x"] - (px + Tuning.HITBOX_W)) / maxf(speed, 1.0) <= aim:
				do_throw()
	var fm := gappi_form()
	if form_seen >= 0 and fm > form_seen:
		show_banner("EVOLVED: " + str(Tuning.FORMS[fm]["name"]))
		play("unlock" if sfx.has("unlock") else "bullseye", 1.0 if sfx.has("unlock") else 0.7)
		pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W * 0.5, ry + 0.8, Color(0.7, 0.6, )
	form_seen = fm
	if not tutorial and best_m > 50.0 and not passed_best and run_m() > best_m:
		passed_best = true
		victory_t = 0.0
		celebrate()                        # D147 owner: the gold orbit sparkles around Gappi
		popup(px + 3.0, 2.8, "NEW BEST!", Color(0.5, 1.0, 0.6), 46, true)
		haptic(Tuning.HAPTIC_BEST)
		play("new_best" if sfx.has("new_best") else "bullseye", 1.0 if sfx.has("new_best") else 1.2)
		voice("happy", 0.5, -9.0)
	if batch_on and run_m() > batch_cap:
		batch_record()
		return

	# ---- actions from input (finger down -> acted on this tick) ----
	for a in pending:
		btn_press[a] = Time.get_ticks_msec()        # step 4: the oval squashes and ripples
		if a == "jump":
			jbuffer = Tuning.JUMP_BUFFER
		elif a == "throw":
			if recharge <= 0.0:
				do_throw()
			elif recharge <= Tuning.THROW_EARLY_FIRE:
				throw_waiting = true
	pending.clear()
	if recharge > 0.0:
		recharge -= dt
		if recharge <= 0.0 and throw_waiting:
			throw_waiting = false
			do_throw()

	# ---- runner ----
	runner_physics(dt)
	if state != "play":
		return
	var dx := speed * dt
	px += dx

	# ---- D68: drop walls fall, crumbling bricks count down, spring pads spring back ----
	var front_x := px + Tuning.HITBOX_W
	for o in objs:
		if o["t"] == "wall" and float(o.get("drop_y", 0.0)) > 0.0:
			if o.get("dropping", false) or o["x"] - front_x <= (Tuning.DROP_LEAD_S + Tuning.DROP_FALL_S) * maxf(speed, 1.0):
				o["dropping"] = true
				o["drop_y"] = maxf(0.0, float(o["drop_y"]) - Tuning.DROP_FROM_Y / Tuning.DROP_FALL_S * dt)
				if o["drop_y"] <= 0.0:
					shake = maxf(shake, 0.45)
					haptic(Tuning.HAPTIC_SNAP)
					play("drop_wall" if sfx.has("drop_wall") else "bonk", 1.0 if sfx.has("drop_wall") else 0.6)
					burst(o["x"] + o["w"] * 0.5, 0.1, Color(0.8, 0.7, 0.6, 0.8), 14, 3.0)
		elif o["t"] == "block" and o.has("crumble_t") and not o.get("gone", false):
			o["crumble_t"] -= dt
			if o["crumble_t"] <= 0.0:
				o["gone"] = true
				o["fall"] = 0.0
				burst(o["x"] + o["w"] * 0.5, o["y1"], Color(0.78, 0.45, 0.25), 12, 2.5)
		elif o["t"] == "block" and o.get("gone", false):
			o["fall"] = float(o.get("fall", 0.0)) + dt
		elif o["t"] == "spring" and o["push"] > 0.0:
			o["push"] = maxf(0.0, o["push"] - dt)

	# ---- holes age (in metres of running and in seconds) ----
	for o in objs:
		if o["t"] == "wall" and o["hole"] != null:
			var hh: Dictionary = o["hole"]
			hh["ran"] += dx
			hh["age"] += dt
			if not hh.get("locked", true) and hh["ran"] >= hh["ready_m"]:
				lock_hole(hh)
			if hh["open_m"] > 0.0 and not hh.get("snapped", false) and hh["ran"] >= hh["open_m"]:
				hh["snapped"] = true
				if holelog_n > 0:
					hole_log.append({"mat": o["mat"], "grade": hh.get("grade", "?"), "speed": speed,
						"throw_gap_m": float(o.get("log_throw_gap", -1.0)),
						"throw_to_enter": float(o.get("log_enter_t", -1.0)) - float(o.get("log_throw_t", 0.0)),
						"exit_to_snap": run_time - float(o.get("log_exit_t", run_time)) if o.has("log_exit_t") else -1.0,
						"snap_behind_m": px - (o["x"] + o["w"]), "passed": o["passed"], "open_m": hh["open_m"]})
				if absf(o["x"] - px) < 22.0:
					# Owner: the snap depends on WHERE you are when the hole closes:
					#   inside the wall   -> no snap sound (the crash sound comes right away)
					#   not there yet     -> a warning tick + the snap (you threw too early: it closed in front)
					#   just passed (<1.5 m behind you) -> the full slam (the thrill: you made it)
					#   passed long ago   -> a soft, low snap far behind you
					var mid: float = o["x"] + o["w"] * 0.5
					var b0h: float = float(o.get("base", 0.0))
					var front2 := px + Tuning.HITBOX_W
					var behind_m: float = px - (o["x"] + o["w"])
					var inside: bool = front2 > o["x"] and px < o["x"] + o["w"]
					if not inside and not o.get("snap_heard", false):
						if front2 <= o["x"]:
							play("hole_warn")          # it closed in front of you (thrown too early): you see it
							play("snap")
						for i in 16:
							var sgn := -1.0 if i % 2 == 0 else 1.0
							particles.append({"x": mid, "y": b0h + 0.7, "vx": sgn * randf_range(2.5, 6.0), "vy": randf_range(-0.5, 2.0),
								"t": 0.0, "life": 0.35 + randf() * 0.2, "col": Color(0.85, 0.55, 1.0)})
						add_fx("flash", o["x"], b0h, 0.1, {"w": o["w"]})

	collide()
	if state != "play":
		return

	# ---- tutorial end ----
	if tutorial and tut_done_t < 0.0 and px > tut_finish_x:
		tut_done_t = 0.0
		tutorial_done = true
		write_save()
		show_banner("YOU'RE READY!")

	# ---- clean up behind ----
	if not tutorial:
		var keep: Array = []
		for o in objs:
			if o["x"] + o["w"] > px - 20.0:
				keep.append(o)
		objs = keep


func bot_think() -> void:
	## D40 autopilot: plays like a human of the chosen skill. It aims at the same moments a
	## player should (take-off spots, `aim` seconds before a wall) with that skill's timing
	## error (sigma) and lateness. Same input path as a real player: pending jump / throw.
	var sk: Dictionary = Tuning.SKILLS[bot_skill]
	var sp := maxf(speed, 1.0)
	var front := px + Tuning.HITBOX_W
	for o in objs:
		var t: String = o["t"]
		var jumpy: bool = o.has("take") or t == "hurdle" or (t == "pit" and not o.get("drop", false))
		if not jumpy or o.get("bot_j", false):
			continue
		var take: float = o.get("take", o["x"] - Tuning.HITBOX_W - 0.25 * sp)
		if not o.has("bot_dj"):
			o["bot_dj"] = (sk["late"] + randfn(0.0, sk["sigma"])) * sp
		if px >= take + o["bot_dj"]:
			o["bot_j"] = true
			if on_ground and px < take + o["bot_dj"] + 2.0:
				pending.append("jump")
				bot_hold = not o.get("tap", false)
		break
	for o in objs:
		if o["t"] != "wall" or o["broken"] or o["hole"] != null or o["passed"] or wall_above_me(o):
			continue
		if not o.has("bot_dt"):
			o["bot_dt"] = sk["aim"] - sk["late"] - randfn(0.0, sk["sigma"])
		var ttc: float = (o["x"] - front) / sp
		if ttc <= o["bot_dt"] and ttc <= Tuning.THROW_RANGE / sp and recharge <= 0.0:
			pending.append("throw")
		break


var secsim_list: Array = []
var secsim_i := 0
var secsim_si := 0
var secsim_t := 0.0
var secsim_deaths := 0
var secsim_passes := 0
const SECSIM_SPEEDS := [8.0, 10.5, 13.0]
const SECSIM_S := 30.0


func secsim_on() -> bool:
	return not secsim_list.is_empty()


func secsim_passed() -> int:
	var n := 0
	for sp in sec_spans:
		if float(sp[1]) < px:
			n += 1
	return n


func secsim_next() -> void:
	if secsim_i >= secsim_list.size():
		print("SECSIM done")
		get_tree().quit()
		return
	var ps = load("res://sections/%s.tscn" % secsim_list[secsim_i])
	test_tpl = section_template(ps)
	test_speed = SECSIM_SPEEDS[secsim_si]
	secsim_t = 0.0
	secsim_deaths = 0
	secsim_passes = 0
	start_run()


func secsim_tick(dt: float) -> void:
	if state == "play":
		secsim_t += dt
	if secsim_t < SECSIM_S:
		return
	if state == "play":
		secsim_passes += secsim_passed()
	print("SECSIM %-34s skill %d  %4.1f m/s  passes %3d  deaths %3d" % [secsim_list[secsim_i], bot_skill, test_speed, secsim_passes, secsim_deaths])
	secsim_si += 1
	if secsim_si >= SECSIM_SPEEDS.size():
		secsim_si = 0
		secsim_i += 1
	secsim_next()


func start_batch() -> void:
	## D40 batch test: every skill tier plays Tuning.BATCH_RUNS runs at 4x speed (capped at 3,000 m).
	batch_on = true
	bot_on = true
	bot_skill = maxi(batch_only, 0)
	batch_results = {}
	batch_report = []
	Engine.time_scale = 4.0
	start_run()


func batch_record() -> void:
	var nm: String = Tuning.SKILLS[bot_skill]["name"]
	if not batch_results.has(nm):
		batch_results[nm] = []
	batch_results[nm].append(int(run_m()))
	if batch_results[nm].size() >= batch_runs:
		bot_skill += 1
	if bot_skill >= Tuning.SKILLS.size() or (batch_only >= 0 and bot_skill > batch_only):
		batch_on = false
		bot_on = false
		bot_skill = 2
		Engine.time_scale = 1.0
		batch_report = ["BATCH TEST (%d runs each, cap %d m, speed %s)" % [batch_runs, int(batch_cap), "game" if test_speed <= 0.0 else "%.1f" % test_speed]]
		for sk in Tuning.SKILLS:
			var arr: Array = batch_results.get(sk["name"], [])
			arr.sort()
			if arr.is_empty():
				continue
			var tot := 0
			for d in arr:
				tot += d
			batch_report.append("%-9s  median %5d m   avg %5d m   min %5d   max %5d" % [sk["name"], arr[arr.size() / 2], tot / arr.size(), arr[0], arr[-1]])
		for line in batch_report:
			print(line)
		if batch_quit:
			for sk in Tuning.SKILLS:
				print("%s runs: %s" % [sk["name"], str(batch_results.get(sk["name"], []))])
			get_tree().quit()
		state = "ready"
		reset_world()
		return
	start_run()


func update_gauntlet(dt: float) -> void:
	## step 6: every ~1,000 m: 15 s of hard pieces only, x3 points, a bonus if you live through it
	if gauntlet_t > 0.0:
		gauntlet_t -= dt
		if gauntlet_t <= 0.0:
			points += Tuning.GAUNTLET_BONUS
			if counting():
				prog.add("gauntlets")                                  # D132 badge
			popup(px, ry + 2.0, "GAUNTLET CLEARED  +%d" % Tuning.GAUNTLET_BONUS, Color(1.0, 0.75, 0.3), 40, true)
			play("streak_bonus" if sfx.has("streak_bonus") else "bullseye")
			haptic(Tuning.HAPTIC_BEST)
			next_gauntlet_m = run_m() + Tuning.GAUNTLET_EVERY_M + randf_range(-Tuning.GAUNTLET_JITTER_M, Tuning.GAUNTLET_JITTER_M)
	elif run_m() >= next_gauntlet_m:
		gauntlet_t = Tuning.GAUNTLET_S
		diff_plan.clear()
		show_banner("GAUNTLET!  x%d POINTS  -  SURVIVE %d s" % [Tuning.GAUNTLET_MULT, int(Tuning.GAUNTLET_S)])
		play("speed_up" if sfx.has("speed_up") else "whoosh")
		kick = Vector2(0, 5)


func update_breather(dt: float) -> void:
	if tutorial:
		dip_mul = 1.0
		return
	if breather_t < 0.0 and run_m() >= next_breather_m:
		breather_t = 0.0
		next_breather_m += Tuning.BREATHER_EVERY_M
	if breather_t >= 0.0:
		breather_t += dt
		var d := Tuning.BREATHER_DIP
		var a := Tuning.BREATHER_DOWN_S
		var b := a + Tuning.BREATHER_HOLD_S
		var c := b + Tuning.BREATHER_UP_S
		var f := 0.0
		if breather_t < a:
			f = breather_t / a
		elif breather_t < b:
			f = 1.0
		elif breather_t < c:
			f = 1.0 - (breather_t - b) / Tuning.BREATHER_UP_S
		else:
			breather_t = -1.0
		f = f * f * (3.0 - 2.0 * f)
		dip_mul = 1.0 - d * f


func over_pit() -> bool:
	## the whole hitbox is over gaps (gaps that touch count as one)
	var cover := px
	var grew := true
	while grew:
		grew = false
		for o in objs:
			if o["t"] == "pit" and o["x"] <= cover + 0.001 and o["x"] + o["w"] > cover:
				cover = o["x"] + o["w"]
				grew = true
		if cover >= px + Tuning.HITBOX_W:
			return true
	return false


func over_water() -> bool:
	var cx := px + Tuning.HITBOX_W * 0.5
	for o in objs:
		if o["t"] == "pit" and o.get("water", false) and cx >= o["x"] and cx <= o["x"] + o["w"]:
			return true
	return false


func runner_physics(dt: float) -> void:
	# D68: a spring pad under your feet fires first (a jump pressed on it is used up by it)
	if on_ground:
		for sp in objs:
			if sp["t"] == "spring" and absf(ry - float(sp["y"])) < 0.02 and px + Tuning.HITBOX_W > sp["x"] + 0.1 and px < sp["x"] + sp["w"] - 0.1:
				vy = Tuning.SPRING_V
				on_ground = false
				spring_air = true
				if counting():
					prog.add("springs")
				coyote = 0.0
				jbuffer = 0.0
				squash = -0.3
				sp["push"] = 0.25
				play("spring" if sfx.has("spring") else "jump", 1.0 if sfx.has("spring") else 0.7)
				haptic(Tuning.HAPTIC_POWER)
				pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W * 0.5, ry, Color(0.5, 1.0, 0.7), )
				break
	if jbuffer > 0.0:
		jbuffer -= dt
	if on_ground:
		coyote = Tuning.COYOTE
	else:
		coyote -= dt
	if jbuffer > 0.0 and coyote > 0.0:
		vy = Tuning.JUMP_V
		on_ground = false
		spring_air = false
		coyote = 0.0
		jbuffer = 0.0
		rise_t = 0.0
		jump_released = false
		squash = -0.22
		play("jump")
		haptic(Tuning.HAPTIC_JUMP)
	var prev_ry := ry
	if not on_ground:
		var gk := 1.0 - float(Tuning.stage_at(run_m()).get("air_assist", Tuning.AIR_ASSIST)) if near_holed_wall() else 1.0
		if vy > 0.0:
			rise_t += dt
			# light gravity while held; letting go switches to the heavier one for the
			# rest of the rise (rounded stop). Tap = 0.86 m, full hold = 1.56 m.
			if not jump_held() and not spring_air:
				jump_released = true
			vy -= (Tuning.G_RELEASE if jump_released and not spring_air else Tuning.G_HOLD) * gk * dt
		else:
			vy -= Tuning.G_FALL * gk * dt
		vy = maxf(vy, -Tuning.MAX_FALL)
		ry += vy * dt
	# walked off the end of a block you were standing on
	if on_ground and absf(ry) > 0.001 and not standing_on_block() and absf(ry - hole_floor()) > 0.01:
		on_ground = false
	# landing on top of a block (one-way; forgiving near its edges and near the top of a jump)
	# (blocks can be under the ground too, inside a gap)
	# D82: the bottom of a hole you are inside is ground (a hole made in the air too)
	if not on_ground and vy <= Tuning.LAND_SNAP_VY:
		var hf := hole_floor()
		if hf > -INF and ((prev_ry >= hf - 0.02 and ry <= hf) or (ry < hf and ry >= hf - float(Tuning.stage_at(run_m()).get("step_up", Tuning.LAND_SNAP_UP)))):
			land(hf)
	if not on_ground and vy <= Tuning.LAND_SNAP_VY:
		var top := block_landing(prev_ry)
		if top > -INF:
			land(top)
	if on_ground:
		for cb in objs:
			if cb["t"] == "block" and cb.get("crumble", false) and not cb.has("crumble_t") and over_block(cb) and absf(ry - cb["y1"]) < 0.01:
				cb["crumble_t"] = Tuning.CRUMBLE_S
				play("crumble")
				if counting():
					prog.add("crumbles")
				play("fizz", 0.6)
	var supported := not over_pit()
	if on_ground and absf(ry) <= 0.001 and not supported and not standing_on_block():
		on_ground = false              # (D154: a platform at land height over the sea still holds you)
	if not on_ground and vy <= 0.0 and ry <= 0.0 and prev_ry >= -0.02 and ry > -0.3 and supported:
		land(0.0)
	# below the ground and running into the far side of a gap: the cliff
	if not on_ground and ry < -0.001 and supported:
		if ry >= -Tuning.LAND_SNAP_UP and vy <= Tuning.LAND_SNAP_VY:
			land(0.0)                  # feet just under the edge: forgiving pop up onto it
		else:
			if rescue_t > 0.0:
				land(0.0)                  # shield rescue: pop up onto the edge
			else:
				die("HIT THE EDGE", null)
			return
	if rescue_t > 0.0 and not on_ground and vy < 0.0 and ry < -0.6 and over_pit() and not over_water():
		shield_bounce()                    # D74: bounce out of a gap early enough to clear it
	if not on_ground and ry < Tuning.SPLASH_Y and over_water():
		if rescue_t > 0.0:
			shield_bounce()
			return
		die("SPLASH!", null)
		return
	if ry < Tuning.FALL_DEATH_Y:
		if rescue_t > 0.0:
			shield_bounce()
			return
		die("FELL!", null)


func hole_floor() -> float:
	## D82: the floor of the open hole the runner is inside (-INF if none)
	var best := -INF
	for o in objs:
		if o["t"] != "wall" or o["hole"] == null or o["broken"] or not o["hole"].get("locked", true):
			continue
		if px + Tuning.HITBOX_W > o["x"] and px < o["x"] + o["w"]:
			var band := hole_band(o["hole"])
			if band.y > band.x:
				best = maxf(best, band.x)
	return best


func near_holed_wall() -> bool:
	## D57: in the air near (or inside) a wall you have already holed -> gravity a little lighter
	var front := px + Tuning.HITBOX_W
	for o in objs:
		if o["t"] != "wall" or o["hole"] == null or o["passed"] or o["broken"]:
			continue
		if o["x"] - front <= Tuning.AIR_ASSIST_M and o["x"] + o["w"] > px:
			return true
	return false


func land(top: float) -> void:
	if vy < -4.0:
		squash = clampf(-vy / 40.0, 0.1, 0.3)
		burst(px + Tuning.HITBOX_W * 0.5, top + 0.05, Color(0.8, 0.7, 0.6, 0.8), 6, 2.0)
		play("land")
	ry = top
	vy = 0.0
	on_ground = true
	spring_air = false
	bot_hold = false


func over_block(o: Dictionary) -> bool:
	## horizontally over a block's top, with the landing grace on both sides
	var g := Tuning.LAND_GRACE_X
	return px + Tuning.HITBOX_W + g > o["x"] and px - g < o["x"] + o["w"]


func standing_on_block() -> bool:
	for o in objs:
		if o["t"] == "block" and not o.get("gone", false) and over_block(o) and absf(ry - o["y1"]) < 0.01:
			return true
	return false


func block_landing(prev_y: float) -> float:
	## top of the block the runner lands on this tick, or -1:
	##   coming down through its top, or (forgiving) feet just below the top near the jump's peak
	var best := -INF
	for o in objs:
		if o["t"] != "block" or o.get("gone", false) or not over_block(o):
			continue
		var top: float = o["y1"]
		var crossing: bool = vy <= 0.0 and prev_y >= top - 0.02 and ry <= top
		var pop: bool = ry < top and ry >= top - Tuning.LAND_SNAP_UP
		if (crossing or pop) and top > best:
			best = top
	return best


func reward_sound(q: Dictionary) -> void:
	## D132: each badge tier has its own sound (game/sound/sfx/badge_*.wav); challenges use the common one
	var k: String = String(q.get("kind", ""))
	if k == "info":
		return
	var tier: String = String(q.get("tier", "common"))
	var snd: String = {"common": "badge_common", "rare": "badge_rare", "epic": "badge_epic",
		"legendary": "badge_legend", "funny": "badge_funny"}.get(tier, "badge_common")
	if snd_test and sfx.has("badge_pop") and tier != "common" and sfx.has(snd):
		play("badge_pop", 1.0, -3.0)         # D163: a surprise badge: sucked into a hole, silence, POP (as the badge lands)
		later.append([0.44, snd, 1.0, -7.0])
	elif sfx.has(snd):
		play(snd, 1.0, -3.0)
	else:
		play("unlock" if sfx.has("unlock") else "bullseye")
	haptic(Tuning.HAPTIC_BEST)


func counting() -> bool:
	## D99: only real runs count for badges and challenges
	return not tutorial and not batch_on and test_tpl.is_empty()


func draw_run_tip(size: Vector2) -> void:
	## D136 owner: a small gold tip in the middle of the screen (fades in and out, ~3.5 s), and the
	## "GAPSTER BONUS" chip at the top for 2.5 s when a run starts
	if tip_t >= 0.0 and not tutorial and state == "play" and msg_t <= 0.0 and banner_t <= 0.0 and not orb_revealing():
		# D148 owner: premium: a dark glass pill with a thin gold edge and a small star, sliding in near the
		# top (not over the action), 2 s
		var a := clampf(minf(tip_t / 0.25, (Tuning.TIP_S - tip_t) / 0.5), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - clampf(tip_t / 0.3, 0.0, 1.0), 3.0)
		var fs := 18
		var tw := font.get_string_size(tip_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pw := tw + 64.0
		var ph := 40.0
		var pc := Vector2(size.x * 0.5, size.y * 0.27 - 10.0 * (1.0 - e))
		var pr := Rect2(pc - Vector2(pw, ph) * 0.5, Vector2(pw, ph))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.03, 0.12, 0.72 * a)
		sb.border_color = Color(1.0, 0.84, 0.42, 0.75 * a)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(20)
		sb.shadow_color = Color(0, 0, 0, 0.35 * a)
		sb.shadow_size = 8
		draw_style_box(sb, pr)
		var sc2 := Vector2(pr.position.x + 22.0, pc.y)
		var star := PackedVector2Array()
		for i in 10:
			var rr := 7.0 if i % 2 == 0 else 3.0
			var an := -PI / 2.0 + i * PI / 5.0
			star.append(sc2 + Vector2(cos(an), sin(an)) * rr)
		draw_colored_polygon(star, Color(1.0, 0.84, 0.42, a))
		draw_string(font, Vector2(pr.position.x + 38.0, pc.y + fs * 0.35), tip_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.96, 0.88, a))
	if form_chip_t >= 0.0 and state == "play":
		var a2 := clampf(minf(form_chip_t / 0.25, (2.5 - form_chip_t) / 0.5), 0.0, 1.0)
		var r := Rect2(size.x * 0.5 - 150, 104, 300, 46)
		draw_style_box(sbox_gold(a2), r)
		var nm: String = String(Tuning.FORMS[gappi_form()]["name"])
		text(nm + " BONUS", r.get_center() + Vector2(0, -7), 20, Color(1.0, 0.84, 0.42, a2))
		for i in form_bonus_cells():
			var cr := Rect2(r.get_center().x - 60 + i * 24, r.get_center().y + 7, 20, 10)
			draw_rect(cr, Color(1.0, 0.8, 0.35, a2))
		text_l("power-ups last longer", Vector2(r.get_center().x - 60 + form_bonus_cells() * 24 + 4, r.get_center().y + 12), 13, Color(1.0, 0.92, 0.75, a2))


func sbox_gold(a: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.1, 0.03, 0.9 * a)
	sb.border_color = Color(1.0, 0.84, 0.42, a)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(23)
	return sb


func form_bonus_cells() -> int:
	## D136: the evolution advantage: extra seconds (gold cells) on the timed power-ups
	return int(Tuning.FORM_BONUS_CELLS.get(gappi_form(), 0))


func perk() -> Dictionary:
	## D161 owner: the perks of the skin being worn ({} = none)
	return Tuning.SKIN_PERKS.get(current_skin(), {})


func form_val(table: Dictionary, dflt: float) -> float:
	## D161: Gaplord's powers (and any later form): the value for the form being played
	return float(table.get(gappi_form(), dflt))


func perk_run_start() -> void:
	## D161: skins that start every run with a power-up already on
	var pk := perk()
	if pk.has("start_auto_s"):
		power_t["auto"] = maxf(float(power_t.get("auto", 0.0)), float(pk["start_auto_s"]))
	if pk.has("start_magnet_s"):
		power_t["magnet"] = maxf(float(power_t.get("magnet", 0.0)), float(pk["start_magnet_s"]))


func mark_lucky(from_i: int) -> void:
	## D161 Gold skin: every 10th coin of the run is a lucky coin (bigger, worth x5)
	var every := int(perk().get("lucky_every", 0))
	if every <= 0:
		return
	for i in range(from_i, objs.size()):
		var c: Dictionary = objs[i]
		if c["t"] != "coin":
			continue
		perk_coin_n += 1
		if perk_coin_n % every == 0:
			c["lucky"] = true


func bonus_cells() -> int:
	## gold cells on the timed power-ups: the evolution bonus (D136) + the 1,500 m gift (D154)
	return form_bonus_cells() + (Tuning.CLUB_GIFT_CELLS if club_gift else 0)


func power_time(k: String) -> float:
	## D98: how long a power-up lasts, with the store upgrade level (+ the evolution bonus, D136)
	if k in ["magnet", "double", "auto"]:
		var cells := float(clampi(int(upgrades.get(k, 0)), 0, Tuning.UPGRADE_CELLS))
		var bought := Tuning.UPGRADE_BASE_S + cells
		if k == "auto":                     # D136: Auto Hole is strong: its 12 cells reach 14 s, not 19 s
			bought = Tuning.UPGRADE_BASE_S + cells * (Tuning.AUTO_MAX_S - Tuning.UPGRADE_BASE_S) / float(Tuning.UPGRADE_CELLS)
		return (bought + float(bonus_cells())) * float(perk().get("time_mult", {}).get(k, 1.0))   # D161 skin perks
	return float(Tuning.POWERS[k]["time"])


func activate_power(k: String) -> void:
	var col: Color = Tuning.POWERS[k]["color"]
	haptic(Tuning.HAPTIC_POWER)
	if k == "shield":
		shield_on = true
		shield_held = false
	else:
		power_t[k] = power_time(k)
	pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W * 0.5, ry + 0.5, col, 18, 4.0))
	play("shield_on" if k == "shield" and sfx.has("shield_on") else ("power_up" if sfx.has("power_up") else "bullseye"), 1.0 if sfx.has("power_up") else 1.3)


# ---------------- the magic hole ----------------
func wall_above_me(o: Dictionary) -> bool:
	## a wall standing on a brick, entirely above the runner's head: not my wall to hole
	return float(o.get("base", 0.0)) > ry + Tuning.HITBOX_H


func find_target() -> Dictionary:
	## The nearest wall ahead (not yet passed) without a hole, if it is in range; else {}.
	## D65: one hole at a time. D149 owner: a wall that already has its hole no longer blocks the next one
	## (walls side by side: snap, snap, no delay).
	var front := px + Tuning.HITBOX_W
	for o: Dictionary in objs:
		if o["t"] != "wall" or o["broken"] or o["passed"]:
			continue
		if o["x"] + o["w"] <= px or wall_above_me(o):
			continue
		if o["hole"] != null:
			continue                     # D149 owner: this wall already has its hole: the next wall can be snapped
			                             # right away (one by one, no waiting: walls side by side work)
		if o["hole"] != null or not wall_landed(o):
			return {}
		if o["x"] - front <= Tuning.THROW_RANGE:
			return o
		return {}
	return {}


func coin_hidden(c: Dictionary) -> bool:
	## D71: coins inside a wall are hidden in it: you only see them through the hole you make
	for w in objs:
		if w["t"] != "wall" or w["broken"]:
			continue
		if c["x"] < w["x"] or c["x"] > w["x"] + w["w"]:
			continue
		var b0 := float(w.get("base", 0.0)) + float(w.get("drop_y", 0.0))
		if c["y"] < b0 or c["y"] > Tuning.WALL_H:
			continue
		if w["hole"] == null or not w["hole"].get("locked", true):
			return true
		var band := hole_band(w["hole"])
		return c["y"] < band.x or c["y"] > band.y
	return false


func near_wall(x: float, from_i: int) -> bool:
	for i in range(maxi(from_i - 40, 0), objs.size()):
		var w: Dictionary = objs[i]
		if w["t"] == "wall" and x > float(w["x"]) - 0.4 and x < float(w["x"]) + float(w["w"]) + WALL_DEPTH_M + 1.0:
			return true
	return false


func maybe_power(from_i: int, m: float, sec_name: String) -> void:
	## D75: turn one coin of the piece just placed into a power-up, when one is due (or out of mercy)
	var need: int = Tuning.MERCY_DEATHS[0] + (absi(sec_name.hash()) % (Tuning.MERCY_DEATHS[1] - Tuning.MERCY_DEATHS[0] + 1))
	var mercy: bool = sec_name != "" and test_tpl.is_empty() and int(section_deaths.get(sec_name, 0)) >= need and best_m < Tuning.MERCY_BEST_M
	if not mercy and m < next_power_m:
		return
	if not mercy and absf(m - last_orb_m) < Tuning.ORB_POWER_GAP_M:
		return                           # D150: not right next to an orb (the next piece gets it)
	var spots: Array = []
	var best: Array = []
	for i in range(from_i, objs.size()):
		var c: Dictionary = objs[i]
		if c["t"] == "coin" and not coin_hidden(c):
			spots.append(c)
			if c.get("pspot", false):
				best.append(c)
	if best.size() > 0:
		spots = best
	# D164 owner: a power-up never sits in or right at a wall (you could not see it there): at least 1 m after its exit
	var clear := spots.filter(func(c): return not near_wall(float(c["x"]), from_i))
	if not clear.is_empty() or not mercy:
		spots = clear
	if spots.is_empty():
		return                           # no spot here: the next piece gets it
	var c2: Dictionary = spots[rng.randi() % spots.size()]
	var kind := "shield"
	if mercy:
		section_deaths[sec_name] = 0
	else:
		var keys: Array = power_keys(m)
		kind = keys[rng.randi() % keys.size()]
		if m >= Tuning.HARD_FROM_M and rng.randf() < Tuning.HARD_SHIELD_P:
			kind = "shield"
		if rng.randf() < Tuning.SHIELD_MORE_PER_CELL * int(upgrades.get("shield", 0)):
			kind = "shield"                  # D104: a little more often with the upgrade (+1% per cell)
		if perk_powers < int(perk().get("first_shields", 0)):
			kind = "shield"                  # D161 Snow: Ice Save
	perk_powers += 1

	c2["t"] = "power"
	c2["k"] = kind
	c2["taken"] = false
	last_power_m = m
	if m >= Tuning.HARD_FROM_M:
		next_power_m = m + Tuning.HARD_POWER_M * float(perk().get("power_often", 1.0))   # D161 Berry
	else:
		next_power_m = m + float(Tuning.POWER_SPACING[rng.randi() % Tuning.POWER_SPACING.size()]) * float(perk().get("power_often", 1.0))   # D161 Berry


func section_here() -> String:
	## the hand-made section the runner is in (dev line), or "-"
	for sp in sec_spans:
		if px >= float(sp[0]) and px <= float(sp[1]):
			return str(sp[2])
	return "-"


func note_death() -> void:
	## D75: count a death in the section you were in
	for sp in sec_spans:
		if px >= float(sp[0]) and px <= float(sp[1]):
			section_deaths[sp[2]] = int(section_deaths.get(sp[2], 0)) + 1
			return


func power_keys(m: float) -> Array:
	## D66: power-ups unlocked at this distance (auto-hole only from 1,000 m)
	var out: Array = []
	for k in Tuning.POWERS:
		var from_m := float(Tuning.POWERS[k].get("from_m", 0.0))
		if runs_done > 0 and Tuning.POWERS[k].has("from_m_later"):
			from_m = float(Tuning.POWERS[k]["from_m_later"])
		if m >= from_m:
			out.append(k)
	return out


func wall_landed(o: Dictionary) -> bool:
	## a drop wall can only be holed once it has slammed down
	return float(o.get("drop_y", 0.0)) <= 0.0


func do_throw() -> void:
	var o: Dictionary = find_target()
	if o.is_empty():
		play("fizz")
		pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W + 0.4, ry + Tuning.HITBOX_H * 0.5)
		return
	var st: Dictionary = Tuning.stage_at(run_m())
	var front := px + Tuning.HITBOX_W
	var sp := maxf(speed, 1.0)     # speed starts at 0 when a run begins
	var ttc := maxf(o["x"] - front, 0.0) / sp
	last_ttc = ttc
	var grade := "early"
	var saved := false                 # D58: a hair too late still opens just in time
	if ttc < Tuning.HOLE_OPEN_S:
		grade = "late"
		saved = ttc >= Tuning.HOLE_OPEN_S - float(st.get("late_grace", Tuning.LATE_GRACE_S))
	elif ttc <= st["perfect"]:
		grade = "perfect"
	elif ttc <= st["good"]:
		grade = "good"
	last_grade = grade

	# D44 rule B: the hole appears now; its height is taken when the ripple finishes (lock_hole)
	var om: float = o["open_m"]
	if om > 0.0 and Tuning.HOLE_FLOOR_S.has(String(o.get("mat", ""))):
		# D154 owner: speed, stage and wall type all cut the hole time; together they went down to ~0.05 s.
		# Floor: a throw this many seconds before the wall still gets you through (crush + the wall's width)
		var thick: float = float(o["w"]) + WALL_DEPTH_M + Tuning.HITBOX_W
		var crush: float = Tuning.SNAP_SHRINK_S * sp * (Tuning.HITBOX_H / Tuning.HOLE_H)
		om = maxf(om, (float(Tuning.HOLE_FLOOR_S[o["mat"]]) + Tuning.HOLE_OPEN_S) * sp + thick + crush)
	if om > 0.0 and assist > 0.0:
		om *= 1.0 + Tuning.ASSIST_OPEN * assist       # step 1b: holes stay open longer for strugglers
	if om > 0.0:
		om += form_val(Tuning.FORM_HOLE_EXTRA_S, 0.0) * sp   # D161 Gaplord: GAP SENSE (+0.3 s open)
	var hole := {"ran": 0.0, "age": 0.0, "open_m": om,
		"shrink_m": Tuning.SNAP_SHRINK_S * sp,
		"ready_m": maxf(ttc * sp - 0.01, 0.0) if saved else Tuning.HOLE_OPEN_S * sp,
		"locked": false, "air": false, "floor": true, "core_b": 0.0, "core_t": Tuning.HOLE_H,
		"margin": st["air_margin"] * Tuning.AIR_GRADE_ROOM[grade],   # D39: better timing = bigger hole
		"floor_snap": st["floor_snap"], "margin_shrink_s": 0.0, "grade": grade,
		"base": float(o.get("base", 0.0))}
	o["hole"] = hole
	if holelog_n > 0:
		o["log_throw_t"] = run_time
		o["log_throw_gap"] = o["x"] - front
	if o["mat"] != "glass" and hole["ready_m"] <= 0.0:
		lock_hole(hole)

	var hy: float = ry + Tuning.HITBOX_H * 0.5
	belly_t = 0.25                                       # the hole comes out of the belly galaxy
	if grade != "perfect":
		haptic(Tuning.HAPTIC_THROW)
	burst(o["x"], hy, Color(0.75, 0.4, 1.0), 12, 3.0)   # hole opens with a purple ripple
	if o["mat"] == "glass":
		burst(o["x"], hy, Color(0.7, 0.9, 1.0), 6, 2.0)     # a clean cut, not a blast
		if voice_on and sfx.has("glass_open"):
			play("glass_open", 1.0, -9.0)
		else:
			play("fizz", 1.6)

	var py: float = hy + 1.3
	var mult := Tuning.FEVER_POINTS if (fever_t > 0.0 or power_t.has("double")) else 1   # double = score x2
	if revenge and run_m() < REVENGE_M:
		mult *= 2                                                         # step 5: revenge run
	if gauntlet_t > 0.0:
		mult *= Tuning.GAUNTLET_MULT                                      # step 6
	if grade == "perfect":
		item_streak += 1
		if item_streak >= Tuning.ITEM_STREAK:
			item_streak = 0
			gain_items(1, "%d PERFECT IN A ROW" % Tuning.ITEM_STREAK)
	else:
		item_streak = 0
	if grade == "perfect":
		perfect_streak += 1
		run_best_chain = maxi(run_best_chain, perfect_streak)
		if counting():
			prog.add("perfects")
			prog.best("best_chain", perfect_streak)
		if perfect_streak >= Tuning.FEVER_STREAK and fever_t <= 0.0:
			fever_t = Tuning.FEVER_TIME
			if show_debug:
				show_banner("STREAK BONUS x2")
			play("streak_bonus" if sfx.has("streak_bonus") else "bullseye", 1.0 if sfx.has("streak_bonus") else 0.8)
	elif grade != "good":
		perfect_streak = 0
	match grade:
		"early":
			bad_throws += 1
			od_perfects = 0
			points += 1 * mult
			if not combo_guard():
				combo_break()
				combo = 1
			if show_debug:
				popup(o["x"], py, "EARLY", Color(0.75, 0.8, 0.9))
			play("throw")
		"good":
			points += 2 * mult
			if show_debug:
				popup(o["x"], py, "GOOD", Color(0.5, 0.9, 1.0))
			play("good")
		"perfect":
			points += 5 * combo * mult
			# step 2: the Perfect pops right at Gappi, big, with a gold ring and a tiny buzz
			popup(px + Tuning.HITBOX_W * 0.5 + 0.3, ry + 1.9, "PERFECT x%d" % combo if combo > 1 else "PERFECT", Color(1.0, 0.85, 0.2), 38, true)
			if perfect_streak > 0 and perfect_streak % Tuning.PERFECT_SPARKLE_EVERY == 0:
				sparkle(px + Tuning.HITBOX_W * 0.5, ry + 0.9, 0.25, Tuning.PERFECT_SPARKLE_S)   # D159 owner: only at 10, 20... in a row, shorter
				celebrate(Tuning.PERFECT_ORBIT_S)
			haptic(Tuning.HAPTIC_PERFECT)
			if sfx.has("perfect_5"):
				play("perfect_%d" % clampi(combo, 1, 5), 1.0 + 0.03 * maxf(combo - 5, 0))   # step 3: 5 rising Perfect sounds
			else:
				play("perfect", pow(2.0, float(mini(combo - 1, 5)) * 2.0 / 12.0))   # one step higher per combo
			if combo >= 5:
				od_perfects += 1                                       # D132: holding overdrive
				if od_perfects >= 20 and counting():
					prog.flag("overdrive_hold")
			if o.get("gold", false):
				if counting():
					prog.add("gold_perfects")                          # D132 badge
				# A9: GOLD SNAP: the riskier wall pays big for a Perfect
				coins_run += Tuning.GOLD_WALL_COINS
				points += 5 * combo * mult * (Tuning.GOLD_WALL_POINTS - 1)
				popup(px + Tuning.HITBOX_W * 0.5 + 0.3, ry + 2.5, "GOLD SNAP!  +%d" % Tuning.GOLD_WALL_COINS, Color(1.0, 0.78, 0.25), 40, true)
				play("streak_bonus" if sfx.has("streak_bonus") else "bullseye", 1.2)
				haptic(Tuning.HAPTIC_CLOSE)
			if orb_on("goldrush"):
				coins_run += Tuning.ORB_GOLD_PERFECT_COINS              # D149: GOLD RUSH: every Perfect pays
				popup(px + Tuning.HITBOX_W * 0.5 + 0.3, ry + 2.6, "+%d" % Tuning.ORB_GOLD_PERFECT_COINS, Color(1.0, 0.82, 0.3), 30, true)
			coins_run += int(perk().get("perfect_coin", 0))            # D161 Peach
			combo = mini(combo + 1, st["max_combo"])
			combo_t = run_time
			flash_t = 0.12
		"late":
			bad_throws += 1
			od_perfects = 0
			if not combo_guard():
				combo_break()
				combo = 1
			if show_debug:
				popup(o["x"], py, "JUST IN TIME" if saved else "TOO LATE", Color(1, 0.6, 0.3) if saved else Color(1, 0.4, 0.4))
			play("throw")
	freeze = Tuning.FREEZE_PERFECT if grade == "perfect" else Tuning.FREEZE_THROW

	# recharge, linked to speed and to the next wall
	var rech := Tuning.RECHARGE_M / sp
	var next_x := INF
	for w in objs:
		if w["t"] == "wall" and not is_same(w, o) and w["x"] > o["x"]:
			next_x = minf(next_x, w["x"])
	if next_x < INF:
		rech = minf(rech, Tuning.RECHARGE_MAX_FRAC * (next_x - front) / sp)
	recharge = maxf(rech, Tuning.RECHARGE_MIN)
	recharge_total = recharge


func lock_hole(h: Dictionary) -> void:
	## D44: the black fills in now, at the runner's height at this moment.
	##   on the ground / very low  -> normal floor hole (0 .. 1.4 m)
	##   feet <= stage floor_snap  -> floor-anchored: from the floor up to head + room (protection)
	##   higher                    -> air hole: body +- room
	h["locked"] = true
	var base: float = h.get("base", 0.0)          # the wall's foot (0 = ground, or a brick top)
	var rel := ry - base
	if rel <= Tuning.AIR_HOLE_MIN_Y:
		# a normal hole from the wall's foot
		h["air"] = false
		h["floor"] = true
		h["core_b"] = base
		h["core_t"] = base + (Tuning.HOLE_H if on_ground else maxf(Tuning.HOLE_H, rel + Tuning.HITBOX_H + h["margin"]))
		return
	h["air"] = true
	h["core_b"] = ry
	h["core_t"] = ry + Tuning.HITBOX_H
	h["floor"] = (not on_ground) and rel <= h["floor_snap"]   # low in the air: reaches the wall's foot


func hole_band(h: Dictionary) -> Vector2:
	## Current open band (bottom, top) in metres. (0,0) = closed.
	var k := 1.0                                  # glass holes (open_m < 0) never close
	if h["open_m"] >= 0.0:
		var left: float = h["open_m"] - h["ran"]
		if left <= 0.0:
			return Vector2.ZERO
		k = clampf(left / h["shrink_m"], 0.0, 1.0)
	var b0: float = h.get("base", 0.0)
	if not h["air"]:
		# bottom stays on the wall's foot, top comes down
		return Vector2(b0, b0 + (h["core_t"] - b0) * k)
	if h.get("floor", false):
		return Vector2(b0, b0 + (h["core_t"] + h["margin"] - b0) * k)   # protection: reaches the wall's foot
	var m: float = h["margin"]
	if h["margin_shrink_s"] > 0.0:
		m *= clampf(1.0 - h["age"] / h["margin_shrink_s"], 0.0, 1.0)
	var b := maxf(h["core_b"] - m, b0)
	var t: float = h["core_t"] + m
	var c := (b + t) * 0.5
	var half := (t - b) * 0.5 * k
	return Vector2(c - half, c + half)


func hole_is_shrinking(h: Dictionary) -> bool:
	if h["open_m"] < 0.0:
		return false
	if h["open_m"] - h["ran"] < h["shrink_m"]:
		return true
	return h["air"] and h["margin_shrink_s"] > 0.0 and h["age"] < h["margin_shrink_s"] + 0.05


# ---------------- collisions ----------------
func collide() -> void:
	var x0 := px
	var x1 := px + Tuning.HITBOX_W
	var y0 := ry
	var y1 := ry + Tuning.HITBOX_H
	for o in objs:
		var t: String = o["t"]
		if t == "wall":
			if o["broken"] or o["passed"]:
				continue
			var wb: float = float(o.get("base", 0.0)) + float(o.get("drop_y", 0.0))
			if x1 > o["x"] and x0 < o["x"] + o["w"] and y1 > wb and y0 < Tuning.WALL_H + float(o.get("drop_y", 0.0)):
				var h = o["hole"]
				if h == null:
					die(Tuning.WALLS[o["mat"]]["death"] if o["mat"] == "glass" else "BONK - no hole", o)
					return
				if h["ran"] < h["ready_m"]:
					die("TOO LATE! BONK", o)
					return
				var band := hole_band(h)
				if y0 >= band.x - 0.001 and y1 <= band.y + 0.001:
					if holelog_n > 0 and not o.has("log_enter_t"):
						o["log_enter_t"] = run_time
					o["inside"] = true
					continue
				# D82: feet a little below the hole's floor while not rising: step up onto it
				if y0 < band.x and y0 >= band.x - float(Tuning.stage_at(run_m()).get("step_up", Tuning.LAND_SNAP_UP)) and vy <= Tuning.LAND_SNAP_VY and band.x + Tuning.HITBOX_H <= band.y + 0.001:
					land(band.x)
					o["inside"] = true
					continue
				if h["air"]:
					last_fail = "air hole %.2f-%.2f m | you %.2f-%.2f m | %s throw" % [band.x, band.y, y0, y1, h.get("grade", "?")]
				else:
					last_fail = "hole %.2f-%.2f m | you %.2f-%.2f m" % [band.x, band.y, y0, y1]
				if o["inside"] and hole_is_shrinking(h):
					die("STUCK INSIDE THE WALL" if o["w"] > 1.0 else Tuning.WALLS[o["mat"]]["death"], o)
				elif y1 > band.y:
					die("HEAD HIT! Stay inside the hole", o)
				else:
					die("STUCK! Feet hit the hole edge", o)
				return
			elif x0 >= o["x"] + o["w"] and not o["passed"]:
				o["passed"] = true
				if holelog_n > 0 and o["hole"] != null:
					o["log_exit_t"] = run_time
				# owner (measured: the hole really closes 0.4-1.1 s later, Gappi 4-10 m past, off screen):
				# the SNAP sound plays the moment you come out of the wall; the late closing stays silent
				if o["hole"] != null and float(o["hole"]["open_m"]) > 0.0 and o["inside"]:
					play("snap")
					o["snap_heard"] = true
				if o["inside"] and o["hole"] != null:
					near_miss_check(o)
					var ph: Dictionary = o["hole"]
					if counting():
						prog.add("holes")
						if ph["air"]:
							prog.add("air_holes")
						if o["mat"] == "glass":
							prog.add("glass")
					if ph["air"]:
						if o.get("air", false):
							air_learned += 1
						if absf(ry - ph["core_b"]) < Tuning.BULLSEYE_M:
							points += Tuning.BULLSEYE_POINTS * (2 if power_t.has("double") else 1)
							play("bullseye")
							if show_debug:
								popup(o["x"], ry + 2.0, "BULLSEYE +%d" % Tuning.BULLSEYE_POINTS, Color(1.0, 0.5, 0.9))
		elif t == "hurdle":
			if o["passed"]:
				continue
			var hb: float = o.get("base", 0.0)
			if x1 > o["x"] and x0 < o["x"] + o["w"] and y0 < hb + Tuning.HURDLE_H and y1 > hb:
				die("TRIPPED!", o)
				return
			if x0 >= o["x"] + o["w"]:
				o["passed"] = true
				if tutorial:
					say("NICE!", Color(0.5, 1.0, 0.6))
		elif t == "block":
			# a step's side trips you if your feet are below its top (floating bricks are one-way)
			if o["solid"] and not o.get("gone", false) and x1 > o["x"] and x0 < o["x"] + o["w"] and y0 < o["y1"] - 0.05 and y1 > o["y0"]:
				die("TRIPPED ON A STEP", o)
				return
		elif t == "orb":
			if o["taken"]:
				continue
			var orr := Tuning.ORB_R
			if o["x"] > x0 - orr and o["x"] < x1 + orr and o["y"] > y0 - orr and o["y"] < y1 + orr:
				o["taken"] = true
				take_orb()
		elif t == "power":
			if o["taken"]:
				continue
			var pr := Tuning.POWER_R
			if o["x"] > x0 - pr and o["x"] < x1 + pr and o["y"] > y0 - pr and o["y"] < y1 + pr:
				o["taken"] = true
				run_used_power = true
				activate_power(o["k"])
		elif t == "coin":
			if o["taken"]:
				continue
			var cr := Tuning.COIN_R
			if o["x"] > x0 - cr and o["x"] < x1 + cr and o["y"] > y0 - cr and o["y"] < y1 + cr:
				o["taken"] = true
				var cv := 2 if (fever_t > 0.0 or power_t.get("double", 0.0) > 0.0) else 1
				if o.get("big", false):
					cv *= Tuning.GREED_COIN_VALUE                          # A9: greed coin
					var aid: int = int(o.get("arc", -1))
					if aid >= 0:
						greed_got[aid] = int(greed_got.get(aid, 0)) + 1
						if greed_got[aid] == int(greed_total.get(aid, 0)) and counting():
							prog.add("greed_arcs")                     # D132: the whole arc
				if orb_on("goldrush"):
					cv *= Tuning.ORB_GOLD_COIN_MULT                       # D149: GOLD RUSH
				if o.get("lucky", false):
					cv *= int(perk().get("lucky_value", 1))              # D161 Gold: Lucky Coin
					popup(o["x"], o["y"] + 0.5, "+%d" % cv, Color(1.0, 0.82, 0.3), 26, true)
				if run_m() < float(perk().get("coin_x2_m", 0.0)):
					cv *= 2                                               # D161 Cream: x2 coins early
				var cmul := float(perk().get("coin_mult", 1.0))
				if cmul != 1.0:                                           # D161 Gold: x1.5 coins (halves carried over)
					perk_coin_frac += cv * cmul
					cv = int(perk_coin_frac)
					perk_coin_frac -= cv
				coins_run += cv
				play("coin", (1.25 if o.get("big", false) else 1.0) + randf() * 0.08)
				pass   # D145 owner: no square particles around Gappi (was: burst(o["x"], o["y"], Color(1.0, 0.85, 0.2), 4, 1.5))


func near_miss_check(o: Dictionary) -> void:
	var h: Dictionary = o["hole"]
	if h["open_m"] < 0.0:
		return
	# metres left until the shrinking top would have reached the head
	var crush_at_m: float = h["open_m"] - h["shrink_m"] * (Tuning.HITBOX_H / Tuning.HOLE_H)
	var left_s: float = (crush_at_m - h["ran"]) / maxf(speed, 1.0)
	if left_s < Tuning.NEAR_MISS_S:
		slowmo_t = Tuning.NEAR_MISS_TIME
		if counting():
			prog.add("escapes")
		# step 2: CLOSE! for everyone: big punch near Gappi, bonus points, a buzz; 3 in a row = MADNESS
		close_chain += 1
		near_miss_n += 1
		last_close_t = run_time
		points += Tuning.NEAR_MISS_POINTS * (2 if power_t.has("double") else 1)
		var cx2 := px + Tuning.HITBOX_W * 0.5
		popup(cx2 + 0.4, ry + 2.1, "CLOSE!  +%d" % Tuning.NEAR_MISS_POINTS, Color(1.0, 0.45, 0.85), 44, true)
		sparkle(cx2, ry + 0.9, 0.3)
		haptic(Tuning.HAPTIC_CLOSE)
		if close_chain >= Tuning.CLOSE_CHAIN and fever_t <= 0.0 and not tutorial:
			close_chain = 0
			fever_t = Tuning.FEVER_TIME
			show_banner("MADNESS!  x2")
			madness_t = 10.0                                      # D144: the Madness music for 10 s
			if counting():
				prog.add("madness")                                    # D132 badge
			play("streak_bonus" if sfx.has("streak_bonus") else "bullseye", 1.0 if sfx.has("streak_bonus") else 0.7)
		play("whoosh")
		play("pass", 1.15)
	else:
		close_chain = 0
		if tutorial:
			say("NICE!", Color(0.5, 1.0, 0.6))


func draw_shield(v: Dictionary) -> void:
	## D74: a bubble around the runner while the shield is on; it flickers while it is saving you
	if state == "dead":
		return
	var on := shield_on or (invuln_t > 0.0 and fmod(Time.get_ticks_msec() / 80.0, 2.0) < 1.0)
	if not on:
		return
	var col: Color = Tuning.POWERS["shield"]["color"]
	# owner: a wider bubble, centred on Gappi's picture, with room around him
	var c := w2s(v, px + Tuning.HITBOX_W * 0.5 - 0.04, ry + 0.52)
	var r := 0.92 * float(v["ppm"]) * (1.0 + 0.03 * sin(Time.get_ticks_msec() / 160.0))
	r *= form_val(Tuning.FORM_SHIELD_SCALE, 1.0)          # D161 Gaplord: Royal Shield (wider)
	c += Vector2(-0.10, -0.12) * float(v["ppm"]) * (form_val(Tuning.FORM_SHIELD_SCALE, 1.0) - 1.0) / 0.22   # room for the ears behind
	if spr.has("shield"):
		# D78: the owner's portal shield, Gappi runs inside it
		var sm: Dictionary = spr_meta["sprites"]["shield"]
		var hh := r * 2.3
		var ww := hh * float(sm["w"]) / float(sm["h"])
		draw_texture_rect(spr["shield"], Rect2(c - Vector2(ww, hh) * 0.5, Vector2(ww, hh)), false, Color(1, 1, 1, form_val(Tuning.FORM_SHIELD_ALPHA, 0.8)))
		return
	draw_circle(c, r, Color(col.r, col.g, col.b, 0.12))
	draw_arc(c, r, 0.0, TAU, 48, Color(col.r, col.g, col.b, 0.8), 3.0)
	draw_arc(c, r * 0.8, -2.4, -1.6, 12, Color(1, 1, 1, 0.6), 3.0)    # shine


func shield_bounce() -> void:
	vy = Tuning.SHIELD_BOUNCE_V
	on_ground = false
	spring_air = true
	ry = maxf(ry, Tuning.WATER_Y + 0.05) if over_water() else ry
	pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W * 0.5, ry + 0.3, Tuning.POWERS["s)


func die(cause: String, o) -> void:
	if invuln_t > 0.0 and o != null:
		return
	if batch_on and state == "play" and not shield_on and OS.get_cmdline_user_args().has("--why"):
		# checking tool: --batch --why prints each crash: what, where, which land, speed, which section
		var sec_nm := "-"
		for sp in sec_spans:
			if px >= float(sp[0]) and px <= float(sp[1]):
				sec_nm = String(sp[2])
		print("CRASH skill=%s m=%d land=%s speed=%.1f cause=%s section=%s" % [Tuning.SKILLS[bot_skill]["name"], int(run_m()), Tuning.land_at(run_m()), speed, cause, sec_nm])
	if secsim_on() and state == "play":
		if OS.get_cmdline_user_args().has("--why"):
			print("  died: %s at %.1f m (section x %.1f)" % [cause, run_m(), px - float(sec_spans[-1][0]) if not sec_spans.is_empty() else 0.0])
		secsim_deaths += 1
		secsim_passes += secsim_passed()
	if not shield_on or tutorial:
		orb_clear()                      # D149: a crash ends the orb effect
	if shield_on and not tutorial:
		# D74: the shield takes the hit (any kind), once. Then speed drops and eases back.
		# D103 shield upgrade: cells 1-6 = a gentler save (less speed lost, a longer safe moment);
		# cells 7-12 = a chance the bubble holds for one more hit
		var sl := int(upgrades.get("shield", 0))
		var hold: float = Tuning.SHIELD_HOLD_PER_CELL * float(maxi(sl - 6, 0))
		if randf() >= hold or shield_held:
			shield_on = false
			shield_held = false
		else:
			shield_held = true
			say("SHIELD HELD!", Color(0.5, 1.0, 0.7))
		invuln_t = Tuning.SHIELD_INVULN_S + Tuning.SHIELD_SAFE_PER_CELL * float(mini(sl, 6))
		slow_t = Tuning.SHIELD_RECOVER_S * (1.0 - Tuning.SHIELD_GENTLE_PER_CELL * float(mini(sl, 6)))
		if counting():
			prog.add("shield_saves")
		if o != null:
			o["passed"] = true
			if o["t"] == "block":
				o["solid"] = false
		else:
			# a fall, the water or a cliff: bounce up and keep bouncing until you land
			rescue_t = Tuning.SHIELD_RESCUE_S
			invuln_t = Tuning.SHIELD_RESCUE_S
			shield_bounce()
		pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W * 0.5, ry + 0.5, Tuning.POWERS["s)
		play("shatter")
		haptic(Tuning.HAPTIC_SHIELD)
		kick = Vector2(-6.0, 2.0)
		show_banner("SHIELD SAVED YOU")
		return
	shake = Tuning.DEATH_SHAKE
	kick = Vector2(-12.0, 4.0)          # step 2: the camera jolts back, away from the hit
	pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W * 0.5, ry + 0.5, Color(1.0, 0.4, )
	later.clear()                      # no happy sound after a crash
	var ds := death_sound(cause)
	play("glass_break2" if ds == "glass_break" and voice_on and sfx.has("glass_break2") else ds, 1.0, -6.0 if ds == "fall" and (voice_on or Tuning.GAPPI_SOUNDS) else 0.0)   # D174: the game's fall steps back for Gappi's
	if ds == "fall":
		voice("fall", 0.02, -2.0)       # D174 (was -9: hidden under the game's fall sound)
	elif not tutorial:
		if ds != "splash":
			voice("hit", 0.07, -8.0)
		voice("dizzy", 0.40, -4.0)          # as he changes to the dizzy picture; done before the game-over line lands
	if tutorial and o != null:
		# rewind to the start of the failed piece's own segment
		if show_debug:
			say(cause, Color(1, 0.4, 0.4))
		if o["t"] == "wall":
			o["hole"] = null
			o["inside"] = false
			o["passed"] = false
		rewind_from = px
		# D63: back ~7 s before the failed piece; the pieces you already cleared are gone,
		# so only the one you failed comes again
		rewind_to = o["x"] - Tuning.TUT_REWIND_S * speed
		for q in objs.duplicate():
			if q.get("tut", false) and not is_same(q, o) and q["x"] < o["x"]:
				objs.erase(q)
		rewind_t = 0.0
		ry = 0.0
		vy = 0.0
		on_ground = true
		recharge = 0.0
		throw_waiting = false
		jbuffer = 0.0
		return
	death_cause = cause
	if counting():
		var cu := cause.to_upper()
		if cu.contains("BONK") or cu.contains("HEAD HIT") or cu.contains("SMASHED"):
			prog.add("bonks")
		elif cu.contains("CRUSH") or cu.contains("STUCK"):
			prog.add("crushes")
	daze_pick = ["dazed", "dazed_head", "dazed_flat", "dazed_flat"][randi() % 4]   # owner: falls asleep more often
	death_wall = o if (o != null and o["t"] == "wall") else {}
	nemesis_on_death()
	state = "dead"
	dead_t = 0.0
	new_best_run = false
	haptic(Tuning.HAPTIC_DEATH, Tuning.HAPTIC_AMP_DEATH)          # step 2: one short buzz (was 60 ms + 90 ms, and ignored the setting)
	var sc := score()
	if not tutorial and not batch_on and test_tpl.is_empty() and sc > best:
		best = sc
	if not tutorial and not batch_on and test_tpl.is_empty():
		var rm := run_m()
		go_line = pick_line(rm, cause)                 # step 5: uses the OLD best, so it runs first
		# D149: SO CLOSE: a crash just short of the record replays its last seconds before the card
		replay_gap = best_m - rm
		if replay_gap <= 0.0 or replay_gap > maxf(10.0, best_m * 0.08) or best_m < 100.0:
			replay_gap = 0.0
		replay_auto = (replay_gap > 0.0 and Tuning.REPLAY_AUTO) or OS.get_cmdline_user_args().has("--replaytest")
		var info: Array = []
		var cu6 := cause.to_upper()
		if cu6.contains("TOO LATE"):
			info.append("%.2f s late" % maxf(Tuning.HOLE_OPEN_S - last_ttc, 0.01))
		elif cu6.contains("CRUSH") or cu6.contains("STUCK"):
			info.append("the hole closed on you")
		if best_m > 0.0 and rm < best_m:
			info.append("%s m from your best" % _num_str(int(ceil(best_m - rm))))
		death_info = "  ·  ".join(info)
		death_marks.append({"m": rm, "pick": daze_pick})
		if death_marks.size() > 3:
			death_marks.pop_front()
		runs_since_best = 0 if rm > best_m else runs_since_best + 1
		recent_runs.append(rm)
		if recent_runs.size() > 20:
			recent_runs.pop_front()
		if rm > best_m and rm >= Tuning.ITEM_BEST_MIN_M:
			var big := best_m < Tuning.ITEM_BEST_MIN_M or rm - best_m > Tuning.ITEM_BEST_BIG_M
			gain_items(2 if big else 1, "NEW BEST")
		new_best_run = rm > best_m and best_m > 0.0
		if rm >= 1000.0 and not run_used_power:
			prog.flag("free_paws")
		if speed >= Tuning.SPEED_START + Tuning.SPEED_GAIN - 0.05:
			prog.flag("top_speed")
		prog.best("best_run_close", near_miss_n)                       # D132: Whisker Escape
		if rm >= 1000.0 and bad_throws == 0:
			prog.flag("clean_hands")
		coins_raw = coins_run
		var lucky := int(upgrades.get("coins", 0))
		if lucky > 0:
			coins_run += int(round((coins_run - run_ad_bonus) * Tuning.LUCKY_PER_LEVEL * lucky))   # D99 store: Lucky Coins
		coins_total += prog.end_run(rm, coins_run, rm > best_m, crystals_ever)
		if rm >= Tuning.CLUB_M and not club_gift:
			# D154 owner: the surprise (once): first card after this run
			club_gift = true
			prog.queue.push_front({"kind": "club", "art": "", "title": Tuning.CLUB_LINES[randi() % Tuning.CLUB_LINES.size()],
				"sub": "Gift: +%d gold cells on these power-ups. For good." % Tuning.CLUB_GIFT_CELLS, "coins": 0, "tier": "epic"})
		reward_t = 0.0
		best_m = maxf(best_m, rm)
	coins_total += coins_run
	if not tutorial and not batch_on and test_tpl.is_empty():
		runs_done += 1
		session_runs += 1
		short_runs = short_runs + 1 if run_m() < Tuning.ASSIST_SHORT_M else 0
		note_death()
		if ads != null:
			ads.on_game_end()
	write_save()
	if batch_on:
		batch_record()


func pick_line(rm: float, cause: String) -> Dictionary:
	## The game-over line: the owner's statements (scripts/lines.gd), matched to what really happened.
	## Priority (owner): near best > same obstacle > new best > very short > normal (friend lines: v2).
	## A new best is checked first only because it cannot also be "near" the best.
	var cu := cause.to_upper()
	var sec := section_here()
	if sec != "-" and sec == last_death_sec:
		death_sec_n += 1
	else:
		death_sec_n = 1 if sec != "-" else 0
	last_death_sec = sec
	var avg := 0.0
	var prev: Array = recent_runs.slice(maxi(recent_runs.size() - 10, 0))
	for r in prev:
		avg += float(r)
	avg = avg / maxf(float(prev.size()), 1.0)
	var short3 := recent_runs.size() >= 2 and rm < 200.0 and float(recent_runs[-1]) < 200.0 and float(recent_runs[-2]) < 200.0
	var gap_best := best_m - rm
	var jumpy := cu.contains("TRIPPED") or cu.contains("FELL") or cu.contains("SPLASH") or cu.contains("EDGE")
	var id := "general"
	var n := death_sec_n
	if best_m >= 300.0 and rm >= best_m * 1.25:
		id = "shock"
	elif rm > best_m and best_m > 0.0:
		id = "best"
	elif best_m > 0.0 and gap_best > 0.0 and gap_best <= maxf(10.0, best_m * 0.08):
		id = "near_best"
		if randf() < 0.33:
			id = "motivation"
	elif death_sec_n >= 2:
		id = "revenge"
	elif prev.size() >= 3 and rm >= 2.0 * avg and rm >= 300.0:
		id = "long_lost"
	elif rm < 120.0 and runs_done >= 3:
		id = "early"
	elif jumpy and rm < 600.0:
		id = "funny"
	elif short3:
		id = "short_streak"
	elif run_best_chain >= 8:
		id = "chain"
		n = run_best_chain
	elif best_m >= 500.0 and recent_runs.size() >= 1 and float(recent_runs[-1]) > rm * 1.5 and rm < best_m * 0.3:
		id = "ego_prev"
	elif best_m >= 500.0 and rm < best_m * 0.3:
		id = "ego"
	elif not death_wall.is_empty() or cu.contains("BONK") or cu.contains("CRUSH") or cu.contains("STUCK") or cu.contains("LATE"):
		id = "anger" if randf() < 0.6 else ("motivation" if randf() < 0.33 else "general")
	elif randf() < 0.33:
		id = "motivation"
	if not tough_talk and not id in ["best", "shock", "chain", "motivation"]:
		id = "gentle_near" if id == "near_best" else "gentle"     # Settings > Tough talk: Off
	var g: Dictionary = Lines.group(id)
	if g.get("mock", false) and runs_done - last_mock_run < 3:
		g = Lines.group("anger" if not death_wall.is_empty() else "general")   # mocking / funny: at most every 3 games
	if g.get("mock", false):
		last_mock_run = runs_done
	var pool: Array = []
	for ln in g["lines"]:
		if not shown_lines.has(ln):
			pool.append(ln)
	if pool.is_empty():
		pool = g["lines"].duplicate()
	var line: String = pool[randi() % pool.size()]
	shown_lines.append(line)
	if shown_lines.size() > 10:
		shown_lines.pop_front()
	var goal := maxi(500, int(ceil((best_m + 1.0) / 500.0)) * 500)
	var txt := line.replace("{gap}", str(int(ceil(gap_best)))).replace("{n}", str(n)).replace("{goal}", _num_str(goal))
	txt = txt.replace("{m}", _num_str(int(rm))).replace("{best}", _num_str(int(best_m))).replace("{gain}", _num_str(int(rm - best_m)))
	return {"text": txt, "box": g["box"], "col": g["col"], "id": g["id"], "fx": randi() % 3, "said": 0, "end_t": -1.0}


func _num_str(v: int) -> String:
	var s := str(v)
	if s.length() > 3:
		s = s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)
	return s


func death_sound(cause: String) -> String:
	## step 3: each kind of crash has its own sound (when the file is there)
	var cu := cause.to_upper()
	var k := "bonk"
	if cu.contains("CRUSH") or cu.contains("STUCK"):
		k = "crush"
	elif cu.contains("SPLASH"):
		k = "splash"
	elif cu.contains("FELL") or cu.contains("FALL"):
		k = "fall"
	elif cu.contains("GLASS"):
		k = "glass_break"
	return k if sfx.has(k) else "bonk"


func score() -> int:
	return maxi(int(run_m()), 0) + points


func say(s: String, c: Color) -> void:
	msg = s
	msg_col = c
	msg_t = 1.0


# ---------------- D149: MADNESS: the Mystery Orb ----------------
func maybe_orb(from_i: int, m: float) -> void:
	## D149/D150: one taste at ORB_INTRO_M, then from ORB_FIRST_M one every ~300 m: one coin of the piece just
	## placed turns into a Mystery Orb. Never right next to a power-up. After its piece: breathing room.
	if m < next_orb_m or tutorial or not test_tpl.is_empty():
		return
	if absf(m - last_power_m) < Tuning.ORB_POWER_GAP_M:
		return                           # too close to a power-up: the next piece gets it
	# D150: only a coin after the piece's last obstacle, so the count (3, 2, 1) runs on calm ground
	var last_ob := -INF
	for i in range(from_i, objs.size()):
		var o: Dictionary = objs[i]
		if o["t"] in ["wall", "hurdle", "pit", "block", "spring"]:
			last_ob = maxf(last_ob, float(o["x"]) + float(o.get("w", 0.0)))
	var spots: Array = []
	for i in range(from_i, objs.size()):
		var c: Dictionary = objs[i]
		if c["t"] == "coin" and not coin_hidden(c) and float(c["x"]) > last_ob + 1.0:
			spots.append(c)
	if spots.is_empty():
		return                           # no calm spot here: the next piece gets it
	var c2: Dictionary = spots[rng.randi() % spots.size()]
	c2["t"] = "orb"
	c2["taken"] = false
	last_orb_m = m
	calm_add_m = maxf(Tuning.speed_at(m), 1.0) * Tuning.ORB_CALM_BEFORE_S
	next_orb_m = maxf(Tuning.ORB_FIRST_M, m + rng.randf_range(float(Tuning.ORB_SPACING[0]), float(Tuning.ORB_SPACING[1])))


func orb_pick() -> String:
	var pool: Array = []
	for k in Tuning.ORB_POOL:
		if k != orb_last or Tuning.ORB_POOL.size() == 1:
			pool.append(k)
	# D161: Lilac (first orb good), Plum (2 of 3 good, never the worst), Gaplord (Orb Luck 70% good)
	var pk := perk()
	var good_p := maxf(form_val(Tuning.FORM_ORB_GOOD_P, -1.0), float(pk.get("orb_good_p", -1.0)))
	if pk.get("first_orb_good", false) and perk_orbs == 0:
		good_p = 1.0
	if pk.get("no_worst", false) and pool.size() > 1:
		pool.erase(Tuning.ORB_WORST)
	if good_p >= 0.0:
		var want_good := rng.randf() < good_p
		var side: Array = pool.filter(func(k): return bool(Tuning.ORB_EFFECTS[k]["good"]) == want_good)
		if side.is_empty():
			side = Tuning.ORB_POOL.filter(func(k): return bool(Tuning.ORB_EFFECTS[k]["good"]) == want_good and not (pk.get("no_worst", false) and k == Tuning.ORB_WORST))
		if not side.is_empty():
			pool = side
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--orb="):
			pool = [a.substr(6)]           # checking tool: always this effect
	return pool[rng.randi() % pool.size()]


func take_orb(forced := "") -> void:
	## D150: 3 (the "?" spins: good or bad?), 2 (it shows what you got), 1, GO: then the effect starts.
	## Good and bad both get the same count, so nobody is caught by surprise.
	var k: String = forced if forced != "" else orb_pick()
	perk_orbs += 1
	orb_last = k
	orb_fx = k
	orb_t = 0.0
	run_used_power = true
	orb_calm_end_m = (px - origin) + maxf(speed, 1.0) * (Tuning.ORB_WARN_S + orb_time(k))
	play("hole_warn" if sfx.has("hole_warn") else "throw", 1.4)
	haptic(Tuning.HAPTIC_POWER)


func orb_time(k: String) -> float:
	## D161: how long the effect lasts; bad ones shorter with Gaplord's Crown Aura (20%) or Plum (10%)
	var e: Dictionary = Tuning.ORB_EFFECTS[k]
	if bool(e["good"]):
		return float(e["time"])
	var cut := maxf(form_val(Tuning.FORM_ORB_BAD_CUT, 0.0), float(perk().get("bad_cut", 0.0)))
	return float(e["time"]) * (1.0 - cut)


func orb_clear() -> void:
	orb_fx = ""
	orb_t = 0.0


func orb_warn_s(_k: String) -> float:
	return Tuning.ORB_WARN_S


func update_orb(dt: float) -> void:
	if orb_fx == "":
		return
	var before := orb_t
	orb_t += dt
	var e: Dictionary = Tuning.ORB_EFFECTS[orb_fx]
	var w := Tuning.ORB_WARN_S
	var r := Tuning.ORB_REVEAL_S
	if before < r and orb_t >= r:            # "2": what you got
		if e["good"]:
			play("power_up" if sfx.has("power_up") else "bullseye", 1.1)
			haptic(Tuning.HAPTIC_POWER)
		else:
			play("line_clank" if sfx.has("line_clank") else "bonk", 1.0)
			haptic(Tuning.HAPTIC_POWER * 2)
	for i in range(int(r) + 1, int(w)):     # "1": tick
		var at := float(i)
		if before < at and orb_t >= at:
			play("hole_warn" if sfx.has("hole_warn") else "throw", 1.2)
	if before < w and orb_t >= w:            # GO
		play("speed_up" if sfx.has("speed_up") else "snap", 1.0)
		haptic(Tuning.HAPTIC_POWER)
		if orb_fx == "auto":
			power_t["auto"] = maxf(float(power_t.get("auto", 0.0)), orb_time(orb_fx))
	if orb_t >= w + orb_time(orb_fx):
		var was := orb_fx
		orb_clear()
		if not bool(Tuning.ORB_EFFECTS[was]["good"]):
			show_banner("BACK TO NORMAL")


func orb_on(k: String) -> bool:
	## the effect k is working right now (after its warning)
	return orb_fx == k and orb_t >= orb_warn_s(k)


func orb_strength(k: String) -> float:
	## 0..1: how strong the effect k is now (eases in after the warning and out at the end)
	if orb_fx != k:
		return 0.0
	var e: Dictionary = Tuning.ORB_EFFECTS[k]
	var t := orb_t - orb_warn_s(k)
	if t < 0.0:
		return 0.0
	var left := orb_time(k) - t
	var a := clampf(minf(t / maxf(float(e["in"]), 0.01), left / maxf(float(e["out"]), 0.01)), 0.0, 1.0)
	return a * a * (3.0 - 2.0 * a)


func orb_time_scale() -> float:
	var f := 1.0
	f *= lerpf(1.0, Tuning.ORB_SLOWMO_SCALE, orb_strength("slowmo"))
	f *= lerpf(1.0, Tuning.ORB_SPEED_SCALE, orb_strength("speed"))
	return f


func orb_revealing() -> bool:
	## the centre card shows the orb's effect (and the countdown for a bad one)
	if orb_fx == "" or state != "play":
		return false
	return orb_t < Tuning.ORB_WARN_S + 0.45


func swap_act(a: String) -> String:
	if state == "play" and orb_on("swapped"):
		if a == "jump":
			return "throw"
		if a == "throw":
			return "jump"
	return a


func wxf(off: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	## D149: every world drawing goes through the world transform (upside down / mirror)
	cur_xf = world_xf * Transform2D(rot, sc, 0.0, off)
	draw_set_transform_matrix(cur_xf)


func update_world_xf(size: Vector2) -> void:
	## UPSIDE DOWN / MIRROR RUN: the world turns through flat (scale 1 -> 0 -> -1) around the screen centre
	var sy := cos(PI * orb_strength("upside"))
	var sx := cos(PI * orb_strength("mirror"))
	if absf(sy) < 0.02:
		sy = 0.02 * signf(sy + 0.0001)
	if absf(sx) < 0.02:
		sx = 0.02 * signf(sx + 0.0001)
	var c := size * 0.5
	var sc := Vector2(sx, sy)
	world_xf = Transform2D(0.0, sc, 0.0, c - c * sc)
	if replay_drawing:
		world_xf = replay_xf * world_xf
	world_flip = sx < 0.999 or sy < 0.999
	cur_xf = world_xf


func draw_blackout(v: Dictionary) -> void:
	## BLACKOUT (D150 owner): the lights go out; the only light is Gappi's galaxy belly: a violet glow that
	## breathes, reaching a little ahead so what is coming can still be seen. Wall edges glow faintly.
	var s := orb_strength("blackout")
	if s <= 0.0:
		return
	if blackout_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.10, 0.04, 0.22, 0.0))
		g.set_color(1, Color(0.0, 0.0, 0.02, 1.0))
		g.add_point(0.40, Color(0.16, 0.06, 0.32, 0.10))
		g.add_point(0.72, Color(0.06, 0.02, 0.14, 0.62))
		blackout_tex = GradientTexture2D.new()
		blackout_tex.gradient = g
		blackout_tex.fill = GradientTexture2D.FILL_RADIAL
		blackout_tex.fill_from = Vector2(0.5, 0.5)
		blackout_tex.fill_to = Vector2(1.0, 0.5)
		blackout_tex.width = 256
		blackout_tex.height = 256
		var g2 := Gradient.new()
		g2.set_color(0, Color(0.78, 0.55, 1.0, 0.55))
		g2.set_color(1, Color(0.55, 0.3, 1.0, 0.0))
		g2.add_point(0.35, Color(0.62, 0.38, 1.0, 0.22))
		belly_glow_tex = GradientTexture2D.new()
		belly_glow_tex.gradient = g2
		belly_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		belly_glow_tex.fill_from = Vector2(0.5, 0.5)
		belly_glow_tex.fill_to = Vector2(1.0, 0.5)
		belly_glow_tex.width = 128
		belly_glow_tex.height = 128
	var ppm: float = v["ppm"]
	var size: Vector2 = v["size"]
	var a := Tuning.BLACKOUT_DARK * s
	var breathe := 1.0 + 0.06 * sin(run_time * 2.6)
	var belly: Vector2 = cur_xf * w2s(v, px + Tuning.HITBOX_W * 0.5 + 0.08, ry + 0.4)
	var lc: Vector2 = cur_xf * w2s(v, px + Tuning.HITBOX_W * 0.5 + 2.0, ry + 0.7)
	var lr := Tuning.BLACKOUT_LIGHT_M * ppm * breathe
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var box := Rect2(lc - Vector2(lr, lr), Vector2(lr, lr) * 2.0)
	draw_texture_rect(blackout_tex, box, false, Color(1, 1, 1, a))
	var dark := Color(0.0, 0.0, 0.02, a)
	draw_rect(Rect2(0, 0, size.x, maxf(box.position.y, 0.0)), dark)
	draw_rect(Rect2(0, box.end.y, size.x, maxf(size.y - box.end.y, 0.0)), dark)
	draw_rect(Rect2(0, box.position.y, maxf(box.position.x, 0.0), box.size.y), dark)
	draw_rect(Rect2(box.end.x, box.position.y, maxf(size.x - box.end.x, 0.0), box.size.y), dark)
	# the belly light itself: a soft violet glow on Gappi's tummy
	var br := 1.5 * ppm * (1.0 + 0.12 * sin(run_time * 2.6))
	draw_texture_rect(belly_glow_tex, Rect2(belly - Vector2(br, br), Vector2(br, br) * 2.0), false, Color(1, 1, 1, s))
	draw_set_transform_matrix(cur_xf)
	# fair: the outlines of what is coming stay faintly visible on top of the dark (soft violet)
	for o in objs:
		var ox: float = o["x"]
		if ox < px - 2.0 or ox > px + 40.0:
			continue
		if o["t"] == "wall" and not o["broken"]:
			var wb2 := float(o.get("base", 0.0)) + float(o.get("drop_y", 0.0))
			var p0 := w2s(v, ox, wb2)
			var p1 := w2s(v, ox, wb2 + Tuning.WALL_H)
			draw_line(p0, p1, Color(0.8, 0.65, 1.0, 0.45 * s), 2.0)
			draw_line(p1, w2s(v, ox + float(o["w"]), wb2 + Tuning.WALL_H), Color(0.8, 0.65, 1.0, 0.3 * s), 2.0)
		elif o["t"] == "hurdle":
			var hb := float(o.get("base", 0.0))
			draw_line(w2s(v, ox, hb + Tuning.HURDLE_H), w2s(v, ox + float(o["w"]), hb + Tuning.HURDLE_H), Color(0.8, 0.65, 1.0, 0.45 * s), 2.0)
		elif o["t"] == "pit":
			draw_line(w2s(v, ox, 0.0), w2s(v, ox, -0.6), Color(0.8, 0.65, 1.0, 0.4 * s), 2.0)
			draw_line(w2s(v, ox + float(o["w"]), 0.0), w2s(v, ox + float(o["w"]), -0.6), Color(0.8, 0.65, 1.0, 0.4 * s), 2.0)


func draw_orb_pickup(v: Dictionary, o: Dictionary) -> void:
	## the Mystery Orb on the track: bigger than a power-up, a slow purple pulse and a little sway
	var ppm: float = v["ppm"]
	var tt := run_time
	var pp := w2s(v, o["x"], o["y"] + sin(tt * 3.0) * 0.1)
	var pul := 0.75 + 0.25 * sin(tt * 5.0)
	draw_circle(pp, Tuning.ORB_R * ppm * 1.9, Color(1.0, 0.25, 0.2, 0.12 * pul))    # D151 owner: red (violet was lost in the theme)
	draw_circle(pp, Tuning.ORB_R * ppm * 1.35, Color(1.0, 0.35, 0.25, 0.18 * pul))
	if wtex.has("orb_mystery"):
		var ps := Tuning.ORB_R * ppm * 2.9
		var keep := cur_xf
		wxf(shake_off + pp, sin(tt * 2.2) * 0.12)
		draw_texture_rect(wtex["orb_mystery"], Rect2(-Vector2(ps, ps) * 0.5, Vector2(ps, ps)), false)
		cur_xf = keep
		draw_set_transform_matrix(cur_xf)
	else:
		draw_circle(pp, Tuning.ORB_R * ppm, Color(0.9, 0.2, 0.15))
		text("?", pp, 24, Color.WHITE)


func orb_roulette_key() -> String:
	## the "?" seconds: the icons flick by (slowing down), like a wheel about to stop
	var t := orb_t / Tuning.ORB_REVEAL_S
	var n := int(pow(t, 0.6) * 14.0)
	var pool: Array = Tuning.ORB_POOL
	return String(pool[(n + orb_last.length()) % pool.size()])


func orb_icon(k: String) -> String:
	## the effect's picture (AUTO PERFECT uses the Auto Hole power-up picture)
	return "orb_" + k if wtex.has("orb_" + k) else "power_" + k


func draw_orb_chip(c2: Vector2) -> void:
	## the left bar chip: the mystery orb while it spins, then the effect's own picture; in the count
	## seconds the ring fills (blinking), then it drains like a power-up
	var e: Dictionary = Tuning.ORB_EFFECTS[orb_fx]
	var col: Color = e["col"]
	var w := orb_warn_s(orb_fx)
	var frac := 1.0
	var warn := false
	if orb_t < w:
		frac = orb_t / w
		warn = fmod(Time.get_ticks_msec() / 120.0, 2.0) < 1.0
	else:
		frac = clampf(1.0 - (orb_t - w) / orb_time(orb_fx), 0.0, 1.0)
		warn = frac < 0.25 and fmod(Time.get_ticks_msec() / 150.0, 2.0) < 1.0
	if orb_t < Tuning.ORB_REVEAL_S:
		col = Color(1.0, 0.38, 0.3)              # D151: the Mystery Orb's red
	draw_circle(c2, 19, Color(0.04, 0.03, 0.12, 0.55))
	draw_arc(c2, 19, 0, TAU, 32, Color(1, 1, 1, 0.12), 3, true)
	draw_arc(c2, 19, -PI / 2, -PI / 2 + TAU * frac, 32, Color.WHITE if warn else col, 3, true)
	var key := "orb_mystery" if orb_t < Tuning.ORB_REVEAL_S else orb_icon(orb_fx)
	if wtex.has(key):
		draw_texture_rect(wtex[key], Rect2(c2 - Vector2(17, 17), Vector2(34, 34)), false)
	else:
		text("?", c2, 16, Color.WHITE)


func draw_orb_reveal(size: Vector2) -> void:
	## D150 the centre card when you take the orb: 3 = the "?" spins (good or bad?), 2 = what you got,
	## 1, then GO! and the effect starts. One centre text at a time: the others wait.
	if not orb_revealing():
		return
	var w := Tuning.ORB_WARN_S
	var r := Tuning.ORB_REVEAL_S
	var spin := orb_t < r
	var e: Dictionary = Tuning.ORB_EFFECTS[orb_fx]
	var col: Color = Color(1.0, 0.38, 0.3) if spin else e["col"]   # D151: red while it spins
	var shown := w + 0.45
	var a := clampf(minf(orb_t / 0.15, (shown - orb_t) / 0.3), 0.0, 1.0)
	var pop := 1.0 + 0.22 * clampf(1.0 - orb_t / 0.18, 0.0, 1.0)
	if not spin:
		pop += 0.18 * clampf(1.0 - (orb_t - r) / 0.2, 0.0, 1.0)      # a second pop when it shows
	var name := "MYSTERY ORB" if spin else String(e["name"])
	var sub := "Good or bad...?" if spin else String(e["sub"])
	var count := "GO!" if orb_t >= w else str(int(ceil(w - orb_t)))
	var fs := int(30 * pop)
	var tw := maxf(font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
	tw = maxf(tw, 220.0)
	var ph := 84.0
	var pw := tw + 84.0 + 92.0
	var pc := Vector2(size.x * 0.5, size.y * 0.33)     # D151 owner: a little lower during the count (was 0.24)
	var pr := Rect2(pc - Vector2(pw, ph) * 0.5, Vector2(pw, ph))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.12, 0.82 * a)
	sb.border_color = Color(col.r, col.g, col.b, 0.9 * a)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(ph * 0.5))
	sb.shadow_color = Color(col.r, col.g, col.b, 0.35 * a)
	sb.shadow_size = 14
	draw_style_box(sb, pr)
	var key := orb_icon(orb_roulette_key()) if spin else orb_icon(orb_fx)
	if spin and wtex.has("orb_mystery") and fmod(orb_t, 0.16) < 0.05:
		key = "orb_mystery"
	var ic := Vector2(pr.position.x + 46.0, pc.y)
	if wtex.has(key):
		var isz := 64.0 * pop
		draw_texture_rect(wtex[key], Rect2(ic - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false, Color(1, 1, 1, a))
	var tx := pr.position.x + 88.0
	draw_string(font, Vector2(tx, pc.y - 4.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.r, col.g, col.b, a))
	draw_string(font, Vector2(tx, pc.y + 24.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.96, 0.9, a))
	# the count in its own ring on the right: 3, 2, 1, GO!
	var cc := Vector2(pr.end.x - 46.0, pc.y)
	var part := fmod(orb_t, 1.0) if orb_t < w else 1.0
	draw_circle(cc, 30.0, Color(0, 0, 0, 0.35 * a))
	draw_arc(cc, 30.0, -PI / 2, -PI / 2 + TAU * (1.0 - part), 40, Color(col.r, col.g, col.b, 0.9 * a), 3.0, true)
	var cfs := int((20 if count == "GO!" else 34) * (1.0 + 0.3 * clampf(1.0 - part / 0.15, 0.0, 1.0)))
	text(count, cc + Vector2(0, 1), cfs, Color(1, 1, 1, a))


# ---------------- D149: SO CLOSE replay (the last seconds of the run, slowing down at the end) ----------------
const REPLAY_VARS := ["px", "ry", "vy", "on_ground", "leg_t", "squash", "run_time", "origin", "belly_t",
	"spring_air", "jump_released", "rise_t", "victory_t", "combo", "fever_t", "shield_on", "invuln_t",
	"orb_fx", "orb_t", "flash_t", "shake", "kick", "speed", "power_t"]


var replay_snd: Array = []       # D163: [sound, pitch, db] played since the last snapshot
var replay_heard := -1           # the last snapshot whose sounds the replay has played


func replay_play_sounds() -> void:
	## D163 owner: the video plays its own sounds, at the same moments; in slow motion they are lower and softer
	var i1 := clampi(int(replay_clock(replay_t) * replay_rate()), 0, replay_buf.size() - 1)
	var slow := replay_is_slow()
	for i in range(replay_heard + 1, i1 + 1):
		for e in replay_buf[i].get("snd", []):
			play(e[0], float(e[1]) * (0.72 if slow else 1.0), float(e[2]) - (3.0 if slow else 1.0))
	replay_heard = maxi(replay_heard, i1)


func replay_record() -> void:
	## every physics tick of a real run: a light copy of what the screen shows (only the pieces near Gappi)
	if tutorial or batch_on or shot_dir != "" and not OS.get_cmdline_user_args().has("--replaytest"):
		return
	replay_tick += 1
	if replay_tick % Tuning.REPLAY_EVERY != 0:
		return                           # every 2nd tick is enough (light on phones and the web)
	var snap := {}
	for k in REPLAY_VARS:
		var val = get(k)
		snap[k] = val.duplicate(true) if val is Dictionary else val
	var near: Array = []
	for o in objs:
		var ox: float = o["x"]
		if ox + float(o.get("w", 0.0)) > px - 8.0 and ox < px + 40.0:
			near.append(o.duplicate(true))
	snap["objs"] = near
	snap["particles"] = particles.duplicate(true)
	snap["popups"] = popups.duplicate(true)
	snap["fx"] = fx.duplicate(true)
	snap["st"] = state
	snap["dead_t"] = dead_t
	snap["death_cause"] = death_cause
	snap["death_wall"] = death_wall.duplicate(true)
	snap["snd"] = replay_snd                 # D163: the sounds of this moment, so the video has its sound
	replay_snd = []
	replay_buf.append(snap)
	if state == "play":                      # after the crash the recording only grows (the dizzy part)
		var keep := int(Tuning.REPLAY_S * replay_rate())
		while replay_buf.size() > keep:
			replay_buf.pop_front()


func replay_rate() -> float:
	return float(Engine.physics_ticks_per_second) / float(Tuning.REPLAY_EVERY)


func replay_len_s() -> float:
	return float(replay_buf.size()) / replay_rate()


func replay_find_crash() -> void:
	replay_crash_s = -1.0
	for i in replay_buf.size():
		if String(replay_buf[i].get("st", "play")) == "dead":
			replay_crash_s = float(i) / replay_rate()
			return


func replay_slow_span() -> Vector2:
	## D151: the slow-motion part of the recording (seconds): from REPLAY_SLOW_S before the crash to
	## a little after it. No crash in the recording: the last REPLAY_SLOW_S (as before).
	var total := replay_len_s()
	var c := replay_crash_s if replay_crash_s >= 0.0 else total
	var after := Tuning.REPLAY_SLOW_AFTER_S if replay_crash_s >= 0.0 else 0.0
	return Vector2(maxf(c - Tuning.REPLAY_SLOW_S, 0.0), minf(c + after, total))


func replay_clock(t: float) -> float:
	## replay time -> run time (seconds into the recording): normal speed, slow motion around the crash,
	## then normal speed again for the dizzy part after it
	var total := replay_len_s()
	var sp := replay_slow_span()
	if t <= sp.x:
		return t
	var slow_len := (sp.y - sp.x) / Tuning.REPLAY_SLOW_SCALE
	if t <= sp.x + slow_len:
		return sp.x + (t - sp.x) * Tuning.REPLAY_SLOW_SCALE
	return minf(sp.y + (t - sp.x - slow_len), total)


func replay_is_slow() -> bool:
	var sp := replay_slow_span()
	return replay_t > sp.x and replay_t <= sp.x + (sp.y - sp.x) / Tuning.REPLAY_SLOW_SCALE


func replay_duration() -> float:
	var total := replay_len_s()
	var sp := replay_slow_span()
	return sp.x + (sp.y - sp.x) / Tuning.REPLAY_SLOW_SCALE + (total - sp.y) + Tuning.REPLAY_HOLD_S


func start_replay() -> void:
	if replay_buf.size() < 20:
		return
	replay_auto = false
	replay_find_crash()
	state = "replay"
	replay_t = 0.0
	replay_heard = -1


func end_replay() -> void:
	if state != "replay":
		return
	state = "dead"
	dead_t = maxf(dead_t, 0.65)                       # straight to the card


func draw_replay() -> void:
	## draws one moment of the recording (in between two ticks for smooth slow motion), then the overlay
	var rt := replay_clock(replay_t)
	var fi := rt * replay_rate()
	var i0 := clampi(int(fi), 0, replay_buf.size() - 1)
	var i1 := mini(i0 + 1, replay_buf.size() - 1)
	var f := clampf(fi - float(i0), 0.0, 1.0)
	var a: Dictionary = replay_buf[i0]
	var b: Dictionary = replay_buf[i1]
	var keep := {}
	for k in REPLAY_VARS:
		keep[k] = get(k)
	var keep_objs := objs
	var keep_particles := particles
	var keep_popups := popups
	var keep_fx := fx
	var keep_state := state
	for k in REPLAY_VARS:
		set(k, a[k])
	if absf(float(b["px"]) - float(a["px"])) < 3.0:
		px = lerpf(float(a["px"]), float(b["px"]), f)
		ry = lerpf(float(a["ry"]), float(b["ry"]), f)
	objs = a["objs"]
	particles = a["particles"]
	popups = a["popups"]
	fx = a["fx"]
	state = "play"
	var keep_dead_t := dead_t
	var keep_cause := death_cause
	var keep_wall := death_wall
	if String(a.get("st", "play")) == "dead":
		state = "dead"                               # D151: the dizzy moments after the hit
		dead_t = float(a["dead_t"])
		death_cause = String(a["death_cause"])
		death_wall = a["death_wall"]
	replay_drawing = true
	replay_xf = replay_video_xf(view())
	draw_world_and_hud()
	replay_drawing = false
	state = keep_state
	dead_t = keep_dead_t
	death_cause = keep_cause
	death_wall = keep_wall
	objs = keep_objs
	particles = keep_particles
	popups = keep_popups
	fx = keep_fx
	for k in REPLAY_VARS:
		set(k, keep[k])
	draw_replay_card(get_viewport_rect().size)    # D150 (the old cinema bars: draw_replay_overlay)


func draw_replay_overlay(size: Vector2) -> void:
	## cinema bars, a REPLAY tag, "SO CLOSE" in the slow part, and how to skip
	var total := replay_len_s()
	var slow := replay_t > maxf(total - Tuning.REPLAY_SLOW_S, 0.0)
	var bar := size.y * 0.085
	var ba := clampf(replay_t / 0.3, 0.0, 1.0)
	draw_rect(Rect2(0, 0, size.x, bar * ba), Color(0, 0, 0, 0.92))
	draw_rect(Rect2(0, size.y - bar * ba, size.x, bar * ba), Color(0, 0, 0, 0.92))
	var blink := fmod(float(Time.get_ticks_msec()) / 500.0, 2.0) < 1.0
	if blink:
		draw_circle(Vector2(36, bar * 0.5), 7, Color(1.0, 0.25, 0.3))
	text_l("REPLAY", Vector2(52, bar * 0.5 + 7), 20, Color(1, 1, 1, 0.9))
	text("Tap to skip", Vector2(size.x - 90, size.y - bar * 0.5), 16, Color(1, 1, 1, 0.6))
	if slow:
		var k := clampf((replay_t - (total - Tuning.REPLAY_SLOW_S)) / 0.4, 0.0, 1.0)
		var title := "SO CLOSE!" if replay_gap > 0.0 else "THE MOMENT"
		var pop := 1.0 + 0.3 * (1.0 - k)
		text(title, Vector2(size.x * 0.5 + 2, size.y * 0.24 + 3), int(46 * pop), Color(0, 0, 0, 0.5 * k))
		text(title, Vector2(size.x * 0.5, size.y * 0.24), int(46 * pop), Color(1.0, 0.84, 0.42, k))
		if replay_gap > 0.0:
			text("%d m from your record" % int(ceil(replay_gap)), Vector2(size.x * 0.5, size.y * 0.24 + 44), 20, Color(1, 1, 1, 0.85 * k))


const REPLAY_FRAME := Vector2(756, 1344)       # D150: the owner's card picture (art/ui/replay_card.png)
const REPLAY_HOLE := Rect2(78, 297, 600, 611)  # ...its video window (cut out)


func replay_card_rect(size: Vector2) -> Rect2:
	var h := size.y - 16.0
	var w := h * REPLAY_FRAME.x / REPLAY_FRAME.y
	return Rect2(Vector2((size.x - w) * 0.5, 8.0), Vector2(w, h))


func replay_fr(size: Vector2, r: Rect2) -> Rect2:
	## a rectangle on the frame picture -> on the screen
	var cr := replay_card_rect(size)
	var k := cr.size.y / REPLAY_FRAME.y
	return Rect2(cr.position + r.position * k, r.size * k)


func replay_video_xf(v: Dictionary) -> Transform2D:
	## the part of the screen around Gappi (a square, a little more ahead than behind) -> the video window.
	## D150 owner: in the slow-motion part the camera pushes in on Gappi (the moment, big and clear)
	var size: Vector2 = v["size"]
	var hole := replay_fr(size, REPLAY_HOLE)
	var side := size.y * 0.8
	var fall := minf(maxf(0.0, -ry) * float(v["ppm"]), side * 0.4)     # a fall into a pit stays in the picture
	var src := Rect2(Vector2(Tuning.RUNNER_FRAC * size.x - side * 0.2, float(v["gy"]) - side * 0.68 + fall), Vector2(side, side * hole.size.y / hole.size.x))
	var zoom_at := maxf(replay_duration() - Tuning.REPLAY_HOLD_S - Tuning.REPLAY_ZOOM_S, 0.0)
	var z := clampf((replay_t - zoom_at) / 0.6, 0.0, 1.0)     # D151 owner: zoom only in the last 2 s
	z = z * z * (3.0 - 2.0 * z)
	if z > 0.0:
		var a := w2s(v, px + Tuning.HITBOX_W * 0.5, ry + 0.5)          # Gappi
		var fa := (a - src.position) / src.size
		fa = Vector2(clampf(fa.x, 0.25, 0.6), clampf(fa.y, 0.35, 0.7))
		var sz := src.size * lerpf(1.0, 0.62, z)
		src = Rect2(a - fa * sz, sz)
	var k := hole.size.x / src.size.x
	return Transform2D(0.0, Vector2(k, k), 0.0, hole.position - src.position * k)


func replay_sparkle(c: Vector2, r: float, col: Color) -> void:
	## a 4-point star (premium twinkle on the frame's gems)
	var pts := PackedVector2Array()
	for i in 8:
		var an := TAU * float(i) / 8.0 - PI / 2.0
		var rr := r if i % 2 == 0 else r * 0.22
		pts.append(c + Vector2(cos(an), sin(an)) * rr)
	draw_colored_polygon(pts, col)
	draw_circle(c, r * 0.18, Color(1, 1, 1, col.a))


func replay_txt(s2: String, c: Vector2, sz: int, col: Color, outline := 5) -> void:
	var w := font.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := Vector2(c.x - w * 0.5, c.y + sz * 0.35)
	draw_string_outline(font, p, s2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(0.08, 0.03, 0.16, col.a))
	draw_string(font, p, s2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func replay_fit(s2: String, sz: int, max_w: float) -> int:
	## a font size that fits max_w (never wider than its box)
	while sz > 10 and font.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
		sz -= 1
	return sz


func draw_replay_card(size: Vector2) -> void:
	## D150 owner: the Instant Replay card (the owner's frame): the last seconds play in its window,
	## slowing down at the end; the SnapGap logo marks it as ours. Back / Play Again / Share.
	if replay_card_tex == null:
		replay_card_tex = load("res://art/ui/replay_card.png")
		var lp := "res://art/ui/logo_sharp.png" if ResourceLoader.exists("res://art/ui/logo_sharp.png") else "res://art/ui/logo.png"
		replay_logo_tex = load(lp)
		replay_face_tex = load("res://art/ui/dizzy.png")
	var cr := replay_card_rect(size)
	var k := cr.size.y / REPLAY_FRAME.y
	var hole := replay_fr(size, REPLAY_HOLE)
	# dark all around the window (the world was drawn small inside it)
	var dark := Color(0.025, 0.015, 0.07, 1.0)
	draw_rect(Rect2(0, 0, size.x, hole.position.y), dark)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), dark)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), dark)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), dark)
	# in the window: the logo (bottom right), SLOW MOTION, the time bar
	var slow := replay_is_slow()                       # D151: slow around the crash only
	var done := replay_t >= replay_duration() - 0.01
	if replay_logo_tex != null:
		var lw := hole.size.x * 0.30
		var lh := lw * float(replay_logo_tex.get_height()) / float(replay_logo_tex.get_width())
		draw_texture_rect(replay_logo_tex, Rect2(hole.end - Vector2(lw + 10.0, lh + 12.0), Vector2(lw, lh)), false, Color(1, 1, 1, 0.85))
	if slow and not done:
		replay_txt("SLOW MOTION  x%s" % str(Tuning.REPLAY_SLOW_SCALE), Vector2(hole.position.x + 96.0, hole.position.y + 26.0), 13, Color(1.0, 0.84, 0.42, 0.95), 4)
		# the slow part: soft cinema vignette inside the window
		for vi in 4:
			var e := float(vi) * 6.0
			draw_rect(Rect2(hole.position + Vector2(e, e), hole.size - Vector2(e, e) * 2.0), Color(0.05, 0.0, 0.12, 0.10), false, 6.0)
	var frac := clampf(replay_t / maxf(replay_duration(), 0.01), 0.0, 1.0)
	var bar := Rect2(hole.position.x + 14.0, hole.end.y - 9.0, hole.size.x - 28.0, 3.0)
	draw_rect(bar, Color(1, 1, 1, 0.2))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color(0.55, 0.9, 1.0, 0.9))
	if done:
		# watch again: a soft play sign in the middle of the window
		draw_rect(hole, Color(0, 0, 0, 0.25))
		var pc := hole.get_center()
		draw_circle(pc, 26.0, Color(0.05, 0.03, 0.12, 0.7))
		draw_arc(pc, 26.0, 0.0, TAU, 40, Color(0.55, 0.9, 1.0, 0.8), 2.0, true)
		draw_colored_polygon(PackedVector2Array([pc + Vector2(-8, -12), pc + Vector2(13, 0), pc + Vector2(-8, 12)]), Color.WHITE)
	# the frame on top
	draw_texture_rect(replay_card_tex, cr, false)
	var gold := Color(1.0, 0.86, 0.5)
	var soft := Color(1.0, 0.96, 0.9, 0.9)
	var mm := maxi(int(run_m()), 0)
	var close := replay_gap > 0.0
	# ribbon + the tab under it
	replay_txt("INSTANT REPLAY", cr.position + Vector2(378, 146) * k, replay_fit("INSTANT REPLAY", int(44 * k), 330 * k), gold, 6)
	var sub := "SO CLOSE!" if close else "THE MOMENT"
	replay_txt(sub, cr.position + Vector2(378, 208) * k, replay_fit(sub, int(22 * k), 300 * k), soft, 4)
	# REC tab (blinks while it plays) and the right tab: SNAPGAP + the distance
	var on := not done and fmod(float(Time.get_ticks_msec()) / 500.0, 2.0) < 1.0
	draw_circle(cr.position + Vector2(108, 271) * k, 9.0 * k, Color(0.15, 0.05, 0.1) if not on else Color(1.0, 0.25, 0.3))
	replay_txt("REC" if not done else "CLIP", cr.position + Vector2(146, 271) * k, int(24 * k), Color(1.0, 0.45, 0.5) if not done else soft, 3)
	var tag := "SNAPGAP  ·  %s m" % str(mm)
	replay_txt(tag, cr.position + Vector2(548, 271) * k, replay_fit(tag, int(24 * k), 215 * k), soft, 3)
	# the story panel: Gappi in the circle, a true line about the run
	if replay_face_tex != null:
		var fc := cr.position + Vector2(121, 1027) * k
		var fs2 := 74.0 * k
		draw_texture_rect(replay_face_tex, Rect2(fc - Vector2(fs2, fs2) * 0.5, Vector2(fs2, fs2)), false)
	replay_txt("SO CLOSE" if close else "YOUR RUN", cr.position + Vector2(378, 957) * k, int(24 * k), gold, 3)
	var line1 := ("Only %s m from your best!" % str(int(ceil(replay_gap)))) if close else ("%s m this run" % str(mm))
	if not close and new_best_run:
		line1 = "New best: %s m!" % str(mm)
	var tx := cr.position.x + 196.0 * k
	var tw := 460.0 * k
	var l1 := replay_fit(line1, int(34 * k), tw)
	draw_string_outline(font, Vector2(tx, cr.position.y + 1030.0 * k), line1, HORIZONTAL_ALIGNMENT_LEFT, -1, l1, 4, Color(0.08, 0.03, 0.16))
	draw_string(font, Vector2(tx, cr.position.y + 1030.0 * k), line1, HORIZONTAL_ALIGNMENT_LEFT, -1, l1, Color.WHITE)
	var line2 := "Best %s m  ·  Coins %d" % [str(int(best_m)), coins_run]
	draw_string(font, Vector2(tx, cr.position.y + 1068.0 * k), line2, HORIZONTAL_ALIGNMENT_LEFT, -1, replay_fit(line2, int(24 * k), tw), Color(0.82, 0.78, 0.95))
	# the three buttons (pictures in the frame; words here)
	replay_txt("BACK", cr.position + Vector2(166, 1163) * k, replay_fit("BACK", int(30 * k), 150 * k), Color.WHITE, 4)
	replay_txt("PLAY AGAIN", cr.position + Vector2(377, 1163) * k, replay_fit("PLAY AGAIN", int(30 * k), 165 * k), Color.WHITE, 4)
	replay_txt("SHARE", cr.position + Vector2(592, 1163) * k, replay_fit("SHARE", int(30 * k), 150 * k), Color.WHITE, 4)
	# D150 owner: premium life, not more words: the gems twinkle in turn, a light runs around the
	# video window, gold dust drifts up the sides
	var now := float(Time.get_ticks_msec()) / 1000.0
	var gems := [Vector2(62, 68), Vector2(378, 45), Vector2(692, 68), Vector2(714, 670), Vector2(692, 1275), Vector2(378, 1297), Vector2(62, 1275), Vector2(40, 670)]
	for gi in gems.size():
		var ph := fmod(now * 0.6 + float(gi) / float(gems.size()), 1.0)
		var tw2 := clampf(1.0 - absf(ph - 0.5) * 6.0, 0.0, 1.0)
		if tw2 > 0.0:
			replay_sparkle(cr.position + gems[gi] * k, (16.0 + 14.0 * tw2) * k * 1.6, Color(0.85, 0.95, 1.0, 0.85 * tw2))
	var per := 2.0 * (hole.size.x + hole.size.y)
	for j in 3:
		var dpos := fmod(now * 160.0 + float(j) * 14.0, per)
		var lp := hole.position
		if dpos < hole.size.x:
			lp += Vector2(dpos, 0)
		elif dpos < hole.size.x + hole.size.y:
			lp += Vector2(hole.size.x, dpos - hole.size.x)
		elif dpos < 2.0 * hole.size.x + hole.size.y:
			lp += Vector2(hole.size.x - (dpos - hole.size.x - hole.size.y), hole.size.y)
		else:
			lp += Vector2(0, hole.size.y - (dpos - 2.0 * hole.size.x - hole.size.y))
		draw_circle(lp, 3.5 - float(j), Color(0.6, 0.95, 1.0, 0.9 - 0.25 * float(j)))
	for dj in 10:
		var sd := float(dj) * 37.0
		var fy := fmod(now * (22.0 + fmod(sd, 13.0)) + sd * 9.0, cr.size.y)
		var fx := cr.position.x + (-14.0 if dj % 2 == 0 else cr.size.x + 14.0) + sin(now * 1.3 + sd) * 8.0
		var fa2 := 0.55 * sin(PI * fy / cr.size.y)
		draw_circle(Vector2(fx, cr.end.y - fy), 1.8, Color(1.0, 0.85, 0.45, fa2))
	# the fire bar at the bottom
	var foot := "Tap the video to watch again" if done else "Tap outside the card to skip"
	replay_txt(foot, cr.position + Vector2(390, 1248) * k, replay_fit(foot, int(22 * k), 420 * k), Color(1, 1, 1, 0.75), 3)


func obstacle_soon(sec: float) -> bool:
	## D149: is a wall / hurdle / pit less than sec seconds ahead?
	var front := px + Tuning.HITBOX_W
	for o in objs:
		if o.get("passed", false) or not (o["t"] in ["wall", "hurdle", "pit", "block"]):
			continue
		var ttc: float = (o["x"] - front) / maxf(speed, 1.0)
		if ttc > -0.2 and ttc < sec:
			return true
	return false


func show_banner(s: String) -> void:
	banner = s
	banner_t = 2.5


# ================= feel: particles, popups, sound =================
func burst(x: float, y: float, col: Color, n: int, spd: float) -> void:
	for i in n:
		var a := randf() * TAU
		var s := spd * (0.4 + randf() * 0.6)
		particles.append({"x": x, "y": y, "vx": cos(a) * s, "vy": sin(a) * s + 1.0,
			"t": 0.0, "life": 0.4 + randf() * 0.3, "col": col})


func popup(x: float, y: float, s: String, col: Color, sz := 26, punch := false) -> void:
	## step 4b (owner: "combo / perfect from the wall confuse while running"): every callout now sits in
	## one place: just above Gappi, riding along with him; several at once stack instead of overlapping
	var slot := 0
	for q in popups:
		if q["t"] < 0.75:
			slot += 1
	var base_y := maxf(ry, 0.0) + 2.0 + slot * 0.62
	popups.append({"dx": 0.45, "y": base_y, "text": s, "t": 0.0, "col": col, "sz": sz, "punch": punch})


func combo_guard() -> bool:
	## D161 Peach: Combo Guard: one slip per run does not break the combo
	if combo < 2 or perk_combo_saves >= int(perk().get("combo_keep", 0)):
		return false
	perk_combo_saves += 1
	popup(px + Tuning.HITBOX_W * 0.5 + 0.3, ry + 1.9, "COMBO GUARD", Color(1.0, 0.75, 0.6), 30, true)
	return true


func combo_break() -> void:
	## A5: a combo of 3+ that breaks: the gold chip shatters into pieces (with a glass sound)
	if combo < 3 or tutorial:
		return
	combo_shatter_t = 0.0
	combo_shatter_n = combo
	shards.clear()
	for i in 12:
		var a := randf() * TAU
		shards.append({"v": Vector2(cos(a), sin(a) - 0.6) * randf_range(140.0, 320.0), "r": randf() * TAU, "s": randf_range(5.0, 10.0)})
	play("glass_break" if sfx.has("glass_break") else "shatter", 1.25, -6.0)


func haptic(ms: int, amp := -1.0) -> void:
	## step 2: short buzzes, only on phones with Vibration on; never two within HAPTIC_GAP_MS
	if not vib_on or batch_on or shot_dir != "":
		return
	var now := Time.get_ticks_msec()
	if now - last_haptic < Tuning.HAPTIC_GAP_MS:
		return
	last_haptic = now
	Input.vibrate_handheld(ms, amp if amp > 0.0 else Tuning.HAPTIC_AMP)


func add_fx(kind: String, x: float, y: float, life: float, extra := {}) -> void:
	var f := {"k": kind, "x": x, "y": y, "t": 0.0, "life": life}
	f.merge(extra)
	fx.append(f)


func build_sounds() -> void:
	## Sounds are generated in code (no files): small, instant, and every action has one.
	sfx["jump"] = tone(320.0, 640.0, 0.09, "sine", 0.3)
	sfx["land"] = tone(0.0, 0.0, 0.05, "noise", 0.15)
	sfx["throw"] = tone(900.0, 220.0, 0.13, "sine", 0.4)
	sfx["good"] = tone(660.0, 700.0, 0.12, "sine", 0.4)
	sfx["perfect"] = tone(880.0, 880.0, 0.22, "bell", 0.45)
	sfx["snap"] = tone(1400.0, 300.0, 0.06, "square", 0.22)
	sfx["coin"] = tone(1320.0, 1760.0, 0.07, "sine", 0.22)
	sfx["bonk"] = tone(180.0, 50.0, 0.3, "square", 0.35)
	sfx["shatter"] = tone(0.0, 0.0, 0.3, "noise", 0.3)
	sfx["fizz"] = tone(0.0, 0.0, 0.1, "noise", 0.1)
	sfx["whoosh"] = tone(240.0, 70.0, 0.45, "sine", 0.4)
	sfx["bullseye"] = tone(1046.0, 1568.0, 0.25, "bell", 0.4)
	# Step 3 (2026-12-09): the made sounds (game/sound/sfx, copied from the sound lab) replace the beeps.
	# A name with no file keeps its beep. New sounds (game/sound/sfx/<name>.wav) are picked up here.
	for n in ["jump", "jump_high", "land", "throw", "hole_open", "hole_warn", "snap", "pass", "crush", "bonk",
			"fall", "splash", "perfect_1", "perfect_2", "perfect_3", "perfect_4", "perfect_5", "good", "coin",
			"crystal", "power_up", "shield_on", "shield_break", "spring", "crumble", "drop_wall", "glass_break",
			"streak_bonus", "new_best", "unlock", "game_over", "speed_up", "ui_tap", "ui_back",
			"badge_common", "badge_rare", "badge_epic", "badge_legend", "badge_funny", "line_clank", "line_ping",
			"glass_open", "glass_break2", "badge_pop", "gappi_hit", "gappi_dizzy", "gappi_fall", "gappi_happy",
			"gapster_hit", "gapster_dizzy", "gapster_fall", "gapster_happy"]:
		var path := "res://sound/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			sfx[n] = load(path)
	if sfx.has("perfect_1"):
		sfx["perfect"] = sfx["perfect_1"]
	if sfx.has("shield_break"):
		sfx["shatter"] = sfx["shield_break"]
	for f in DirAccess.get_files_at("res://sound/test") if dev_ok() else PackedStringArray():
		if f.ends_with(".wav"):
			sfx_test[f.get_basename()] = load("res://sound/test/" + f)     # D173: only heard after key 2
	for a in [["shatter", "shield_break"], ["perfect", "perfect_1"]]:
		if sfx_test.has(a[1]):
			sfx_test[a[0]] = sfx_test[a[1]]
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	setup_music()


func tone(f0: float, f1: float, dur: float, kind: String, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var k := float(i) / float(n)
		phase += lerpf(f0, f1, k) / float(rate)
		var s := 0.0
		if kind == "sine":
			s = sin(TAU * phase)
		elif kind == "square":
			s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		elif kind == "bell":
			s = sin(TAU * phase) * 0.7 + sin(TAU * phase * 2.01) * 0.3
		else:
			s = randf() * 2.0 - 1.0
		var env := minf(1.0, k * 60.0) * pow(1.0 - k, 2.0 if kind == "bell" else 1.0)
		data.encode_s16(i * 2, int(clampf(s * env * vol, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


const SFX_DB := {"coin": -6.0, "land": -8.0, "jump": -4.0, "ui_tap": -6.0, "ui_back": -6.0, "fizz": -4.0,
	"game_over": -5.0, "pass": -3.0, "snap": 1.0}   # step 3: loud signature sounds, soft frequent ones


# ================= D144: music =================
var madness_t := 0.0             # D144: seconds of Madness music left (MADNESS x2)
var mus_players: Array = []      # two players: the new piece fades in while the old one fades out
var mus_ids := ["", ""]
var mus_k := [0.0, 0.0]          # each player's fade (0..1)
var mus_front := 0
var mus_pos := {}                # where each piece was, so it goes on from there when it comes back
var mus_streams := {}
var mus_lp: AudioEffectLowPassFilter
var music_fresh := Tuning.MUSIC_FRESH_RUN   # D146: dev key I switches fresh / go on
var mus_bus := -1
var song_lp: Array = []          # D163: a low-pass per song
var song_cut := [20000.0, 20000.0]   # how muffled each song was when it began to leave
var song_soft := false           # D163: this change starts the new song at its own quiet opening
var mus_land := ""              # D159: the land music of the place you run now
var mus_land_wins := false      # D159 owner: a new land started during Gauntlet / Madness: its music plays now
var mus_prev_state := ""
var mus_fade_s := Tuning.MUSIC_FADE_S


func setup_music() -> void:
	## a "Music" bus under the master (so ads / a hidden tab mute it too) with a low-pass for the
	## muffled sound after a crash or in pause (depth: the music steps back)
	if mus_bus >= 0:
		return
	AudioServer.add_bus()
	mus_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(mus_bus, "Music")
	AudioServer.set_bus_send(mus_bus, "Master")
	mus_lp = AudioEffectLowPassFilter.new()
	mus_lp.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(mus_bus, mus_lp)
	for i in 2:
		# D163: each song has its own bus: the old one melts away (its highs and drums first) under the new one
		AudioServer.add_bus()
		var bi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, "Song%d" % i)
		AudioServer.set_bus_send(bi, "Music")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(bi, lp)
		song_lp.append(lp)
		var p := AudioStreamPlayer.new()
		p.bus = "Song%d" % i
		p.volume_db = -80.0
		add_child(p)
		mus_players.append(p)


func music_stream(id: String) -> AudioStream:
	if not mus_streams.has(id):
		var d: Dictionary = Tuning.MUSIC.get(id, {})
		var st = load(String(d.get("file", ""))) if not d.is_empty() and ResourceLoader.exists(String(d.get("file", ""))) else null
		if st is AudioStreamOggVorbis:
			st.loop = true
			st.loop_offset = float(d.get("loop_start", 0.0))
		mus_streams[id] = st
	return mus_streams[id]


func music_want() -> String:
	if mus_players.is_empty() or music_vol <= 0.001:
		return ""
	if state in ["play", "dead", "pause", "replay"] and not tutorial and test_tpl.is_empty():
		if state == "play" and (madness_t > 0.0 or gauntlet_t > 0.0) and not mus_land_wins:
			return "madness"
		return land_music(run_m())
	return "midnight"


func land_music(m: float) -> String:
	if m >= Tuning.WATER_FROM_M and m < Tuning.WATER_TO_M:
		return "sunny"
	return String(Tuning.MUSIC_BY_LAND.get(Tuning.land_at(m), "midnight"))


func music_new_run() -> void:
	## D146 owner: fresh mode: the run's music starts at the strong part of each piece (crossfade)
	dj_new_run = true                  # D173 test (key 2)
	if not music_fresh or mus_players.is_empty():
		return
	mus_pos.clear()
	for id in Tuning.MUSIC:
		mus_pos[id] = float(Tuning.MUSIC[id].get("run_start", 0.0))
	if mus_ids[mus_front] != "":
		mus_ids[mus_front] = "_restart"     # update_music crossfades into the same piece from run_start


func update_music(delta: float) -> void:
	if state == "play":
		madness_t = maxf(madness_t - delta, 0.0)
	elif state != "pause":
		madness_t = 0.0
	if mus_players.is_empty():
		return
	# D159 owner: the music changes right where the land changes, even during Gauntlet / Madness
	if state == "play" and not tutorial:
		var lm := land_music(run_m())
		if mus_land != "" and lm != mus_land and (madness_t > 0.0 or gauntlet_t > 0.0):
			mus_land_wins = true
		mus_land = lm
	elif state not in ["pause", "dead", "replay"]:
		mus_land = ""
	if madness_t <= 0.0 and gauntlet_t <= 0.0:
		mus_land_wins = false
	if snd_test:
		dj_update(delta)
		music_duck(delta)
		mus_prev_state = state
		return
	var want := music_want()
	if want != mus_ids[mus_front]:
		# D159 owner: Play again / Home: a quick change (no slow 1.4 s blend); in a run: the smooth blend
		mus_fade_s = Tuning.MUSIC_FADE_QUICK_S if state != mus_prev_state else Tuning.MUSIC_FADE_S
		if want == mus_ids[1 - mus_front] and want != "" and (mus_players[1 - mus_front] as AudioStreamPlayer).playing:
			mus_front = 1 - mus_front                 # it was still fading out: bring it back
		else:
			var back := 1 - mus_front
			var old: AudioStreamPlayer = mus_players[back]
			if old.playing and mus_ids[back] != "":
				mus_pos[mus_ids[back]] = old.get_playback_position()
				old.stop()
			mus_front = back
			mus_ids[mus_front] = want
			mus_k[mus_front] = 0.0
			var st := music_stream(want) if want != "" else null
			var was: String = mus_ids[1 - mus_front]
			song_soft = was not in ["", "_restart", "madness"] and want not in ["", "madness"]
			song_cut[1 - mus_front] = minf(mus_lp.cutoff_hz, 20000.0)
			if st != null:
				old.stream = st
				# D163 owner: another song = from its quiet opening (it grows by itself), never two drums at once
				old.play(0.0 if song_soft else float(mus_pos.get(want, 0.0)))
	mus_prev_state = state
	var rate := delta / mus_fade_s
	for i in 2:
		var p: AudioStreamPlayer = mus_players[i]
		mus_k[i] = move_toward(mus_k[i], 1.0 if i == mus_front and mus_ids[i] != "" else 0.0, rate * (1.5 if i == mus_front and song_soft else 1.0))
		(song_lp[i] as AudioEffectLowPassFilter).cutoff_hz = 20000.0 if i == mus_front else maxf(song_cut[i] * pow(220.0 / song_cut[i], 1.0 - mus_k[i]), 220.0)
		if mus_k[i] <= 0.0:
			if p.playing:
				if mus_ids[i] != "":
					mus_pos[mus_ids[i]] = p.get_playback_position()
				p.stop()
			continue
		p.volume_db = Tuning.MUSIC_DB + linear_to_db(maxf(music_vol * sin(mus_k[i] * PI * 0.5), 0.0001))   # equal power: no hole in the middle
	music_duck(delta)


func music_duck(delta: float) -> void:
	# after a crash / in pause: the music steps back (quieter, muffled); in play: full and clear
	var duck := 0.0
	var cut := 20000.0
	if state == "dead":
		duck = -5.0
		cut = 1600.0
	elif state == "pause":
		duck = -7.0
		cut = 900.0
	elif state == "replay":                  # D163: the video keeps the run's own song; slow motion = far away
		duck = -5.0 if replay_is_slow() else -1.0
		cut = 1200.0 if replay_is_slow() else 20000.0
	var cur := AudioServer.get_bus_volume_db(mus_bus)
	AudioServer.set_bus_volume_db(mus_bus, move_toward(cur, duck, delta * 12.0))
	mus_lp.cutoff_hz = lerpf(mus_lp.cutoff_hz, cut, clampf(delta * 5.0, 0.0, 1.0))


var voice_on := Tuning.NEW_SOUNDS     # D163: the new short sounds (dev key V: off / on)
var later: Array = []            # D163: [seconds left, sound, pitch, db]: a sound that comes a moment after another


func voice(what: String, wait: float, db := 0.0) -> void:
	## Gappi's little voice (soft); Gapster / Gaplord: the same with a faint crystal ring
	if voice_on or (Tuning.GAPPI_SOUNDS and what in ["hit", "dizzy", "fall"]):
		later.append([wait, ("gappi_" if gappi_form() == 0 else "gapster_") + what, 1.0 + randf_range(-0.03, 0.03), db])


func play_later(delta: float) -> void:
	for e in later.duplicate():
		e[0] -= delta
		if e[0] <= 0.0:
			later.erase(e)
			play(e[1], e[2], e[3])


func play(id: String, pitch := 1.0, db := 0.0) -> void:
	if state in ["play", "dead"] and not id.begins_with("ui_") and not id.begins_with("mus_") and not id.begins_with("line_") and not id.begins_with("badge_") and replay_after_t <= Tuning.REPLAY_AFTER_S:
		replay_snd.append([id, pitch, db])      # D163: kept for the replay video
	var test: bool = snd_test and sfx_test.has(id)
	if not sound_on or not (test or sfx.has(id)) or players.is_empty():
		return
	var p: AudioStreamPlayer = players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = sfx_test[id] if test else sfx[id]
	p.pitch_scale = pitch * (float(DJ_KEY.get(mus_ids[mus_front], 1.0)) if test else 1.0)
	p.volume_db = SFX_DB.get(id, 0.0) + db + (float(SFX_TEST_DB.get(id, 0.0)) if test else 0.0)
	p.play()


# ================= D173 TEST (editor key 2, never for players): the new sound set + the DJ song change =================
# Song to song (a new land): the old song slows down like a record and sinks, a soft rise, the new song starts slow and low in its
# own calm build-up, speeds up to normal, and its beat drops. Crash: the song slows down and sinks; under the card the calm opening
# of song 1. Play again: song 1 starts slow in its build-up (no quick drums), rises, the beat comes in about 4 s later.
const DJ_BUILD := {"midnight": [[8.7, 12.7], [82.2, 86.28]], "glass_bell": [[12.0, 16.08]], "meridian": [[12.5, 16.54]],
	"sunny": [[1.4, 5.45]], "madness": [[11.7, 11.76]]}   # [start here, the beat drops here] seconds in the song
const DJ_KEY := {"madness": 1.0595, "sunny": 0.8909}      # the sounds are tuned to D; Madness is a half step up, Sunny is in C
const SFX_TEST_DB := {"gappi_dizzy": 4.0, "gapster_dizzy": 4.0, "badge_pop": 1.0}
const DJ_SINK_S := 1.5
var snd_test := false
var sfx_test := {}
var dj_key := ""                 # where we are: home / run:song / dead1 (just crashed) / dead2 (the card) / replay:song
var dj_new_run := false
var dj_dead_t := 0.0
var dj_run_pos := 0.0            # where the run's song was at the crash
var dj_turn := 0                 # song 1 has two build-ups: they take turns, so Play again is not always the same
var dj_beat := -1.0              # the beat drops here in the front song (-1 = none coming)
var dj_rose := false
var dj_move := [{}, {}]          # each player's move: rate, loudness, muffle from -> to
var dj_limit: AudioEffectHardLimiter


func set_sound_test(on: bool) -> void:
	snd_test = on
	voice_on = on or Tuning.NEW_SOUNDS
	dj_new_run = false
	dj_beat = -1.0
	dj_key = dj_place() if (mus_players[mus_front] as AudioStreamPlayer).playing or not dj_pending.is_empty() else ""
	if dj_limit == null:
		dj_limit = AudioEffectHardLimiter.new()       # loud moments together (Perfect + New Best) never crackle
		dj_limit.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, dj_limit)
	AudioServer.set_bus_effect_enabled(0, AudioServer.get_bus_effect_count(0) - 1, on)
	if not dj_pending.is_empty():
		(mus_players[mus_front] as AudioStreamPlayer).play(dj_pending[1])
		dj_pending = []
	for i in 2:
		dj_move[i] = {}
		(mus_players[i] as AudioStreamPlayer).pitch_scale = 1.0
		(song_lp[i] as AudioEffectLowPassFilter).cutoff_hz = 20000.0
	say("SOUND TEST: " + ("NEW" if on else "OLD"), Color(0.6, 1.0, 0.8))


func dj_place() -> String:
	var want := music_want()
	if want == "":
		return ""
	if tutorial or not test_tpl.is_empty():
		return "home"
	match state:
		"play", "pause":
			return "run:" + want
		"dead":
			return "dead1" if dj_dead_t < DJ_SINK_S else "dead2"
		"replay":
			return "replay:" + want
	return "home"


func dj_go(i: int, rate: Array, vol: Array, cut: Array, sec: float, vol_sec: float) -> void:
	## a player moves from (or "now") -> to: rate = speed and pitch together (a record), vol 0..1, cut = muffle in Hz
	var p: AudioStreamPlayer = mus_players[i]
	var now := [p.pitch_scale, mus_k[i], (song_lp[i] as AudioEffectLowPassFilter).cutoff_hz]
	var to := [rate, vol, cut]
	var m := {"t": 0.0, "sec": sec, "vol_sec": vol_sec}
	for n in 3:
		m[n] = [now[n] if to[n].size() == 1 else to[n][0], to[n][-1]]
	dj_move[i] = m


func dj_song(id: String, from: float, wait: float) -> void:
	## the other player gets this song (it starts after `wait` seconds) and becomes the front one
	var i := 1 - mus_front
	var p: AudioStreamPlayer = mus_players[i]
	p.stop()
	mus_front = i
	mus_ids[i] = id
	mus_k[i] = 0.0
	p.stream = music_stream(id)
	dj_move[i] = {}
	dj_pending = [wait, from] if p.stream != null else []


var dj_pending: Array = []       # [seconds left, position]: the front song has not started yet


func dj_build(id: String) -> float:
	## where the song's calm build-up starts; the beat that ends it is armed (a soft rise before it, a soft drop on it)
	var all: Array = DJ_BUILD.get(id, [[0.0, -1.0]])
	var b: Array = all[dj_turn % all.size()]
	if all.size() > 1:
		dj_turn += 1
	dj_beat = b[1] if b[1] - b[0] > 1.0 else -1.0
	dj_rose = false
	return b[0]


func dj_keep(i: int) -> void:
	if (mus_players[i] as AudioStreamPlayer).playing and mus_ids[i] != "":
		mus_pos[mus_ids[i]] = (mus_players[i] as AudioStreamPlayer).get_playback_position()


func dj_update(delta: float) -> void:
	dj_dead_t = dj_dead_t + delta if state == "dead" else (0.0 if state == "play" else dj_dead_t)
	var key := dj_place()
	if key != dj_key or dj_new_run:
		var was := dj_key
		var old := mus_front
		var id := key.get_slice(":", 1) if key.contains(":") else "midnight"
		var on: bool = mus_ids[old] == id and (mus_players[old] as AudioStreamPlayer).playing
		var from_home: bool = was == "home" and on
		dj_key = key
		dj_beat = -1.0
		dj_pending = []
		dj_keep(old)
		if key == "dead1":
			dj_run_pos = float(mus_pos.get(mus_ids[old], 0.0))
		if key == "":
			dj_go(old, [1.0], [0.0], [20000.0], 0.3, 0.3)
		elif key == "dead1":                                   # crash: the record slows down and sinks
			dj_go(old, [0.42], [0.0], [420.0], 1.15, DJ_SINK_S - 0.1)
		elif key == "dead2":                                   # the card: song 1's calm opening, slow and far away
			dj_go(old, [0.42], [0.0], [420.0], 0.3, 0.3)
			dj_song("midnight", 0.0, 0.0)
			dj_go(mus_front, [0.8, 0.86], [0.0, 1.0], [20000.0, 20000.0], 3.0, 2.2)
		elif key.begins_with("replay"):                        # the replay: the run's own song, a few seconds before the crash
			dj_go(old, [1.0], [0.0], [600.0], 0.4, 0.4)
			dj_song(id, maxf(dj_run_pos - 6.0, 0.0), 0.0)
			dj_go(mus_front, [1.0, 1.0], [0.0, 1.0], [20000.0, 20000.0], 0.4, 0.5)
		elif from_home or key == "home" and on and not was.begins_with("run"):
			dj_go(old, [1.0], [1.0], [20000.0], 1.6, 0.8)        # the same song just goes on
		elif key == "home":
			dj_go(old, [0.5], [0.0], [420.0], 1.2, 1.3)
			dj_song("midnight", 0.0, 0.8)
			dj_go(mus_front, [0.8, 1.0], [0.0, 1.0], [1200.0, 20000.0], 2.0, 1.5)
		elif dj_new_run or was in ["", "home"]:                # Play again: slow start in the build-up, up to speed, then the beat
			dj_go(old, [0.6], [0.0], [420.0], 0.45, 0.45)
			dj_song(id, dj_build(id), 0.05)
			dj_go(mus_front, [0.55, 1.0], [0.0, 1.0], [700.0, 20000.0], 2.0, 0.6)
		elif not was.begins_with("run"):                       # an extra life: the run's song winds up again from where it was
			dj_go(old, [0.6], [0.0], [420.0], 0.4, 0.4)
			dj_song(id, dj_run_pos, 0.05)
			dj_go(mus_front, [0.55, 1.0], [0.0, 1.0], [700.0, 20000.0], 1.4, 0.5)
		elif id == "madness":                                  # Madness: the song spins up and Madness bursts in on its beat
			dj_go(old, [1.3], [0.0], [20000.0], 0.45, 0.45)
			dj_song(id, dj_build(id), 0.35)
			dj_go(mus_front, [0.85, 1.0], [0.0, 1.0], [20000.0, 20000.0], 0.35, 0.15)
		elif was == "run:madness" and mus_pos.has(id):         # Madness is over: it sinks, the land's song goes on
			dj_go(old, [0.5], [0.0], [420.0], 1.2, 1.3)
			dj_song(id, float(mus_pos.get(id, 0.0)), 0.7)
			dj_go(mus_front, [0.7, 1.0], [0.0, 1.0], [900.0, 20000.0], 1.5, 0.9)
		else:                                                  # a new land: song 1 -> 2 -> 3
			dj_go(old, [0.45], [0.0], [380.0], 1.5, 1.7)
			dj_song(id, dj_build(id), 1.0)
			dj_go(mus_front, [0.7, 1.0], [0.0, 1.0], [800.0, 20000.0], 1.8, 1.4)
		dj_new_run = false
	if not dj_pending.is_empty():
		dj_pending[0] -= delta
		if dj_pending[0] <= 0.0:
			(mus_players[mus_front] as AudioStreamPlayer).volume_db = -80.0
			(mus_players[mus_front] as AudioStreamPlayer).pitch_scale = dj_move[mus_front][0][0]
			(mus_players[mus_front] as AudioStreamPlayer).play(dj_pending[1])
			dj_pending = []
	for i in 2:
		var p: AudioStreamPlayer = mus_players[i]
		var m: Dictionary = dj_move[i]
		if not m.is_empty() and (i != mus_front or dj_pending.is_empty()):
			m["t"] += delta
			var e := smoothstep(0.0, 1.0, float(m["t"]) / float(m["sec"]))
			p.pitch_scale = maxf(lerpf(m[0][0], m[0][1], e), 0.05)
			mus_k[i] = lerpf(m[1][0], m[1][1], smoothstep(0.0, 1.0, float(m["t"]) / float(m["vol_sec"])))
			(song_lp[i] as AudioEffectLowPassFilter).cutoff_hz = float(m[2][0]) * pow(float(m[2][1]) / float(m[2][0]), e)
			if m["t"] >= maxf(m["sec"], m["vol_sec"]):
				dj_move[i] = {}
				if mus_k[i] <= 0.0:
					p.stop()
		p.volume_db = Tuning.MUSIC_DB + linear_to_db(maxf(music_vol * sin(mus_k[i] * PI * 0.5), 0.0001))
	if dj_beat > 0.0 and dj_pending.is_empty() and state == "play":
		var at := (mus_players[mus_front] as AudioStreamPlayer).get_playback_position()
		if not dj_rose and dj_beat - at <= 2.08:
			dj_rose = true
			play("mus_rise", 1.0, linear_to_db(maxf(music_vol, 0.01)))
		if at >= dj_beat:
			dj_beat = -1.0
			play("mus_land", 1.0, linear_to_db(maxf(music_vol, 0.01)))


# ================= drawing =================
# D166: how the camera moves (dev key F9, to compare on each device):
# 0 = whole pixels (since D151): steps like 17, 18, 18, 17 px (the true step is 17.4) = a small uneven rhythm
# 1 = smooth: no rounding, every step exactly 17.4 px (pictures may look a hair softer)
# 2 = even steps: the zoom breathes by at most 3% so every step is exactly whole pixels (17, 17, 17...)
var cam_mode := Tuning.CAM_MODE
var even_k := 1.0


func zoom_by_distance() -> float:
	## D167 owner idea: a little wider view far into a run (each step eased over ZOOM_STEP_M metres, nobody notices)
	var k := 1.0
	if state in ["play", "dead", "pause"] and not tutorial:
		for z in Tuning.ZOOM_STEPS:
			k += float(z[1]) * smoothstep(float(z[0]), float(z[0]) + Tuning.ZOOM_STEP_M, run_m())
	return k


func screen_hz() -> float:
	var hz := DisplayServer.screen_get_refresh_rate()
	return hz if (hz == hz and hz >= 30.0 and hz <= 500.0) else 60.0     # unknown (some browsers / test screens): 60


func update_even_steps(delta: float) -> void:
	if cam_mode != 2 or state != "play":
		even_k = move_toward(even_k, 1.0, delta * 0.05)
		return
	var size := get_viewport_rect().size
	var hz := screen_hz()
	var step := speed * size.y / (view_h * (1.0 - zoom_kick)) * px_k / hz      # real screen pixels per frame
	if step < 2.0:
		even_k = move_toward(even_k, 1.0, delta * 0.05)
		return
	var target := maxf(round(step * even_k), 1.0) / step
	if absf(target - 1.0) > 0.035:
		target = maxf(round(step), 1.0) / step
	even_k = move_toward(even_k, target, delta * 0.08)


var frame_ms: Array = []         # D165: the last 3 s of frame times (dev F3 graph)


func draw_frame_graph(size: Vector2) -> void:
	## D165: is the movement even on this device? One bar per frame (3 s). Green = on time, red = a late frame
	## (a jerk the eye sees). Also the screen's Hz, vsync, window mode and the graphics driver.
	var hz := screen_hz()
	var want := 1000.0 / hz
	var x0 := size.x - 380.0
	var y0 := size.y - 70.0
	draw_rect(Rect2(x0 - 6, y0 - 62, 370, 74), Color(0, 0, 0, 0.45))
	draw_line(Vector2(x0, y0 - want * 1.5), Vector2(x0 + 360, y0 - want * 1.5), Color(1, 1, 1, 0.25), 1.0)
	var late := 0
	for i in frame_ms.size():
		var ms: float = frame_ms[i]
		var bad := ms > want * 1.5
		if bad:
			late += 1
		draw_line(Vector2(x0 + i * 2, y0), Vector2(x0 + i * 2, y0 - minf(ms * 1.5, 60.0)), Color(1, 0.3, 0.3) if bad else Color(0.4, 1, 0.5, 0.8), 2.0)
	var vs: int = DisplayServer.window_get_vsync_mode()
	var mode: int = DisplayServer.window_get_mode()
	var drv := RenderingServer.get_current_rendering_driver_name() if RenderingServer.has_method("get_current_rendering_driver_name") else "?"
	text_l("screen %d Hz  late frames %d / 3 s  vsync %s  %s  %s" % [int(hz), late, ["off", "on", "adaptive", "mailbox"][clampi(vs, 0, 3)],
		"FULL" if mode >= DisplayServer.WINDOW_MODE_FULLSCREEN else "window", drv], Vector2(x0, y0 - 50), 13, Color(1, 1, 1, 0.85))
	text_l("F9 camera: %s   F10 vsync   F11 full screen" % ["whole px", "smooth", "even"][cam_mode], Vector2(x0, y0 + 2), 12, Color(1, 1, 1, 0.5))


func _process(delta: float) -> void:
	frame_ms.append(delta * 1000.0)
	update_even_steps(delta)
	if frame_ms.size() > 180:
		frame_ms.pop_front()
	if state == "replay":
		replay_t += delta
		replay_play_sounds()
		if replay_t >= replay_duration():
			replay_t = replay_duration()      # D150: the card stays (last frame); its buttons decide
			replay_hold_t += delta
			if shot_dir != "" and replay_hold_t > 1.3:
				end_replay()                  # checking tool: one picture of the held card, then on
		else:
			replay_hold_t = 0.0
	if shot_dir != "":
		shots(delta)
	android_focus_check(delta)
	# A17: on PC the mouse cursor hides while you play (it is back in every menu)
	var hide_mouse := state == "play" and not DisplayServer.is_touchscreen_available()
	var want := Input.MOUSE_MODE_HIDDEN if hide_mouse else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want
	update_sky_fx(delta)
	update_music(delta)
	play_later(delta)
	if state == "play":
		if tip_t >= 0.0:
			tip_t = tip_t + delta if tip_t < Tuning.TIP_S else -1.0
			if tip_t > 0.3 and obstacle_soon(1.0):
				tip_t = maxf(tip_t, Tuning.TIP_S - 0.5)      # D149 owner: tips only before the first obstacle (fade out)
		if form_chip_t >= 0.0:
			form_chip_t = form_chip_t + delta if form_chip_t < 2.5 else -1.0
	reward_t += delta
	var on_page := rail_mode and state in RAIL_PAGES
	rail_k = move_toward(rail_k, 1.0 if on_page else 0.0, delta * 3.2)
	rail_det_k = move_toward(rail_det_k, 1.0 if (on_page and rail_sel != "") else 0.0, delta * 4.0)
	rail_open_t += delta
	rail_det_t += delta
	if daily_claim_t >= 0.0:
		daily_claim_t += delta
		if daily_claim_t > 1.6:
			daily_claim_t = -1.0
			daily_show = false
	if state == "dead" and dead_t > 0.6 and not tutorial and unlock_pending == "" and not prog.queue.is_empty():
		if not reward_heard:
			reward_heard = true
			reward_sound(prog.queue[0])
	else:
		reward_heard = false
	# D94 menus
	if state != ui_state_was:
		ui_state_was = state
		ui_t = 0.0
	ui_t += delta
	if state == "loading":
		loading_t += delta
		if loading_t > Tuning.LOADING_S:
			after_loading()
	if blur_rect != null:
		blur_rect.visible = blur_on()
		blur_rect.size = get_viewport_rect().size
	# D86 smart zoom: closer when slow, further out at speed (smooth)
	var zk := clampf((speed - 9.0) / 7.0, 0.0, 1.0)
	var zw := lerpf(Tuning.ZOOM_NEAR_H, Tuning.ZOOM_FAR_H, zk) * zoom_by_distance()
	if not calm_on or absf(zw - zoom_goal) > 0.3 or zoom_goal > zw + 0.01 or zk >= 1.0:
		zoom_goal = zw                     # D163: the zoom rests, then takes one soft step (it used to creep every frame)
	view_h = move_toward(view_h, zoom_goal, Tuning.ZOOM_RATE * delta * (clampf(absf(zoom_goal - view_h) / 0.12, 0.15, 1.0) if calm_on else 1.0))
	zoom_kick = move_toward(zoom_kick, Tuning.NEAR_MISS_ZOOM if slowmo_t > 0.0 else 0.0, delta * (0.4 if slowmo_t > 0.0 else 0.2))
	kick = kick.move_toward(Vector2.ZERO, delta * 60.0)
	var keep_fx: Array = []
	for f in fx:
		f["t"] += delta
		if f["t"] < f["life"]:
			keep_fx.append(f)
	fx = keep_fx
	# visual-only updates (keep animating on the death screen)
	var pdelta := delta
	if state == "dead":
		# step 2: the crash freezes for a moment, then plays in slow motion
		pdelta = 0.0 if dead_t < Tuning.DEATH_FREEZE else (delta * 0.25 if dead_t < Tuning.DEATH_SLOW_S else delta)
	var keep: Array = []
	for q in particles:
		q["t"] += pdelta
		q["vy"] -= 9.0 * pdelta
		q["x"] += q["vx"] * pdelta
		q["y"] += q["vy"] * pdelta
		if q["t"] < q["life"]:
			keep.append(q)
	particles = keep
	var keep2: Array = []
	for q in popups:
		q["t"] += delta
		q["y"] += 0.9 * delta
		if q["t"] < 0.9:
			keep2.append(q)
	popups = keep2
	squash = move_toward(squash, 0.0, delta * 1.6)
	belly_t = move_toward(belly_t, 0.0, delta)
	if victory_t >= 0.0:
		victory_t += delta
		if victory_t > 0.8:
			victory_t = -1.0
	shake = move_toward(shake, 0.0, delta * 2.2)
	if state == "play" and on_ground:
		leg_t += speed * delta
	queue_redraw()


func draw_death_marks(v: Dictionary) -> void:
	## step 5 (owner): a see-through, cold-white dizzy Gappi on the track where you crashed in your last
	## 3 runs ("I died HERE... not this time"). Only during play, never in the tutorial.
	if tutorial or state != "play" or spr_meta.is_empty():
		return
	var size: Vector2 = v["size"]
	var art_ppm: float = spr_meta["art_ppm"]
	var k: float = float(v["ppm"]) / art_ppm
	for i in death_marks.size():
		var dm: Dictionary = death_marks[i]
		var wx: float = origin + float(dm["m"])
		var at := w2s(v, wx, 0.0)
		if at.x < -100.0 or at.x > size.x + 100.0 or wx < px - 3.0:
			continue
		var fr: String = dm.get("pick", "dazed")
		if not spr.has(fr):
			continue
		var m: Dictionary = spr_meta["sprites"][fr]
		var a: Dictionary = m["anchor"]
		if a["on"] == "belly":
			at = w2s(v, wx, float(spr_meta["belly_y_m"]))
		var newest := i == death_marks.size() - 1
		# owner's choice (option C): a dark shadow of the dizzy Gappi with a red glow, "YOU DIED HERE  66 m"
		var al := 1.0 if newest else 0.6
		var rect := Rect2(Vector2(-float(a["x"]), -float(a["y"])), Vector2(float(m["w"]), float(m["h"])))
		var pulse := 0.75 + 0.25 * sin(float(Time.get_ticks_msec()) / 260.0 + i)
		for gs in [1.16, 1.1, 1.05]:
			wxf(shake_off + at, 0.0, Vector2(k, k) * gs)
			draw_texture_rect(spr[fr], rect, false, Color(1.0, 0.25, 0.3, 0.4 * al * pulse))   # D148: stronger (was 0.22)
		wxf(shake_off + at, 0.0, Vector2(k, k))
		draw_texture_rect(spr[fr], rect, false, Color(0.1, 0.05, 0.14, 0.82 * al))
		wxf(shake_off)
		var lp := w2s(v, wx, 1.65)
		var label := ("YOU DIED HERE  %d m" if newest else "%d m") % int(dm["m"])
		var lsz := 24 if newest else 19              # D148 owner: easier to read (was 20 / 16)
		for o2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			text(label, lp + o2, lsz, Color(0.05, 0.02, 0.08, 0.85 * al))
		text(label, lp, lsz, Color(1.0, 0.5, 0.5, al))


func surface_at(x: float) -> float:
	## owner: where the BEST flag and the marks stand: the ground (0) where there is ground; over a gap the
	## highest bridge / brick top there (the low bridges Gappi runs on); NAN = nothing to stand on
	var gap := pit_at(x)
	if gap.is_empty():
		return 0.0
	var best_y := NAN
	for o in objs:
		if o["t"] == "block" and not o.get("gone", false) and x >= float(o["x"]) and x <= float(o["x"]) + float(o["w"]):
			var top := float(o["y1"])
			if top <= 0.05 and (is_nan(best_y) or top > best_y):
				best_y = top
	return best_y


func pit_at(x: float) -> Dictionary:
	for o in objs:
		if o["t"] == "pit" and x >= float(o["x"]) and x <= float(o["x"]) + float(o["w"]):
			return o
	return {}


func draw_coin_trail(v: Dictionary) -> void:
	## D161 owner: Gold skin: small spinning gold coins fall behind Gappi while he runs
	if state != "play" or tutorial or not perk().get("coin_trail", false) or not wtex.has("coin_0"):
		return
	var ppm := float(v["ppm"])
	for i in 6:
		var age := fmod(run_time * 1.6 + float(i) / 6.0, 1.0)          # 0 new .. 1 gone
		var x := px + Tuning.HITBOX_W * 0.3 - age * 1.6
		var y := ry + 0.55 + sin(float(i) * 2.3) * 0.18 - age * 0.25
		var cf: Texture2D = wtex["coin_%d" % ((int(run_time * 12.0) + i) % coin_frames())]
		var hh := Tuning.COIN_R * ppm * 1.1 * (1.0 - age * 0.5)
		var ww := hh * cf.get_size().x / cf.get_size().y
		var cp := w2s(v, x, y)
		draw_texture_rect(cf, Rect2(cp - Vector2(ww, hh) * 0.5, Vector2(ww, hh)), false, Color(1, 1, 1, 0.55 * (1.0 - age)))


func draw_combo_trail(v: Dictionary) -> void:
	## A5: at combo x3+ soft copies of Gappi's own picture follow him; at x5 (overdrive) they turn purple
	## and a purple glow surrounds him. Nothing during the tutorial or after a crash.
	if state != "play" or tutorial or combo < 3 or spr_meta.is_empty() or not (Tuning.COMBO_TRAIL or show_debug):
		trail.clear()
		return
	var fr := runner_frame()
	if not spr.has(fr):
		return
	var ra := runner_art(fr)
	var m: Dictionary = ra["m"]
	var a: Dictionary = m["anchor"]
	var k: float = float(v["ppm"]) / float(ra["ppm"])
	var over := combo >= 5
	var col := Color(0.75, 0.5, 1.0) if over else Color(1.0, 0.85, 0.45)
	var cx := px + Tuning.HITBOX_W * 0.5
	var y := ry + float(ra["belly"]) if a["on"] == "belly" else ry
	var rect := Rect2(Vector2(-float(a["x"]), -float(a["y"])), Vector2(float(m["w"]), float(m["h"])))
	var n := 4 if over else 3
	for i in range(n, 0, -1):
		var back := float(i) * (0.32 if over else 0.26)
		var at := w2s(v, cx - back, y)
		wxf(shake_off + at, 0.0, Vector2(k, k))
		draw_texture_rect(ra["tex"], rect, false, Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, (0.34 if over else 0.24) * (1.0 - float(i - 1) / float(n))))
		wxf(shake_off)


func draw_best_marker(v: Dictionary) -> void:
	## owner: ONE best: a dashed line on the ground's front edge for the last 50 m (gold, red for the last
	## 10 m); at 0 a red line painted on the ground and the glowing green BEST pennant
	var ppm: float = v["ppm"]
	var size: Vector2 = v["size"]
	var bx: float = origin + best_m
	# D148 owner: no number marks: a dashed line along the ground's front edge for the last 50 m before
	# your best (gold, red for the last 10 m), lying on the edge like a painted road line
	var dash := 0.7
	var gapm := 0.45
	var xm := bx - 50.0
	while xm < bx - 0.05:
		var xe := minf(xm + dash, bx)
		var sy := surface_at(xm)
		if not is_nan(sy) and sy == 0.0 and not is_nan(surface_at(xe)):
			var a1 := w2s(v, xm + 0.2, 0.13)     # D148 owner: on the FAR edge of the ground top, all red
			var a2 := w2s(v, xe + 0.2, 0.13)
			if a2.x > -10.0 and a1.x < size.x + 10.0:
				var col := Color(1.0, 0.25, 0.33)
				draw_line(a1, a2, Color(col.r, col.g, col.b, 0.3), 9.0)
				draw_line(a1, a2, col, 4.0)
		xm += dash + gapm
	var fy := surface_at(bx)
	if is_nan(fy):
		bx = float(pit_at(bx)["x"]) - 0.35      # nothing under it: the flag stands on the edge before the gap
		fy = 0.0
	var bp := w2s(v, bx, fy)
	if bp.x < -200.0 or bp.x > size.x + 30.0:
		return
	# the red line lies ON the surface (ground or bridge, any thickness): a short glowing stripe on top
	var lw := 0.9 * ppm
	draw_rect(Rect2(bp + Vector2(-lw * 0.5, -7), Vector2(lw, 9)), Color(1.0, 0.2, 0.3, 0.3))
	draw_rect(Rect2(bp + Vector2(-lw * 0.5, -4), Vector2(lw, 4)), Color(1.0, 0.25, 0.35, 0.95))
	# the green pennant on a glowing pole
	var top := bp + Vector2(0, -2.6 * ppm)
	draw_line(bp, top, Color(0.5, 1.0, 0.65, 0.25), 8.0)
	draw_line(bp, top, Color(0.6, 1.0, 0.72), 3.0)
	var fw := 1.45 * ppm
	var fh := 0.55 * ppm
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(fw, 0.12 * fh), top + Vector2(fw * 0.86, fh * 0.55), top + Vector2(fw, fh), top + Vector2(0, fh * 0.82)]), Color(0.3, 0.86, 0.5, 0.95))
	text("BEST", top + Vector2(fw * 0.45, fh * 0.45), 17, Color(0.04, 0.2, 0.1))


func draw_fx_list(v: Dictionary) -> void:
	## step 2: rings (Perfect, CLOSE!, SNAP), the throw comet and the wall flash
	var ppm: float = v["ppm"]
	for f in fx:
		var k: float = f["t"] / f["life"]
		match f["k"]:
			"ring":
				var c: Color = f["col"]
				c.a = 0.9 * (1.0 - k)
				var rr: float = lerpf(f["r0"], f["r1"], 1.0 - (1.0 - k) * (1.0 - k)) * ppm
				draw_arc(w2s(v, f["x"], f["y"]), rr, 0.0, TAU, 40, c, 4.0 * (1.0 - k) + 1.0, true)
			"flash":
				var r := wrect(v, f["x"], f["y"], f["w"], Tuning.WALL_H)
				draw_rect(r, Color(1, 1, 1, 0.55 * (1.0 - k)))


func shots(delta: float) -> void:
	## --shots=DIR: start, play with the autopilot, save a picture every 1.2 s and around each crash
	shot_t += delta
	if shot_state != "":
		if not OS.get_cmdline_user_args().has("--daily") and daily_day == "":
			daily_day = Time.get_date_string_from_system()      # checking tool: no calendar unless --daily
		if shot_t > 0.4 and state != shot_state:
			if shot_state == "dead":
				begin()
				origin = px - 37.0
				die("BONK - no hole", null)
				prog.queue.clear()
				unlock_pending = ""
				for a in OS.get_cmdline_user_args():
					if a == "--club-card":                       # D154 test picture: the 1,500 m surprise
						prog.queue.append({"kind": "club", "art": "", "title": Tuning.CLUB_LINES[0], "tier": "epic",
							"sub": "Gift: +%d gold cells on these power-ups. For good." % Tuning.CLUB_GIFT_CELLS, "coins": 0})
					if a.begins_with("--reward-tier="):          # D132 test picture: a badge popup of this tier
						var bd: Dictionary = prog.badge("gauntlet")
						prog.queue.append({"kind": "badge", "badge": "gauntlet", "level": 1, "art": prog.art(bd, 1),
							"tier": a.substr(14), "title": bd["names"][1], "sub": bd["name"], "coins": 400, "count": 2, "total": 3})
					if a.begins_with("--line-id="):
						var g: Dictionary = Lines.group(a.substr(10))
						go_line = {"text": String(g["lines"][0]).replace("{gap}", "12").replace("{goal}", "1,000"), "box": g["box"], "col": g["col"], "id": g["id"], "fx": 0}
			else:
				state = shot_state
				if not OS.get_cmdline_user_args().has("--daily"):
					daily_day = Time.get_date_string_from_system()
				else:
					daily_day = ""
				prog.new_day_check(best_m)               # checking tool: today's challenges exist
				if shot_state in RAIL_PAGES and not rail_mode:
					# checking tool: --shot-state=shop --rail-tab=1 --rail-sel=magnet
					open_rail(shot_state)
					for a2 in OS.get_cmdline_user_args():
						if a2.begins_with("--rail-tab="):
							rail_pick_tab(int(a2.substr(11)))
					for a2 in OS.get_cmdline_user_args():
						if a2.begins_with("--rail-sel="):
							rail_sel = a2.substr(11)
							rail_det_t = 0.0
		if OS.get_cmdline_user_args().has("--seq") and shot_t > 1.0 and shot_t < 2.6:
			get_viewport().get_texture().get_image().save_png("%s/seq_%03d.png" % [shot_dir, shot_n])
			shot_n += 1
		if shot_t > 2.7:
			get_viewport().get_texture().get_image().save_png("%s/state_%s.png" % [shot_dir, shot_state])
			get_tree().quit()
		return
	if state == "ready" and shot_t > 0.5:
		var sm := 0.0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--start-m="):
				sm = float(a.substr(10))     # checking tool: start the pictured runs at this distance
		if sm > 0.0:
			start_at_m(sm)
		else:
			begin()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--power="):
				for k in a.substr(8).split(","):
					activate_power(k)
			if a == "--orb-now":
				take_orb()                       # checking tool: the orb effect from the start (with --orb=NAME)
	var due := false
	var shot_dt := 1.2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-dt="):
			shot_dt = maxf(float(a.substr(10)), 0.05)      # checking tool: pictures more often
	if state == "play" and fmod(shot_t, shot_dt) < delta:
		due = true
	if state == "replay" and (fmod(replay_t, 0.6) < delta or (replay_hold_t > 1.0 and replay_hold_t - delta <= 1.0)):
		due = true
	if state == "dead" and OS.get_cmdline_user_args().has("--revive") and dead_t > 0.6 and lives_used == 0:
		revive()                           # checking tool: the extra life (pictures follow every 1.2 s)
	if state == "dead":
		for when in [0.15, 0.5, 1.4]:
			if dead_t >= when and dead_t - delta < when:
				due = true
		if dead_t > 1.5:
			shot_dead += 1
			if shot_dead >= 3:
				get_tree().quit()
				return
			start_run()
	if due:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/s%03d_%s.png" % [shot_dir, shot_n, state])
		shot_n += 1
	if shot_t > 90.0:
		get_tree().quit()


func after_loading() -> void:
	## B5: a brand-new player goes straight from loading into the run (the tutorial); home comes later
	if not tutorial_done and test_tpl.is_empty() and shot_dir == "":
		start_tutorial()
	else:
		state = "ready"


func is_portrait() -> bool:
	var sz := get_viewport_rect().size
	return sz.y > sz.x * 1.05


func view() -> Dictionary:
	var size := get_viewport_rect().size
	var ppm := size.y / (view_h * (1.0 - zoom_kick))
	if cam_mode == 2:
		ppm *= even_k
	# D151 owner "full clear at high speed": the camera moves in whole screen pixels (real pixels, after the
	# window's stretch), so every picture sits on the same pixel grid each frame: no soft/sharp flicker
	var k := absf(get_viewport().get_final_transform().y.y)
	px_k = k if k > 0.01 else 1.0
	var cam: float = px - Tuning.RUNNER_FRAC * size.x / ppm
	if cam_mode != 1:
		cam = round(cam * ppm * px_k) / (ppm * px_k)
	# D168 owner "the world moves up and down": the ground line stays put on screen while the view zooms
	# (it was tied to the zoom: 1 px steps up / down ~2 times a second). Same line as the background's.
	var gy: float = round((size.y - Tuning.VIEW_BELOW_M * size.y / Tuning.ZOOM_NEAR_H) * px_k) / px_k
	return {"size": size, "ppm": ppm, "gy": gy, "cam": cam}


func w2s(v: Dictionary, x: float, y: float) -> Vector2:
	return Vector2((x - v["cam"]) * v["ppm"], v["gy"] - y * v["ppm"])


func wrect(v: Dictionary, x: float, y: float, w: float, h: float) -> Rect2:
	## D151: pictures start and end on whole screen pixels (crisp edges; pieces side by side still meet)
	if cam_mode == 1:
		var p1 := w2s(v, x, y + h)
		return Rect2(p1, w2s(v, x + w, y) - p1)
	var p := (w2s(v, x, y + h) * px_k).round()
	var e := (w2s(v, x + w, y) * px_k).round()
	return Rect2(p / px_k, (e - p) / px_k)


func text(s: String, center: Vector2, sz: int, col: Color) -> void:
	if world_flip:
		# D149: words in the flipped world stay readable: drawn upright at the flipped place
		var fp := cur_xf * center
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_string(font, Vector2(fp.x - 600, fp.y + sz * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, 1200, sz, col)
		draw_set_transform_matrix(cur_xf)
		return
	draw_string(font, Vector2(center.x - 600, center.y + sz * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, 1200, sz, col)


func text_l(s: String, pos: Vector2, sz: int, col: Color) -> void:
	draw_string(font, Vector2(pos.x, pos.y + sz * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _draw() -> void:
	## D149 smooth movement: the game moves 120 times a second, the screen draws at its own rate (60, 90,
	## 120 or uneven on the web). Drawing the runner and the camera between the last two ticks keeps the
	## motion even (no stutter, so walls and coins stay sharp at speed).
	if menu_covers():
		return                          # D94: a full-screen menu picture is on top
	if state == "replay":
		draw_replay()
		return
	var keep_px := px
	var keep_ry := ry
	if state == "play" and absf(px - prev_px) < 3.0 and absf(ry - prev_ry) < 3.0:
		var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
		px = lerpf(prev_px, px, f)
		ry = lerpf(prev_ry, ry, f)
	draw_world_and_hud()
	px = keep_px
	ry = keep_ry


func draw_world_and_hud() -> void:
	var v := view()
	var size: Vector2 = v["size"]
	var ppm: float = v["ppm"]
	shake_off = Vector2.ZERO
	update_world_xf(size)
	if shake > 0.0 or kick != Vector2.ZERO:
		# step 2: smooth trauma shake (grows with its square) + a directional punch
		var tt := float(Time.get_ticks_msec()) / 1000.0
		var tr := minf(shake, 1.0)
		shake_off = Vector2(sin(tt * 53.0) + 0.5 * sin(tt * 31.0), cos(tt * 47.0) + 0.5 * cos(tt * 29.0)) * 0.67 * tr * tr * 22.0 + kick
	wxf(shake_off)
	if wtex.has("bg_sky"):
		draw_background(v)                     # D87: sky, hills, floating islands, shooting stars
	else:
		# sky + far skyline
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.12, 0.24))
		draw_rect(Rect2(0, size.y * 0.45, size.x, size.y * 0.55), Color(0.22, 0.16, 0.28))
		var off := fmod(v["cam"] * 0.25 * ppm, 260.0)
		for i in range(-1, int(size.x / 260.0) + 2):
			var bx := i * 260.0 - off
			draw_rect(Rect2(bx + 30, v["gy"] - 230, 140, 230), Color(0.18, 0.15, 0.3))
			draw_rect(Rect2(bx + 80, v["gy"] - 300, 60, 80), Color(0.18, 0.15, 0.3))
	# (owner, option D: no wind / speed lines; the parallax and Gappi's run carry the speed)

	# ground with pits
	var gx: float = v["cam"]
	var right: float = v["cam"] + size.x / ppm
	var pits: Array = []
	for o in objs:
		if o["t"] == "pit":
			pits.append(o)
	var cur: float = gx
	var after_pit := false
	for p in pits:
		draw_pit(v, p)
		if p["x"] > cur:
			draw_ground_split(v, cur, p["x"], after_pit, true)
		if p["x"] + p["w"] > cur:
			cur = p["x"] + p["w"]
			after_pit = true
	if cur < right:
		draw_ground_split(v, cur, right, after_pit, false)

	# pieces
	var target: Dictionary = find_target() if state == "play" else {}
	for o in objs:
		if o["t"] == "wall":
			draw_wall(v, o, is_same(o, target))
			if not o["broken"] and not wtex.is_empty() and not (new_walls and pillar_for(o) != ""):
				# option D: a thin bright edge on the wall's front and top so it reads at any speed
				var wb := float(o.get("base", 0.0)) + float(o.get("drop_y", 0.0))
				var p0 := w2s(v, o["x"], wb)
				var p1 := w2s(v, o["x"], wb + Tuning.WALL_H)
				var ec := Color(1, 1, 1)
				if o.get("gold", false):
					# A9: a gold wall: warm gold over the wall, a thick pulsing gold edge
					ec = Color(1.0, 0.8, 0.3)
					var pul := 0.7 + 0.3 * sin(float(Time.get_ticks_msec()) / 140.0)
					draw_rect(wrect(v, o["x"], wb, o["w"], Tuning.WALL_H), Color(1.0, 0.75, 0.2, 0.22 * pul))
					draw_line(p0, p1, Color(1.0, 0.8, 0.3, 0.3 * pul), 16.0)
				draw_line(p0, p1, Color(ec.r, ec.g, ec.b, 0.16), 8.0)
				draw_line(p0, p1, Color(ec.r, ec.g, ec.b, 0.75), 2.0 if not o.get("gold", false) else 3.5)
				draw_line(p1, w2s(v, o["x"] + o["w"], wb + Tuning.WALL_H), Color(ec.r, ec.g, ec.b, 0.55), 2.0)
		elif o["t"] == "hurdle" and wtex.has("hurdle_crystal"):
			draw_hurdle_art(v, o)
		elif o["t"] == "hurdle":
			var c := Color(0.95, 0.75, 0.2)
			var hb2: float = o.get("base", 0.0)
			draw_rect(wrect(v, o["x"], hb2, o["w"], Tuning.HURDLE_H), c)
			draw_rect(wrect(v, o["x"], hb2 + 0.28, o["w"], 0.08), Color(0.15, 0.12, 0.1))
		elif o["t"] == "spring" and wtex.has("spring_down"):
			draw_spring_art(v, o)
		elif o["t"] == "spring":
			# D68: spring pad: a squashed coil and a green plate (pops up when it fires)
			var push: float = o["push"]
			var ph := Tuning.SPRING_H + push * 0.6
			var sy0: float = o["y"]
			draw_rect(wrect(v, o["x"] + 0.1, sy0, o["w"] - 0.2, ph * 0.6), Color(0.3, 0.3, 0.35))
			var zz := PackedVector2Array()
			for i in 7:
				zz.append(w2s(v, o["x"] + 0.2 + (o["w"] - 0.4) * (0.15 if i % 2 == 0 else 0.85), sy0 + ph * i / 6.0))
			draw_polyline(zz, Color(0.75, 0.75, 0.8), 3.0)
			draw_rect(wrect(v, o["x"], sy0 + ph, o["w"], 0.08), Color(0.35, 1.0, 0.55))
		elif o["t"] == "block" and wtex.has("brick_stone"):
			draw_block_art(v, o)
		elif o["t"] == "block":
			var br := wrect(v, o["x"], o["y0"], o["w"], o["y1"] - o["y0"])
			if o["solid"]:
				draw_rect(br, Color(0.45, 0.4, 0.42))
				draw_rect(Rect2(br.position, Vector2(br.size.x, 4)), Color(0.7, 0.65, 0.6))
			elif o.get("crumble", false):
				# D68: crumbling brick: cracked, shakes once stood on, then falls apart
				if o.get("gone", false):
					var fall: float = o.get("fall", 0.0)
					if fall < 0.6:
						for i in 4:
							var cx: float = o["x"] + o["w"] * (i + 0.5) / 4.0
							var cy: float = o["y1"] - 6.0 * fall * fall - 0.2 * i * fall
							draw_rect(wrect(v, cx - 0.15, cy - 0.15, 0.3, 0.15), Color(0.7, 0.42, 0.25, 1.0 - fall / 0.6))
				else:
					var jig := Vector2.ZERO
					if o.has("crumble_t"):
						jig = Vector2(randf_range(-2.0, 2.0), randf_range(-1.5, 1.5))
					var br2 := Rect2(br.position + jig, br.size)
					draw_rect(br2, Color(0.7, 0.42, 0.25))
					var cxs: float = o["x"] + 0.35
					while cxs < o["x"] + o["w"]:
						var a4 := w2s(v, cxs, o["y1"]) + jig
						draw_polyline(PackedVector2Array([a4, a4 + Vector2(6, 6), a4 + Vector2(1, 12), a4 + Vector2(7, br.size.y)]), Color(0.35, 0.18, 0.1), 2.0)
						cxs += 0.7
					draw_rect(Rect2(br2.position, Vector2(br2.size.x, 3)), Color(0.9, 0.62, 0.4))
			else:
				draw_rect(br, Color(0.78, 0.45, 0.25))
				var bx: float = o["x"] + 0.5
				while bx < o["x"] + o["w"]:
					var a2 := w2s(v, bx, o["y0"])
					draw_line(a2, a2 + Vector2(0, -(o["y1"] - o["y0"]) * ppm), Color(0.5, 0.25, 0.12), 2)
					bx += 0.5
				draw_rect(Rect2(br.position, Vector2(br.size.x, 3)), Color(0.95, 0.65, 0.4))
		elif o["t"] == "mark" and not tutorial and show_debug:
			# D71: jump-spot arrows and jump paths are for dev mode (F3) / the test bench only
			# a small glowing arrow on the surface: "jump here"
			var hp := w2s(v, o["x"] + Tuning.HITBOX_W * 0.5, o["y"])
			var glow := Color(0.5, 1.0, 0.6, 0.55)
			draw_colored_polygon(PackedVector2Array([hp + Vector2(-9, -2), hp + Vector2(9, -2), hp + Vector2(0, -16)]), glow)
			var pts := Piece.jump_points(maxf(speed, 1.0), not o["tap"], o["y"])
			var line := PackedVector2Array()
			for q in pts:
				line.append(w2s(v, o["x"] + q.x / Tuning.SECTION_PX_PER_M, o["y"] - q.y / Tuning.SECTION_PX_PER_M))
			if line.size() > 1:
				draw_polyline(line, Color(1, 1, 1, 0.25), 2.0)
		elif o["t"] == "orb" and not o["taken"]:
			draw_orb_pickup(v, o)
		elif o["t"] == "power" and not o["taken"]:
			var pcol: Color = Tuning.POWERS[o["k"]]["color"]
			var pp := w2s(v, o["x"], o["y"] + sin(run_time * 4.0) * 0.08)
			draw_circle(pp, Tuning.POWER_R * ppm * 1.35, Color(pcol.r, pcol.g, pcol.b, 0.22))
			if wtex.has("power_" + str(o["k"])):
				var ps := Tuning.POWER_R * ppm * 2.4
				draw_texture_rect(wtex["power_" + str(o["k"])], Rect2(pp - Vector2(ps, ps) * 0.5, Vector2(ps, ps)), false)
			else:
				draw_circle(pp, Tuning.POWER_R * ppm, pcol)
				text(Tuning.POWER_LABELS[o["k"]], pp, 18, Color(0.1, 0.05, 0.15))
		elif o["t"] == "coin" and not o["taken"]:
			if coin_hidden(o):
				continue
			var cp := w2s(v, o["x"], o["y"])
			var big: bool = o.get("big", false)
			var bk := 1.12 if big else 1.0     # D148 owner: coins nearly one size (greed coins were 1.45x)
			var lucky: bool = o.get("lucky", false)
			if lucky:
				bk = 1.4                         # D161 Gold skin: the lucky coin (x5) is clearly bigger
			# (owner: no glow on coins: it was tiring to look at; greed coins are simply bigger)
			if wtex.has("coin_0"):
				# D81: the coin turns all the way round (8 pictures)
				var cf: Texture2D = wtex["coin_%d" % (int(run_time * 10.0 + float(o["x"]) * 0.7) % coin_frames())]
				var chh := Tuning.COIN_R * ppm * 2.5 * bk
				var cww := chh * cf.get_size().x / cf.get_size().y
				var lmod := Color(1.25, 1.1, 0.75) if lucky else Color.WHITE
				draw_texture_rect(cf, Rect2(cp - Vector2(cww, chh) * 0.5, Vector2(cww, chh)), false, lmod)
				if lucky:                        # a small star twinkle on the lucky coin
					var tw := 0.5 + 0.5 * sin(run_time * 6.0 + float(o["x"]))
					var sp2 := cp + Vector2(cww * 0.3, -chh * 0.32)
					var sr := chh * 0.16 * (0.6 + 0.4 * tw)
					draw_line(sp2 - Vector2(sr, 0), sp2 + Vector2(sr, 0), Color(1, 1, 0.85, 0.9 * tw), 2.0)
					draw_line(sp2 - Vector2(0, sr), sp2 + Vector2(0, sr), Color(1, 1, 0.85, 0.9 * tw), 2.0)
			else:
				draw_circle(cp, Tuning.COIN_R * ppm, Color(1.0, 0.82, 0.2))
				draw_circle(cp + Vector2(-3, -3), Tuning.COIN_R * ppm * 0.35, Color(1.0, 0.95, 0.7))

	# BEST flag on the track (D41): beat your record and you SEE it coming
	if not tutorial and best_m > 50.0 and not passed_best:
		draw_best_marker(v)

	# tutorial finish flag
	if tutorial and tut_done_t < 0.0:
		var fp := w2s(v, tut_finish_x, 0.0)
		draw_line(fp, fp + Vector2(0, -2.5 * ppm), Color.WHITE, 3)
		draw_rect(Rect2(fp + Vector2(0, -2.5 * ppm), Vector2(0.8, 0.5) * ppm), Color(0.3, 1, 0.5))

	# (owner: no death ghost: the track is random, so "you died here" does not mean the same obstacle)
	draw_coin_trail(v)             # D161 Gold skin: a trail of little gold coins behind Gappi
	draw_combo_trail(v)            # A5: combo x3+ leaves a light trail; x5 = overdrive (purple)
	draw_shield(v)                 # behind: Gappi runs inside the portal
	draw_celebrate(v, false)       # D147: back half of the celebration ring
	draw_runner(v)
	draw_stuck_over(v)
	draw_celebrate(v, true)        # D147: front half: Gappi is inside it
	draw_fx(v["size"], true)       # sparkle bursts in front
	for q in particles:
		var c: Color = q["col"]
		c.a *= 1.0 - q["t"] / q["life"]
		var qp := w2s(v, q["x"], q["y"])
		# D145 owner: soft round sparks, never square pixels
		draw_circle(qp, 4.5, Color(c.r, c.g, c.b, c.a * 0.25))
		draw_circle(qp, 2.2, c)
	draw_fx_list(v)
	draw_blackout(v)               # D149: BLACKOUT: dark, only Gappi's light (popups stay on top)
	for q in popups:
		var pc: Color = q["col"]
		pc.a = clampf(1.6 - q["t"] * 1.8, 0.0, 1.0)
		var psz := float(q.get("sz", 26))
		var qp := w2s(v, px + float(q["dx"]), q["y"])
		if q.get("punch", false):
			psz *= 1.0 + 0.6 * clampf(1.0 - q["t"] / 0.12, 0.0, 1.0)   # step 2: pops in big, settles
		text(q["text"], qp + Vector2(2, 3), int(psz), Color(0.05, 0.02, 0.12, pc.a * 0.7))
		text(q["text"], qp, int(psz), pc)
	if state == "dead" and dead_t < 0.9:
		# step 2: a red edge that fades out after the crash
		var va := 0.35 * clampf(1.0 - dead_t / 0.9, 0.0, 1.0)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in 6:
			var e := float(i) * 14.0
			draw_rect(Rect2(Vector2(e, e), size - Vector2(e, e) * 2.0), Color(0.9, 0.1, 0.15, va / 6.0), false, 14.0)
		wxf(shake_off)
	world_flip = false
	cur_xf = Transform2D.IDENTITY
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if replay_drawing:
		pass                              # D150: draw_replay() puts the Instant Replay card on top
	else:
		draw_hud(v)


const GROUND_H_M := 4.0           # D87: the land picture is drawn this tall (deep soil at its bottom)
const GROUND_TOP_M := 0.53        # ...its top this far above the running line: the grass top is 0.15 m above
                                  # the line, so feet and wall bottoms stand IN the grass (2.5D)
const WALL_SINK_M := 0.15         # a wall's front goes this far down into the grass (old, kept)
const WALL_PLANT_M := 0.2         # D146 owner: walls stand this far in front of the running line (in the ground top)
const CAP_FADE_M := 0.45          # D90: land end pieces fade in over this (tools/make_world.py: fpx)
const SHADOW := Color(0, 0, 0, 0.22)   # D90: the soft shadow behind walls and hurdles ("pop" look)
const SOIL := Color(0.047, 0.047, 0.118)      # D87: deep soil colour (the bottom of the land picture)
var land_soil := {}                           # D89: land name -> its dark colour (lands.json)
var sea_deep := Color(0.0, 0.004, 0.14)       # D90: the sea's colour under its picture (lands.json)


func draw_ground_split(v: Dictionary, a: float, b: float, cap_l: bool, cap_r: bool) -> void:
	## D89: a piece of land that crosses a land-style border is drawn in parts, each in its own style
	var cuts: Array = []
	var loop0 := floorf((a - origin) / Tuning.LAND_LOOP_M) * Tuning.LAND_LOOP_M
	while origin + loop0 < b:
		for l in Tuning.LANDS:
			var bx: float = origin + loop0 + float(l[0])
			if bx > a + 0.01 and bx < b - 0.01:
				cuts.append(bx)
		loop0 += Tuning.LAND_LOOP_M
	cuts.sort()
	var x := a
	for i in cuts.size() + 1:
		var nx: float = cuts[i] if i < cuts.size() else b
		draw_ground(v, x, nx, cap_l and i == 0, cap_r and i == cuts.size())
		x = nx


func land_x(x: float) -> String:
	## D89: which land style is at this world position ("" = no land pictures: the drawn look)
	var l := Tuning.land_at(x - origin)
	return l if wtex.has("ground_mid_" + l) else ""


func draw_ground(v: Dictionary, x0: float, x1: float, cap_left := false, cap_right := false) -> void:
	var size: Vector2 = v["size"]
	var land := land_x(x0)
	if land == "":
		var a := w2s(v, x0, 0.0)
		var b := w2s(v, x1, 0.0)
		draw_rect(Rect2(a.x, a.y, b.x - a.x, size.y - a.y), Color(0.42, 0.24, 0.2))
		draw_rect(Rect2(a.x, a.y, b.x - a.x, 6), Color(0.75, 0.45, 0.32))
		return
	## D87: the owner's land: grass on top, starry soil below. Where the land stops at a gap it ends
	## with the "land stops" piece, where it starts again with the "land starts" piece.
	var top := GROUND_TOP_M
	var ends_r: Texture2D = wtex["ground_end_right_" + land]
	var ends_l: Texture2D = wtex["ground_end_left_" + land]
	var cap_r_w := 0.0
	var cap_l_w := 0.0
	if cap_right:
		cap_r_w = minf(GROUND_H_M * ends_r.get_size().x / ends_r.get_size().y * 0.3, (x1 - x0) * (0.5 if cap_left else 1.0))
	if cap_left:
		cap_l_w = minf(GROUND_H_M * ends_l.get_size().x / ends_l.get_size().y * 0.4, (x1 - x0) * (0.5 if cap_right else 1.0))
	# D90: the end pieces fade in on their inner side: the middle strip goes on under them there
	var mx0 := x0 + maxf(cap_l_w - CAP_FADE_M, 0.0)
	var mx1 := x1 - maxf(cap_r_w - CAP_FADE_M, 0.0)
	# solid soil under the middle part (so nothing shows through below the strip)
	if mx1 > mx0:
		var sa := w2s(v, mx0, -GROUND_H_M + top + 0.05)
		var sb := w2s(v, mx1, 0.0)
		draw_rect(Rect2(sa.x, sa.y, sb.x - sa.x, size.y - sa.y), land_soil.get(land, SOIL))
		# D87: one land strip (both middle pieces joined, no seam), fixed to the world so it scrolls with it
		var tex: Texture2D = wtex["ground_mid_" + land]
		var ts := tex.get_size()
		var tw := GROUND_H_M * ts.x / ts.y
		var xx := floorf(mx0 / tw) * tw
		while xx < mx1:
			var a0 := maxf(xx, mx0)
			var a1 := minf(xx + tw, mx1)
			var src := Rect2(ts.x * (a0 - xx) / tw, 0, ts.x * (a1 - a0) / tw, ts.y)
			draw_texture_rect_region(tex, wrect(v, a0, top - GROUND_H_M, a1 - a0, GROUND_H_M), src)
			var ck := calm_k()
			if ck > 0.01 and wtex.has("ground_calm_" + land):       # D163: the calm copy fades in with the speed
				var ct: Texture2D = wtex["ground_calm_" + land]
				var cs := ct.get_size()
				draw_texture_rect_region(ct, wrect(v, a0, top - GROUND_H_M, a1 - a0, GROUND_H_M),
					Rect2(cs.x * (a0 - xx) / tw, 0, cs.x * (a1 - a0) / tw, cs.y), Color(1, 1, 1, ck))
			xx += tw
	# the ends: only the part with the edge
	if cap_r_w > 0.0:
		var ts2 := ends_r.get_size()
		var full_w := GROUND_H_M * ts2.x / ts2.y
		draw_texture_rect_region(ends_r, wrect(v, x1 - cap_r_w, top - GROUND_H_M, cap_r_w, GROUND_H_M),
			Rect2(ts2.x * (1.0 - cap_r_w / full_w), 0, ts2.x * cap_r_w / full_w, ts2.y))
	if cap_l_w > 0.0:
		var ts3 := ends_l.get_size()
		var full_w2 := GROUND_H_M * ts3.x / ts3.y
		draw_texture_rect_region(ends_l, wrect(v, x0, top - GROUND_H_M, cap_l_w, GROUND_H_M),
			Rect2(0, 0, ts3.x * cap_l_w / full_w2, ts3.y))


func wall_contact(v: Dictionary, x0: float, y0: float, w: float) -> void:
	## D146: a wall's footprint shadow on the ground top (soft, darkest at the wall), so it sits on the land
	var d := WALL_DEPTH_M
	for k in 3:
		var g := 0.02 + 0.04 * float(k)
		var a := 0.12 - 0.035 * float(k)
		draw_colored_polygon(PackedVector2Array([w2s(v, x0 - g, y0 - g * 0.3), w2s(v, x0 + w + d + g * 1.4, y0 - g * 0.3),
			w2s(v, x0 + w + d + g * 1.4, y0 + d * 0.6), w2s(v, x0 + d * 0.6 - g, y0 + d * 0.6)]), Color(0, 0, 0, a))


func grass_front(v: Dictionary, xa: float, xb: float, top_m := 0.1, amul := 1.0) -> void:
	## D87: the front of the grass drawn again over a wall's bottom, so the wall stands in the grass.
	## Same picture rows and the same world position as the land below (it matches exactly); the top
	## fades in over 4 thin slices so there is no hard line.
	var land := land_x(xa)
	if land == "":
		return
	var tex: Texture2D = wtex["ground_mid_" + land]
	var ts := tex.get_size()
	var tw := GROUND_H_M * ts.x / ts.y
	var mpp := GROUND_H_M / ts.y                      # metres per picture row
	var y_top := top_m                                # overlay from here down to the front of the top
	var y_bot := minf(-0.35, y_top - 0.2)
	var slices := [[y_top, y_top - 0.03, 0.3], [y_top - 0.03, y_top - 0.06, 0.55], [y_top - 0.06, y_top - 0.09, 0.8], [y_top - 0.09, y_bot, 1.0]]
	var xx := floorf(xa / tw) * tw
	while xx < xb:
		var a0 := maxf(xx, xa)
		var a1 := minf(xx + tw, xb)
		for sl in slices:
			var ya: float = sl[0]
			var yb: float = sl[1]
			var al: float = sl[2]
			var src := Rect2(ts.x * (a0 - xx) / tw, (GROUND_TOP_M - ya) / mpp, ts.x * (a1 - a0) / tw, (ya - yb) / mpp)
			draw_texture_rect_region(tex, wrect(v, a0, yb, a1 - a0, ya - yb), src, Color(1, 1, 1, al * amul))
			var ck := calm_k()
			if ck > 0.01 and wtex.has("ground_calm_" + land):       # D163: the same calm copy, so it still matches the land
				var ct: Texture2D = wtex["ground_calm_" + land]
				var cs := ct.get_size()
				draw_texture_rect_region(ct, wrect(v, a0, yb, a1 - a0, ya - yb),
					Rect2(cs.x * (a0 - xx) / tw, src.position.y * cs.y / ts.y, cs.x * (a1 - a0) / tw, src.size.y * cs.y / ts.y), Color(1, 1, 1, al * ck))
		xx += tw


var calm_on := false             # D163: calmer ground at speed + steady zoom (dev key X: off / on, to compare)


func calm_k() -> float:
	## D163 owner "my eyes water": at 13 m/s the ground jumps ~25 px per frame, so its small bright details only strobe.
	## They melt into soft streaks from 8 to 12 m/s; the walls, coins and Gappi stay sharp.
	return smoothstep(8.0, 12.0, speed) * 0.92 if calm_on else 0.0


func coin_frames() -> int:
	var n := 0
	while wtex.has("coin_%d" % n):
		n += 1
	return maxi(n, 1)


func draw_tiled_layer(v: Dictionary, tex: Texture2D, factor: float, y_top: float, h: float, mod := Color.WHITE) -> void:
	## a background layer that moves at `factor` of your speed; tiles are mirrored in turn so the
	## joins never show
	var size: Vector2 = v["size"]
	var w := h * tex.get_size().x / tex.get_size().y
	var off := fposmod(bg_px * factor, w * 2.0)
	var x := -off
	var i := 0
	while x < size.x:
		if i % 2 == 0:
			draw_texture_rect(tex, Rect2(x, y_top, w, h), false, mod)
		else:
			wxf(shake_off + Vector2(x + w, y_top), 0.0, Vector2(-1, 1))
			draw_texture_rect(tex, Rect2(0, 0, w, h), false, mod)
			wxf(shake_off)
		x += w
		i += 1


var bg_px := 0.0                 # D93: how far the background has scrolled (screen pixels)
var bg_last_cam := 0.0


func draw_background(v: Dictionary) -> void:
	## D87: far sky (5% of your speed), shooting stars in the upper sky only, floating islands that
	## bob (30%), hills (20%) just behind the ground line
	## D93: the background moves by how far you ran THIS frame (at today's zoom). It used to be
	## distance x zoom, so a zoom change after a speed-up slid the whole background back.
	## D151 owner: the background is still: it does not follow the camera's zoom (speed, slow motion,
	## close calls, a new run) or the shake. It is placed as in the start view and only scrolls sideways.
	var size: Vector2 = v["size"]
	var ppm0 := size.y / Tuning.ZOOM_NEAR_H
	var cam := float(v["cam"])
	var dcam := cam - bg_last_cam
	if absf(dcam) < 5.0:                 # a new run / jump to a zone: no slide
		bg_px += dcam * ppm0
	bg_last_cam = cam
	var gy: float = round(size.y - Tuning.VIEW_BELOW_M * ppm0)
	wxf(Vector2.ZERO)                    # no shake on the far background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.06, 0.16))
	draw_tiled_layer(v, wtex["bg_sky"], 0.03, 0.0, size.y)
	draw_fx(size, false)
	# floating islands
	var now := Time.get_ticks_msec() / 1000.0
	var spacing := size.x * 0.42
	var off := fposmod(bg_px * 0.18, spacing)          # owner: background slower (was 0.3)
	var base_i := int(floorf(bg_px * 0.18 / spacing))
	for k in range(-1, int(size.x / spacing) + 2):
		var idx := base_i + k
		var key := "bg_island_%d" % (absi(idx * 7 + 3) % 4)
		if not wtex.has(key):
			continue
		var tex2: Texture2D = wtex[key]
		var sc := size.y / 720.0 * (0.55 if key == "bg_island_0" else 0.75)
		var wh := tex2.get_size() * sc
		var ix := k * spacing - off + float(absi(idx * 37) % 100) / 100.0 * spacing * 0.5
		var iy := size.y * (0.22 + 0.12 * float(absi(idx * 13) % 10) / 10.0) + sin(now * 0.6 + idx) * 6.0
		draw_texture_rect(tex2, Rect2(ix, iy, wh.x, wh.y), false, Color(1, 1, 1, 0.9))
	# hills, bottom tucked behind the ground
	var hh := size.y * 0.42
	# owner (option D): the mushroom mountains step back 15% so the track, walls and coins stand out
	draw_tiled_layer(v, wtex["bg_hills"], 0.12, gy - hh + size.y * 0.06, hh, Color(0.81, 0.81, 0.81))   # D151: 5% dimmer   # owner: slower (was 0.2)
	# D148 owner: the hills' dark foot goes on down to the bottom (at the sea there is no far water band
	# any more: only the hills, then the waves)
	var hb := gy + size.y * 0.06
	draw_rect(Rect2(0, hb - 1.0, size.x, size.y - hb + 1.0), Color(21.0 / 255.0, 24.6 / 255.0, 49.8 / 255.0) * Color(0.81, 0.81, 0.81))
	wxf(shake_off)


func draw_fx(size: Vector2, sparkles: bool) -> void:
	for f in sky_fx:
		if (f["k"] == "fx_sparkles") != sparkles:
			continue
		if sparkles:
			# D146 owner: no grainy cloud of dots: a clean gold glow ring that opens and fades
			var k2: float = clampf(f["t"] / f["life"], 0.0, 1.0)
			var r0: float = (34.0 + 120.0 * float(f["s"]) * (1.0 - (1.0 - k2) * (1.0 - k2))) * size.y / 720.0
			var a2 := (1.0 - k2) * (1.0 - k2)
			draw_circle(f["p"], r0 * 0.55, Color(1.0, 0.9, 0.6, 0.10 * a2))
			draw_arc(f["p"], r0, 0, TAU, 48, Color(1.0, 0.86, 0.5, 0.75 * a2), 3.0 * (1.0 - k2) + 1.0, true)
			draw_arc(f["p"], r0 * 0.78, 0, TAU, 48, Color(1, 1, 1, 0.35 * a2), 1.5, true)
			continue
		var tex: Texture2D = wtex.get(f["k"])
		if tex == null:
			continue
		var a := clampf(minf(f["t"] / 0.25, (f["life"] - f["t"]) / 0.5), 0.0, 1.0)
		var s: float = float(f["s"]) * size.y / 720.0 * (1.0 + (0.5 * f["t"] if sparkles else 0.0))
		var ws := tex.get_size() * s
		draw_texture_rect(tex, Rect2(f["p"] - ws * 0.5, ws), false, Color(1, 1, 1, a))


func update_sky_fx(delta: float) -> void:
	if celeb_t >= 0.0:
		celeb_t += delta
		if celeb_t >= celeb_life or state != "play":
			celeb_t = -1.0
	## shooting stars come and go in the upper sky only; a comet now and then; a rare meteor far away
	var size := get_viewport_rect().size
	sky_fx_t -= delta
	if sky_fx_t <= 0.0:
		var r := randf()
		var k := "fx_star" if r < 0.75 else ("fx_comet" if r < 0.94 else "fx_meteor")
		var spd: float = {"fx_star": 620.0, "fx_comet": 300.0, "fx_meteor": 200.0}[k]
		var p := Vector2(randf_range(0.35, 1.1) * size.x, randf_range(0.02, 0.22) * size.y)
		sky_fx.append({"k": k, "p": p, "vel": Vector2(-1.0, 0.5).normalized() * spd * size.y / 720.0,
			"t": 0.0, "life": randf_range(1.0, 1.8), "s": {"fx_star": 0.45, "fx_comet": 0.4, "fx_meteor": 0.35}[k]})
		sky_fx_t = randf_range(7.0, 13.0)        # D88 owner: more time between them
	var keep: Array = []
	for f in sky_fx:
		f["t"] += delta
		f["p"] += f["vel"] * delta
		if f["t"] < f["life"] and (f["k"] == "fx_sparkles" or f["p"].y < size.y * 0.45):
			keep.append(f)
	sky_fx = keep


var celeb_t := -1.0                # D147: the celebration ring around Gappi (-1 = off)
var celeb_life := 2.5              # D159: full ring 2.5 s (new best); the 10-Perfects ring is shorter
const CELEB_FPS := 24.0
const CELEB_N := 60                # frames in art/world/fx_celebrate.png (tools/make_celebrate.py)
const CELEB_COLS := 10


func celebrate(life := -1.0) -> void:
	## D147 owner: the gold orbit sparkles (owner's video) wrap around Gappi: wide on both sides
	if wtex.has("fx_celebrate"):
		celeb_t = 0.0
		celeb_life = life if life > 0.0 else CELEB_N / CELEB_FPS


func draw_celebrate(v: Dictionary, front: bool) -> void:
	## the ring is drawn twice: its back half behind Gappi, its front half in front, so Gappi is INSIDE it
	if celeb_t < 0.0 or not wtex.has("fx_celebrate"):
		return
	var tex: Texture2D = wtex["fx_celebrate"]
	var fi := mini(int(celeb_t * CELEB_FPS), CELEB_N - 1)
	var rows := int(ceil(float(CELEB_N) / CELEB_COLS))
	var fw := tex.get_width() / float(CELEB_COLS)
	var fh := tex.get_height() / float(rows)
	var src := Rect2((fi % CELEB_COLS) * fw, (fi / CELEB_COLS) * fh, fw, fh)
	var life := celeb_life
	var a := clampf(minf(celeb_t / 0.12, (life - celeb_t) / minf(0.5, life * 0.35)), 0.0, 1.0)
	var c := w2s(v, px + Tuning.HITBOX_W * 0.5, ry + 0.85)
	var ppm: float = v["ppm"]
	var sz := Vector2(5.4, 3.1) * ppm               # wide: free on both sides of Gappi
	var r := Rect2(c - sz * 0.5, sz)
	var cut := 0.5                                   # top half = behind, bottom half = in front
	if front:
		draw_texture_rect_region(tex, Rect2(r.position + Vector2(0, sz.y * cut), Vector2(sz.x, sz.y * (1.0 - cut))),
			Rect2(src.position + Vector2(0, fh * cut), Vector2(fw, fh * (1.0 - cut))), Color(1, 1, 1, a))
	else:
		draw_texture_rect_region(tex, Rect2(r.position, Vector2(sz.x, sz.y * cut)), Rect2(src.position, Vector2(fw, fh * cut)), Color(1, 1, 1, a))


func sparkle(x: float, y: float, sc := 0.6, life := -1.0) -> void:
	## D87: the sparkle burst (new best, crystals, evolving)
	var v := view()
	sky_fx.append({"k": "fx_sparkles", "p": w2s(v, x, y), "vel": Vector2(0, -20), "t": 0.0, "life": life if life > 0.0 else (0.9 if sc >= 0.5 else 0.5), "s": sc})


func draw_pit(v: Dictionary, p: Dictionary) -> void:
	## the inside of a gap: dark earth going down, with the cliff faces of the ground on both sides ("--|  |--")
	var a := w2s(v, p["x"], 0.0)
	var b := w2s(v, p["x"] + p["w"], 0.0)
	var size: Vector2 = v["size"]
	if b.x < 0.0 or a.x > size.x:
		return
	if p.get("water", false):
		# D69: the sea: water below the platforms, land cliffs where it starts and ends
		var ws := w2s(v, p["x"], Tuning.WATER_Y)
		var x0 := maxf(a.x, 0.0)
		var x1 := minf(b.x, size.x)
		if not wtex.has("sea"):
			draw_rect(Rect2(x0, ws.y, x1 - x0, size.y - ws.y), Color(0.1, 0.28, 0.5))
			draw_rect(Rect2(x0, ws.y + 18, x1 - x0, size.y - ws.y), Color(0.07, 0.2, 0.4))
		if wtex.has("sea"):
			# D87: the owner's sea: waves with floating stars at the surface, tiled with the world
			var sea: Texture2D = wtex["sea"]
			var sh := 1.9
			var dh := sh                   # the drawn height (from the bottom of the full picture)
			if wtex.has("sea_clean"):
				sea = wtex["sea_clean"]    # D148 owner: no far water band on top, no seam (tools/make_sea_clean.py)
				dh = sh * 154.0 / 184.0
			var sw := dh * sea.get_size().x / sea.get_size().y
			var sx := floorf(float(p["x"]) / sw) * sw
			while sx < float(p["x"]) + float(p["w"]):
				var c0 := maxf(sx, float(p["x"]))
				var c1 := minf(sx + sw, float(p["x"]) + float(p["w"]))
				if c1 > c0:
					draw_texture_rect_region(sea, wrect(v, c0, Tuning.WATER_Y + 0.55 - sh, c1 - c0, dh),
						Rect2(sea.get_size().x * (c0 - sx) / sw, 0, sea.get_size().x * (c1 - c0) / sw, sea.get_size().y))
				sx += sw
			var deep := w2s(v, 0.0, Tuning.WATER_Y + 0.55 - sh)
			draw_rect(Rect2(x0, deep.y - 1.0, x1 - x0, size.y - deep.y + 1.0), sea_deep)
			return                      # D90 owner: no extra line on the night-glow sea
		var t := Time.get_ticks_msec() / 1000.0
		var pts := PackedVector2Array()
		var xx := x0
		while xx <= x1 + 8.0:
			pts.append(Vector2(xx, ws.y + sin(xx * 0.05 + t * 3.0) * 3.0))
			xx += 8.0
		if pts.size() > 1:
			draw_polyline(pts, Color(0.6, 0.85, 1.0, 0.8), 3.0)
		if land_x(float(p["x"])) == "":
			var edge2 := Color(0.3, 0.17, 0.15)
			draw_rect(Rect2(a.x - 5, a.y, 5, size.y - a.y), edge2)
			draw_rect(Rect2(b.x, b.y, 5, size.y - b.y), edge2)
		return
	if land_x(float(p["x"])) != "":
		return                          # D88 owner: a gap is just open sky (the land ends show the edge)
	draw_rect(Rect2(a.x, a.y, b.x - a.x, size.y - a.y), Color(0.09, 0.06, 0.1))
	# depth bands so it reads as a hole, not as the sky
	var y := -0.75
	while y > -4.0:
		var q := w2s(v, p["x"], y)
		draw_line(Vector2(a.x, q.y), Vector2(b.x, q.y), Color(0.14, 0.09, 0.14), 2)
		y -= 0.75
	# cliff faces
	var edge := Color(0.3, 0.17, 0.15)
	var lip := Color(0.75, 0.45, 0.32)
	draw_rect(Rect2(a.x - 5, a.y, 5, size.y - a.y), edge)
	draw_rect(Rect2(b.x, b.y, 5, size.y - b.y), edge)
	draw_rect(Rect2(a.x - 8, a.y, 8, 6), lip)
	draw_rect(Rect2(b.x, b.y, 8, 6), lip)


const HURDLE_ART := {              # D81 / D84: look -> drawn height (m) (owner: taller, clearer)
	"jelly": 0.75, "crystal": 0.95, "thorn": 0.95, "egg": 0.92, "black": 0.8,
	"ice": 0.85,                    # D151 owner: the ice rock takes the black crystal's place
}


func hurdle_look(o: Dictionary) -> String:
	## D81: normal hurdles: jelly / crystal / black crystal at random; thorn = on a raised brick or
	## platform; lava egg = jump AND hole a wall in the air right after; log = hurdles in a row
	if o.has("look"):
		return o["look"]
	var base := float(o.get("base", 0.0))
	# owner: normal hurdles are jelly, crystal or black crystal at random (same each time you see it)
	var look: String = ["jelly", "crystal", "ice"][absi(int(float(o["x"]) * 10.0)) % 3]
	if o.get("wall_combo", false):
		look = "egg"
	elif absf(base) > 0.05:
		look = "thorn"
	# hurdles right next to each other become one long log
	for q in objs:
		if q["t"] == "hurdle" and not is_same(q, o) and absf(float(q.get("base", 0.0)) - base) < 0.05:
			var gap_after: float = float(q["x"]) - (float(o["x"]) + float(o["w"]))
			var gap_before: float = float(o["x"]) - (float(q["x"]) + float(q["w"]))
			if gap_before >= -0.01 and gap_before < 0.6:
				look = "in_log"
			elif gap_after >= -0.01 and gap_after < 0.6 and look != "in_log":
				look = "log"
	o["look"] = look
	return look


func draw_hurdle_art(v: Dictionary, o: Dictionary) -> void:
	var look := hurdle_look(o)
	if look == "in_log":
		return                                         # drawn by the first hurdle of the log
	var base := float(o.get("base", 0.0))
	var x0: float = o["x"]
	var x1: float = x0 + float(o["w"])
	if look == "log":
		for q in objs:                                 # the log reaches the last hurdle of the row
			if q["t"] == "hurdle" and not is_same(q, o) and hurdle_look(q) == "in_log" and absf(float(q.get("base", 0.0)) - base) < 0.05 and float(q["x"]) > x0 and float(q["x"]) - x1 < 0.6:
				x1 = maxf(x1, float(q["x"]) + float(q["w"]))
		var lw := x1 - x0 + 0.5
		soft_shadow(v, wtex["hurdle_log"], wrect(v, x0 - 0.25, base - 0.05, lw, 0.8))
		draw_texture_rect(wtex["hurdle_log"], wrect(v, x0 - 0.25, base - 0.05, lw, 0.8), false)
		return
	if not wtex.has("hurdle_" + look):
		look = "crystal"                               # a missing picture never breaks the run
	var tex: Texture2D = wtex["hurdle_" + look]
	var hh: float = HURDLE_ART[look]
	var ww := hh * tex.get_size().x / tex.get_size().y
	var cx := (x0 + x1) * 0.5
	soft_shadow(v, tex, wrect(v, cx - ww * 0.5, base - 0.05, ww, hh))
	# option D: a soft bright halo (the same picture, a little bigger and lighter, behind)
	var gw := ww * 1.14
	var gh := hh * 1.1
	draw_texture_rect(tex, wrect(v, cx - gw * 0.5, base - 0.08, gw, gh), false, Color(1.8, 1.8, 2.0, 0.28))
	draw_texture_rect(tex, wrect(v, cx - ww * 0.5, base - 0.05, ww, hh), false)


func soft_shadow(v: Dictionary, tex: Texture2D, r: Rect2) -> void:
	## D90: the "pop" look: the picture's shape in soft dark, a little down-right, behind it
	var px_m: float = float(v["ppm"]) * 0.04
	for o in [Vector2(1.0, 1.0), Vector2(1.6, 1.6), Vector2(2.2, 2.2)]:
		draw_texture_rect(tex, Rect2(r.position + o * px_m, r.size), false, SHADOW)


func draw_spring_art(v: Dictionary, o: Dictionary) -> void:
	## D81: the mushroom spring. Waiting: only its cap shows, level with the ground (it must not look
	## like a hurdle). Firing: it pops up out of the ground.
	var w: float = o["w"]
	var y: float = o["y"]
	var down: Texture2D = wtex["spring_down"]
	var up: Texture2D = wtex["spring_up"]
	var hd := w * down.get_size().y / down.get_size().x
	var bottom := y + 0.08 - hd                        # the cap's top sits 8 cm above the surface
	var tex := up if o["push"] > 0.0 else down
	var h := w * tex.get_size().y / tex.get_size().x
	var top := bottom + h
	var vis := minf(h, top - (y - 0.14))               # only what is above the ground line (a little below)
	var src := Rect2(0, 0, tex.get_size().x, tex.get_size().y * vis / h)
	draw_texture_rect_region(tex, wrect(v, o["x"], top - vis, w, vis), src)


func draw_3slice(v: Dictionary, tex: Texture2D, x0: float, top: float, w: float, h: float, cap_frac := 0.18) -> void:
	## a long platform: the two ends as drawn, the middle stretched
	var ts := tex.get_size()
	var cap := minf(h * ts.x * cap_frac / ts.y, w * 0.3)
	draw_texture_rect_region(tex, wrect(v, x0, top - h, cap, h), Rect2(0, 0, ts.x * cap_frac, ts.y))
	draw_texture_rect_region(tex, wrect(v, x0 + cap, top - h, w - 2.0 * cap, h), Rect2(ts.x * cap_frac, 0, ts.x * (1.0 - 2.0 * cap_frac), ts.y))
	draw_texture_rect_region(tex, wrect(v, x0 + w - cap, top - h, cap, h), Rect2(ts.x * (1.0 - cap_frac), 0, ts.x * cap_frac, ts.y))


func draw_block_art(v: Dictionary, o: Dictionary) -> void:
	## D81: bricks: stepping stone up to 4 m (quick jumps); longer = the floating platform, or the stone
	## bridge (one style per section), or the sea platform in the sea. Crumbling bricks: cracked, then
	## breaking apart. Steps: the wall stone.
	var x0: float = o["x"]
	var w: float = o["w"]
	var top: float = o["y1"]
	if o["solid"]:
		if wtex.has("wall_stone"):
			draw_step(v, o)                # D147 owner: a real stone step, set into the land like the walls
		return
	if o.get("crumble", false):
		if o.get("gone", false):
			var fall: float = o.get("fall", 0.0)
			if fall < 0.7:
				var hb := 0.5 * 264.0 / 160.0
				draw_texture_rect(wtex["crumble_breaking"], wrect(v, x0 - 0.05, top + 0.05 - hb - 6.0 * fall * fall, w + 0.1, hb), false, Color(1, 1, 1, 1.0 - fall / 0.7))
			return
		var r := wrect(v, x0 - 0.05, top + 0.05 - 0.5, w + 0.1, 0.5)
		if o.has("crumble_t"):
			r.position += Vector2(randf_range(-2.0, 2.0), randf_range(-1.5, 1.5))
		draw_texture_rect(wtex["crumble_cracked"], r, false)
		return
	var style: String = o.get("style", "float")
	var pw: Dictionary = pit_at(x0 + w * 0.5)
	if pw.get("water", false):
		# D148 owner: over the sea, a dark soft reflection under the platform so it never looks like water
		var c := w2s(v, x0 + w * 0.5, Tuning.WATER_Y + 0.12)
		var rx := (w * 0.5 + 0.3) * float(v["ppm"])
		for q in 3:
			ell(c, rx * (1.0 - 0.12 * q), (7.0 - 2.0 * q) * float(v["ppm"]) / 40.0 + 4.0, Color(0.0, 0.02, 0.08, 0.28))
	if w <= 4.0:
		draw_texture_rect(wtex["brick_stone"], wrect(v, x0 - 0.1, top + 0.08 - 0.55, w + 0.2, 0.55), false)
	elif style == "sea":
		draw_3slice(v, wtex["brick_sea"], x0 - 0.15, top + 0.12, w + 0.3, 0.55)
	elif style == "bridge":
		draw_3slice(v, wtex["brick_bridge"], x0 - 0.05, top + 0.1, w + 0.1, 0.5)
	else:
		draw_3slice(v, wtex["brick_float"], x0 - 0.1, top + 0.1, w + 0.2, 0.5)


func draw_step(v: Dictionary, o: Dictionary) -> void:
	## D147 owner: the step exactly as before (same bricks, same teal top, same length); only its foot
	## now goes into the ground top like the walls, with the grass in front of it
	var x0: float = o["x"]
	var w: float = o["w"]
	var top: float = o["y1"]
	var y0: float = o["y0"]
	var on_land := y0 == 0.0 and land_x(x0) != ""
	if on_land:
		y0 -= WALL_PLANT_M
	tile_tex(v, wtex["wall_stone"], x0, y0, w, top - y0, minf(0.5, w), 3.03, Color(0.9, 0.9, 0.9))
	draw_colored_polygon(PackedVector2Array([w2s(v, x0, top), w2s(v, x0 + w, top), w2s(v, x0 + w + 0.15, top + 0.15), w2s(v, x0 + 0.15, top + 0.15)]), Color(0.38, 0.55, 0.56))
	if on_land:
		grass_front(v, x0 - 0.1, x0 + w + 0.1, y0 + 0.1)


const WALL_DEPTH_M := 0.22         # D80: walls are drawn 2.5D: a top and a side face this deep
const WALL_TEX := {                # material -> [texture, tile width m, tile height m]
	"brick": ["wall_stone", 0.5, 3.03], "wood": ["wall_wood", 1.5, 0.74], "red": ["wall_lava", 0.5, 1.06],
	"glass": ["wall_glass", 0.3, 5.0],
}
const WALL_FACE := {               # top / side face colours (from the pictures)
	"brick": Color(0.2, 0.17, 0.24), "wood": Color(0.62, 0.66, 0.74), "red": Color(0.3, 0.12, 0.1),
	"glass": Color(0.75, 0.92, 1.0, 0.5),
}


func draw_wall(v: Dictionary, o: Dictionary, is_target: bool) -> void:
	if wtex.is_empty() or o["broken"]:
		draw_wall_drawn(v, o, is_target)
		return
	## D80: the owner's walls, 2.5D, and holes drawn as the galaxy ring / tunnel
	var ppm: float = v["ppm"]
	var mat: String = o["mat"]
	var base: float = -3.0 if o.get("deep", false) else float(o.get("base", 0.0))
	var dy := float(o.get("drop_y", 0.0))
	var x0: float = o["x"]
	var w: float = o["w"]
	var y0 := base + dy
	var on_grass := base == 0.0 and dy == 0.0 and land_x(x0) != ""
	if on_grass:
		y0 -= WALL_PLANT_M                 # D146 owner: planted in the ground top, not on its back line (was WALL_SINK_M)
	var top := Tuning.WALL_H + dy
	var dropping: bool = o.has("drop_y")
	var tint := Color(0.85, 0.7, 0.95) if dropping else Color.WHITE
	var rock: bool = dropping and wtex.has("wall_drop") and not (new_walls and pillar_for(o) != "")   # D122 fire rock; D151 on land: the fire pillar
	if dy > 0.0:
		var sh_k := clampf(1.0 - dy / Tuning.DROP_FROM_Y, 0.2, 1.0)
		draw_rect(wrect(v, x0 - 0.1, base - 0.02, w + 0.2, 0.06), Color(0, 0, 0, 0.5 * sh_k))
	var pil := new_walls and not rock and pillar_for(o) != ""
	if pil:
		tint = Color.WHITE                 # D151: the fire pillar keeps its own colours while it falls
	if dy == 0.0 and mat != "glass" and not rock and not pil:
		for k in [1.0, 1.6, 2.2]:                 # D90: soft shadow behind the wall ("pop" look)
			var so: float = 0.04 * float(k)
			var sb := 0.0 if on_grass else so      # D146: on land the shadow stops at the ground (no grey box below)
			draw_rect(wrect(v, x0 + so, y0 - sb, w + WALL_DEPTH_M, top - y0 + sb - so), SHADOW)
	if on_grass and not rock:
		wall_contact(v, x0, y0, w)         # D146: soft shadow where the wall meets the ground
	var rock_w := 0.0
	if pil and draw_pillar(v, o, x0, y0, w, top, tint):
		pass                                # D150 owner: the new pillar walls (old look: dev key P)
	elif rock:
		# D122 owner: falling AND landed: the owner's flaming rock, its true shape (not squashed), the rock
		# part as tall as the wall (the flames are the top 22% of the picture), centred on the wall
		var rtex: Texture2D = wtex["wall_drop"]
		var rs := rtex.get_size()
		var full_h := (top - y0) / (1.0 - 0.225)
		var full_w := full_h * rs.x / rs.y
		rock_w = full_w
		draw_texture_rect(rtex, wrect(v, x0 + w * 0.5 - full_w * 0.5, y0 - 0.05, full_w, full_h + 0.05), false)
	else:
		# depth: top face and right side face
		var d := WALL_DEPTH_M
		var face: Color = WALL_FACE.get(mat, WALL_FACE["brick"])
		draw_colored_polygon(PackedVector2Array([w2s(v, x0, top), w2s(v, x0 + w, top), w2s(v, x0 + w + d, top + d), w2s(v, x0 + d, top + d)]), face.lightened(0.25))
		draw_colored_polygon(PackedVector2Array([w2s(v, x0 + w, y0), w2s(v, x0 + w + d, y0 + d), w2s(v, x0 + w + d, top + d), w2s(v, x0 + w, top)]), face.darkened(0.35))
		if mat == "glass":
			# D163: a clean glass side: clear blue, lighter toward its far edge, with a bright rim
			for k in 4:
				var ga := d * k / 4.0
				var gb := d * (k + 1) / 4.0
				var gc := Color(0.36, 0.60, 0.84, 0.66).lerp(Color(0.70, 0.92, 1.0, 0.66), k / 3.0)
				draw_colored_polygon(PackedVector2Array([w2s(v, x0 + w + ga, y0 + ga), w2s(v, x0 + w + gb, y0 + gb), w2s(v, x0 + w + gb, top + gb), w2s(v, x0 + w + ga, top + ga)]), gc)
			draw_line(w2s(v, x0 + w + d, y0 + d), w2s(v, x0 + w + d, top + d), Color(0.95, 0.99, 1.0, 0.95), maxf(1.5, 0.025 * ppm), true)
		# front face: the picture, tiled
		var spec: Array = WALL_TEX.get(mat, WALL_TEX["brick"])
		var tex: Texture2D = wtex.get(spec[0])
		if tex != null:
			if mat == "glass":
				# D147 owner: glass 90% solid (was about 47%): a cool glass body under the picture
				draw_rect(wrect(v, x0 - 0.05, y0, w + 0.1, top - y0), Color(0.42, 0.66, 0.86, 0.80))
				draw_texture_rect(tex, wrect(v, x0 - 0.05, y0, w + 0.1, top - y0), false)
				glass_glint(v, x0 - 0.05, x0 + w + 0.05, y0, top)
			else:
				tile_tex(v, tex, x0, y0, w, top - y0, minf(float(spec[1]), w), float(spec[2]), tint)
	if dy > 0.0:
		return
	if rock_w > 0.0:
		# D137 owner: the portal goes through the whole fire rock (a ring at its start and end), not a
		# small ring in its middle; the hitbox is unchanged
		var vw := rock_w * 0.86 - WALL_DEPTH_M
		var ro := o.duplicate()
		ro["x"] = x0 + w * 0.5 - (vw + WALL_DEPTH_M) * 0.5
		draw_hole(v, ro, vw, base)
	else:
		draw_hole(v, o, w, base)
	if on_grass:
		if not pil:          # D169 owner: no grass strip over a new pillar's own stone base (it showed as a pale box)
			grass_front(v, x0 - 0.1, x0 + w + WALL_DEPTH_M + 0.1, y0 + 0.1)   # D146: only a thin fringe over the foot
	if is_target:
		var tp := w2s(v, x0 + w * 0.5, Tuning.HOLE_H + 0.3)
		draw_colored_polygon(PackedVector2Array([tp, tp + Vector2(-10, -16), tp + Vector2(10, -16)]), Color(1, 1, 1, 0.8))


# D150 owner: the new pillar walls. Each picture: [file, shaft left px, shaft right px, top px, bottom px]
# (art_source/walls_new; cut by the owner's pictures). The shaft = the wall's front + side face; the base
# block stands on the running line, centred under the wall, both sides the same.
const PILLARS := {                 # D151: pictures resized near their size on screen (shaft 112 px) + sharpened
	"vine": ["pillar_vine", 78, 190, 29, 631], "lava_dark": ["pillar_lava_dark", 95, 207, 36, 704],
	"wood_gold": ["pillar_wood_gold", 81, 193, 30, 550], "brick_lava": ["pillar_brick_lava", 93, 205, 35, 634],
	"slime": ["pillar_slime", 95, 207, 36, 631], "sand_blue": ["pillar_sand_blue", 85, 197, 32, 565],
	"fire_chain": ["pillar_fire_chain", 85, 197, 32, 654],
	"vine_bloom": ["pillar_vine_bloom", 78, 190, 29, 628],     # D151 owner: the new wood wall (flower vines)
}
const WIDE_ONE_PILLAR := true       # D152 owner: a wide wall = one wider pillar (false = a row of pillars)
const PILLAR_STD_W := {"vine": 268, "lava_dark": 302, "wood_gold": 273, "brick_lava": 299, "slime": 303,
	"sand_blue": 283, "fire_chain": 282, "vine_bloom": 267}   # width of the standard pictures (px)
const PILLAR_ORDER := ["sand_blue", "vine", "slime", "lava_dark", "brick_lava", "vine_bloom"]   # D151: the order they come in
const PILLAR_NEW_M := 350.0        # D151 owner: a new wall look every 300-400 m
const PILLAR_POOL := {             # which pictures each land / material mixes (a different mix per region)
	"frost": ["sand_blue", "vine", "sand_blue", "slime"], "purple": ["slime", "lava_dark", "brick_lava", "sand_blue", "slime", "lava_dark", "brick_lava", "sand_blue", "slime", "vine"],
	"tile": ["brick_lava", "lava_dark", "sand_blue", "brick_lava"], "red": ["fire_chain", "lava_dark"], "wood": ["vine_bloom"],
	# D153 owner: vines melt into the purple land: there they are rare (1 in 10 stone walls; the wood wall
	# is the old wood picture 3 times in 4). "" = the old wall picture
	"wood_purple": ["vine_bloom", "", "", ""],
}
var new_walls := Tuning.NEW_WALLS


func glass_glint(v: Dictionary, xl: float, xr: float, yb: float, yt: float) -> void:
	## D163: one big band of light slides down the glass as you come closer (big shapes are all the eye keeps at speed)
	var near := clampf((xl - px) / 14.0, 0.0, 1.0)
	var c := lerpf(yb + 0.7, yt + 0.6, near)
	var sl := (xr - xl) * 0.9
	for q in [[0.34, 0.20], [0.20, 0.34]]:
		var hh: float = q[0]
		var pts := PackedVector2Array([Vector2(xl, c - hh), Vector2(xr, c - hh + sl), Vector2(xr, c + hh + sl), Vector2(xl, c + hh)])
		var scr := PackedVector2Array()
		for p in pts:
			scr.append(w2s(v, p.x, clampf(p.y, yb, yt)))
		if absf(scr[0].y - scr[3].y) > 2.0 and absf(scr[1].y - scr[2].y) > 2.0:
			draw_colored_polygon(scr, Color(1, 1, 1, q[1]))


func wall_on_land(o: Dictionary) -> bool:
	## D151 owner: the new pillars have a ground base, so only walls standing on the land get them.
	## On bricks, bridges and over the sea the old walls stay as they are. Both borders must be on land.
	if not o.has("on_land"):
		var x0: float = o["x"]
		var x1: float = x0 + float(o["w"]) + WALL_DEPTH_M
		var m := x0 - origin
		var ok: bool = float(o.get("base", 0.0)) == 0.0 and not o.get("deep", false) and land_x(x0) != "" \
				and not (m >= Tuning.WATER_FROM_M and m < Tuning.WATER_TO_M) \
				and pit_at(x0).is_empty() and pit_at(x1).is_empty()
		o["on_land"] = ok
	return o["on_land"]


func pillar_for(o: Dictionary) -> String:
	var mat: String = o["mat"]
	if mat == "glass" or o.get("gold", false):
		return ""                           # glass and gold walls keep their own look (they mean something)
	if not wall_on_land(o):
		return ""                           # D151: bricks / bridges / sea: the old wall
	if o.has("drop_y"):
		return "fire_chain"                 # D151 owner: the falling wall is our fire pillar
	var pool: Array = PILLAR_POOL.get(mat, [])
	if mat == "wood" and Tuning.land_at(float(o["x"]) - origin) == "purple":
		pool = PILLAR_POOL["wood_purple"]
	if mat == "brick":
		pool = PILLAR_POOL.get(Tuning.land_at(float(o["x"]) - origin), PILLAR_POOL["frost"])
		# D151 owner: new wall looks come in slowly: 2 at the start, one more every PILLAR_NEW_M,
		# then the land's own mix (later lands and every loop: all of them)
		var n_open := 2 + int(fposmod(float(o["x"]) - origin, Tuning.LAND_LOOP_M) / PILLAR_NEW_M)
		var open := PILLAR_ORDER.slice(0, mini(n_open, PILLAR_ORDER.size()))
		if open.size() < PILLAR_ORDER.size():
			pool = open.duplicate()
			pool.append(open[open.size() - 1])        # the newest look shows up more (you notice it)
	if float(o["w"]) > 1.0 and mat == "brick" and not WIDE_ONE_PILLAR:
		pool = pool.filter(func(k): return k in ["sand_blue", "brick_lava", "slime", "lava_dark"])   # wide: masonry rows read as one wall
		if pool.is_empty():
			pool = ["brick_lava"]
	if pool.is_empty():
		return ""
	if not o.has("pillar"):
		o["pillar"] = pool[absi(int(float(o["x"]) * 7.0)) % pool.size()]   # fixed per wall (no flicker)
	return o["pillar"]


func draw_pillar(v: Dictionary, o: Dictionary, x0: float, y0: float, w: float, top: float, tint: Color) -> bool:
	## the picture in 3 slices: the top cap and the base block keep their shape, the shaft between them
	## stretches to the wall's height. A wide wall is one wider pillar (D152; a row when WIDE_ONE_PILLAR is off).
	if not new_walls:
		return false
	var key := pillar_for(o)
	if key == "" or not wtex.has(String(PILLARS[key][0])):
		return false
	var p: Array = PILLARS[key]
	var tex: Texture2D = wtex[String(p[0])]
	var ts := tex.get_size()
	var d := WALL_DEPTH_M
	var full_w := w + d
	var n := maxi(1, int(round(full_w / 0.75)))
	var pw := full_w / float(n)
	var pk := ts.x / float(PILLAR_STD_W.get(key, ts.x))   # D151: HD pictures are bigger: same shape
	var sl := float(p[1]) * pk
	var sr := float(p[2]) * pk
	var it := float(p[3]) * pk
	var ib := float(p[4]) * pk
	var mpp := pw / (sr - sl)                   # metres per picture pixel (across)
	var cap_px := (ib - it) * 0.07
	var base_px := (ib - it) * 0.1
	var cap_m := cap_px * mpp
	var base_m := base_px * mpp
	var top_m := top + d
	var mid_m := maxf(top_m - y0 - cap_m - base_m, 0.1)
	if n >= 2 and WIDE_ONE_PILLAR:
		# D152 owner: a wide wall is ONE wider pillar: its left and right sides keep their shape, the
		# middle of the stone repeats (mirrored each time, so no join shows) as far as the wall needs
		mpp = 0.75 / (sr - sl)
		o["_foot"] = [x0 - sl * mpp * 0.62, x0 + full_w + (ts.x - sr) * mpp * 0.62]
		cap_m = cap_px * mpp
		base_m = base_px * mpp
		mid_m = maxf(top_m - y0 - cap_m - base_m, 0.1)
		var above2 := it * mpp
		var rows := [[y0, base_m, ib - base_px, base_px], [y0 + base_m, mid_m, it + cap_px, ib - base_px - it - cap_px],
			[y0 + base_m + mid_m, cap_m + above2, 0.0, it + cap_px]]
		var e := (sr - sl) * 0.2                         # how much of the shaft each side keeps
		var lx := sl + e
		var rx := sr - e
		for r in rows:
			var dy: float = r[0]
			var dh: float = r[1]
			var sy: float = r[2]
			var sh: float = r[3]
			# left side (with what sticks out on the left), right side, then the middle
			draw_texture_rect_region(tex, wrect(v, x0 - sl * mpp, dy, lx * mpp, dh), Rect2(0, sy, lx, sh), tint)
			draw_texture_rect_region(tex, wrect(v, x0 + full_w - e * mpp, dy, (ts.x - rx) * mpp, dh), Rect2(rx, sy, ts.x - rx, sh), tint)
			var mx := x0 + e * mpp
			var m_end := x0 + full_w - e * mpp
			var tw := (rx - lx) * mpp
			var flip := false
			while mx < m_end - 0.001:
				var cw := minf(tw, m_end - mx)
				var cpx := cw / mpp
				if flip:
					# mirrored: flip the drawing across the tile's own middle (a negative width draws nothing)
					var fr := wrect(v, mx, dy, cw, dh)
					draw_set_transform_matrix(cur_xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(fr.position.x * 2.0 + fr.size.x, 0)))
					draw_texture_rect_region(tex, fr, Rect2(rx - cpx, sy, cpx, sh), tint)
					draw_set_transform_matrix(cur_xf)
				else:
					draw_texture_rect_region(tex, wrect(v, mx, dy, cw, dh), Rect2(lx, sy, cpx, sh), tint)
				mx += cw
				flip = not flip
		return true
	o["_foot"] = [x0 - sl * mpp * 0.62, x0 + full_w + (ts.x - sr) * mpp * 0.62]   # D169: the stone base's real width
	for i in n:
		var px0 := x0 + pw * float(i) - sl * mpp     # where the picture's left edge goes
		var img_w := ts.x * mpp
		# base block (and the glow under it)
		draw_texture_rect_region(tex, wrect(v, px0, y0, img_w, base_m), Rect2(0, ib - base_px, ts.x, base_px), tint)
		# shaft
		draw_texture_rect_region(tex, wrect(v, px0, y0 + base_m, img_w, mid_m), Rect2(0, it + cap_px, ts.x, ib - base_px - it - cap_px), tint)
		# top cap and the glow above it
		var above := it * mpp
		draw_texture_rect_region(tex, wrect(v, px0, y0 + base_m + mid_m, img_w, cap_m + above), Rect2(0, 0, ts.x, it + cap_px), tint)
	return true


func tile_tex(v: Dictionary, tex: Texture2D, x0: float, y0: float, w: float, h: float, tw: float, th: float, mod: Color) -> void:
	## cover a w x h metre rectangle with a picture tiled every tw x th metres (last tiles cut)
	var ts := tex.get_size()
	var x := 0.0
	while x < w - 0.001:
		var cw := minf(tw, w - x)
		var y := 0.0
		while y < h - 0.001:
			var ch := minf(th, h - y)
			var src := Rect2(0, ts.y * (1.0 - ch / th), ts.x * cw / tw, ts.y * ch / th)
			draw_texture_rect_region(tex, wrect(v, x0 + x, y0 + y, cw, ch), src, mod)
			y += th
		x += tw


func draw_stuck_over(v: Dictionary) -> void:
	## D82: stuck in a thin wall's hole: the wall below (and above) the hole is drawn over Gappi,
	## so the legs are hidden inside the wall and the upper body shows in the hole
	if state != "dead" or death_wall.is_empty() or not death_cause.to_upper().contains("STUCK"):
		return
	var o := death_wall
	if float(o["w"]) > 1.0 or o["hole"] == null or wtex.is_empty():
		return
	var band := hole_band(o["hole"])
	var base := float(o.get("base", 0.0))
	var spec: Array = WALL_TEX.get(o["mat"], WALL_TEX["brick"])
	var tex: Texture2D = wtex.get(spec[0])
	if tex == null:
		return
	var x0: float = o["x"] - 0.12
	var w: float = float(o["w"]) + 0.24
	if band.x > base:
		tile_tex(v, tex, x0, base, w, band.x - base, minf(float(spec[1]), w), float(spec[2]), Color.WHITE)
	if wtex.has("hole_ring") and band.y > band.x:
		var hb := band.y - band.x
		var rw := float(o["w"]) + WALL_DEPTH_M
		draw_texture_rect_region(wtex["hole_ring"], wrect(v, float(o["x"]), band.x, rw, hb * 0.32),
			Rect2(0, wtex["hole_ring"].get_size().y * 0.68, wtex["hole_ring"].get_size().x, wtex["hole_ring"].get_size().y * 0.32))


func hole_look() -> int:
	## D163 owner: Gappi = the soft portal, Gapster (and Gaplord) = the wall snapped open. Both as wide as the wall.
	return 1 if gappi_form() == 0 else 2


func fan(P: PackedVector2Array, C: PackedColorArray, U: PackedVector2Array, I: PackedInt32Array, tex: Texture2D) -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), I, P, C, U, PackedInt32Array(), PackedFloat32Array(), tex.get_rid() if tex != null else RID())


func hole_edge(c: Vector2, a: float, b: float, i: int, n: int, e: float) -> Vector2:
	var an := TAU * i / float(n)
	return Vector2(c.x + signf(cos(an)) * a * pow(absf(cos(an)), e), c.y + signf(sin(an)) * b * pow(absf(sin(an)), e))


func draw_hole_fit(v: Dictionary, xl: float, xr: float, yb: float, yt: float, mod: Color, dark: Color, h: Dictionary, w: float) -> void:
	if hole_look() == 2:
		draw_hole_cut(v, xl, xr, yb, yt, mod, dark)
		return
	## A: the galaxy ring bent to the wall: it touches both sides of the wall and never sticks out
	var n := 72
	var c := Vector2((xl + xr) * 0.5, (yb + yt) * 0.5)
	var a := (xr - xl) * 0.5
	var b := (yt - yb) * 0.5
	var ppm: float = v["ppm"]
	# the cut in the stone: a soft dark edge just around the hole, so it sits IN the wall (kept inside the wall)
	for k in 3:
		var sh := PackedVector2Array()
		var g := 0.05 - 0.015 * k
		for i in n:
			var q := hole_edge(c, a, b + g, i, n, 0.74)
			sh.append(w2s(v, q.x, q.y))
		draw_colored_polygon(sh, Color(0.05, 0.02, 0.12, 0.28))
	var P := PackedVector2Array([w2s(v, c.x, c.y)])
	var U := PackedVector2Array([Vector2(0.5, 0.5)])
	var C := PackedColorArray([mod])
	var I := PackedInt32Array()
	var th := minf(0.12, b * 0.4)
	var body := PackedVector2Array()
	for i in n:
		var an := TAU * i / float(n)
		var dir := Vector2(cos(an), -sin(an)) * 0.5
		var o := hole_edge(c, a, b, i, n, 0.74)
		var q := hole_edge(c, a - th, b - th * 1.15, i, n, 0.8)
		P.append(w2s(v, q.x, q.y)); U.append(Vector2(0.5, 0.5) + dir * 0.72); C.append(mod)
		P.append(w2s(v, o.x, o.y)); U.append(Vector2(0.5, 0.5) + dir * 0.96); C.append(mod)
		body.append(w2s(v, o.x, o.y))
		var j := (i + 1) % n
		I.append_array([0, 1 + i * 2, 1 + j * 2, 1 + i * 2, 2 + i * 2, 2 + j * 2, 1 + i * 2, 2 + j * 2, 1 + j * 2])
	draw_colored_polygon(body, Color(0.20, 0.10, 0.45) * mod)
	fan(P, C, U, I, wtex["hole_ring"])


func draw_hole_cut(v: Dictionary, xl: float, xr: float, yb: float, yt: float, mod: Color, dark: Color) -> void:
	## B: the wall snapped open from side to side: broken, curved lips above and below, galaxy light on the cut
	var n := 22
	var hgt := yt - yb
	var arch := minf(0.17, hgt * 0.22)
	var lip := minf(0.20, hgt * 0.3)
	var seed_v := xl * 3.7
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for i in n + 1:
		var f := float(i) / n
		var u := f * 2.0 - 1.0
		var rough := 0.022 * sin(f * 23.0 + seed_v) + 0.016 * sin(f * 41.0 + seed_v * 2.0)
		var x := lerpf(xl, xr, f)
		top.append(Vector2(x, yt - arch * u * u * absf(u) + rough))
		bot.append(Vector2(x, yb))        # D171 owner: always a straight floor (air holes too): he runs on it inside the wall
	var t := Time.get_ticks_msec() / 1000.0
	var mid := (yb + yt) * 0.5
	var vio := Color(0.62, 0.36, 1.0) * mod
	var blu := Color(0.36, 0.45, 1.0) * mod
	var hot := Color(0.93, 0.80, 1.0) * mod
	var rows := [0.0, 0.05, 0.16, 0.45, 1.0]            # from a lip to the middle
	var cols := [hot, vio, Color(0.25, 0.14, 0.62) * mod, dark.lerp(Color(0.10, 0.06, 0.28) * mod, 0.6), dark]
	for side in [top, bot]:
		if side == bot:
			cols = [Color(0.34, 0.22, 0.75) * mod, Color(0.22, 0.14, 0.55) * mod, Color(0.12, 0.08, 0.32) * mod, dark, dark]
		var P := PackedVector2Array()
		var C := PackedColorArray()
		var I := PackedInt32Array()
		for r in rows.size():
			for i in n + 1:
				var e: Vector2 = side[i]
				P.append(w2s(v, e.x, lerpf(e.y, mid, rows[r])))
				var sw := 0.5 + 0.5 * sin(float(i) * 0.55 + t * 3.0 + r)
				C.append((cols[r] as Color).lerp(blu, 0.35 * sw if r in [1, 2] else 0.0))
		for r in rows.size() - 1:
			for i in n:
				var q := r * (n + 1) + i
				I.append_array([q, q + 1, q + n + 2, q, q + n + 2, q + n + 1])
		fan(P, C, PackedVector2Array(), I, null)
	# stars inside
	for i in 9:
		var fx2 := fposmod(sin(float(i) * 12.9 + seed_v) * 43.7, 1.0)
		var fy := fposmod(sin(float(i) * 78.2 + seed_v) * 15.3, 1.0)
		var tw := 0.35 + 0.65 * absf(sin(t * 2.0 + i))
		draw_circle(w2s(v, lerpf(xl + 0.08, xr - 0.08, fx2), lerpf(yb + 0.15, yt - lip, fy)), (0.006 + 0.006 * fx2) * float(v["ppm"]), Color(0.85, 0.85, 1.0, 0.8 * tw))
	# the open sides: soft light that fades toward the middle of the wall
	for sd in [[xl, 1.0], [xr, -1.0]]:
		var P2 := PackedVector2Array()
		var C2 := PackedColorArray()
		for r in [[0.0, 0.75], [0.025, 0.35], [0.12, 0.0]]:
			var x2: float = float(sd[0]) + float(sd[1]) * float(r[0])
			var e0: Vector2 = top[0] if sd[1] > 0.0 else top[n]
			var e1: Vector2 = bot[0] if sd[1] > 0.0 else bot[n]
			P2.append(w2s(v, x2, e0.y)); C2.append(Color(vio.r, vio.g, vio.b, r[1]))
			P2.append(w2s(v, x2, e1.y)); C2.append(Color(vio.r, vio.g, vio.b, r[1]))
		fan(P2, C2, PackedVector2Array(), PackedInt32Array([0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4]), null)
	# the bright broken edge
	var ls := PackedVector2Array()
	for e in top: ls.append(w2s(v, e.x, e.y))
	draw_polyline(ls, Color(vio.r, vio.g, vio.b, 0.45), 0.05 * float(v["ppm"]), true)
	draw_polyline(ls, hot, 0.018 * float(v["ppm"]), true)


func draw_hole(v: Dictionary, o: Dictionary, w: float, base: float) -> void:
	## D80: opening = the swirl growing; open = the galaxy ring (wide walls: a tunnel with a ring at
	## each end); closing = the ring turns orange-red like heat while it shrinks. The picture is the
	## exact size of the hole you can fit through.
	var h = o["hole"]
	if h == null or o["passed"]:
		return
	var x0: float = o["x"]
	if not h.get("locked", true):
		var pv: Dictionary = (h as Dictionary).duplicate()
		lock_hole(pv)
		var pb := hole_band(pv)
		var grow := clampf(float(h["ran"]) / maxf(float(h["ready_m"]), 0.01), 0.0, 1.0)
		if pb.y > pb.x and wtex.has("hole_swirl"):
			var c := Vector2(x0 + (w + WALL_DEPTH_M) * 0.5, (pb.x + pb.y) * 0.5)
			var hh: float = (pb.y - pb.x) * (0.35 + 0.65 * grow)
			var sw := minf(hh * 0.8, w + WALL_DEPTH_M)      # inside the wall
			draw_texture_rect(wtex["hole_swirl"], wrect(v, c.x - sw * 0.5, c.y - hh * 0.5, sw, hh), false)
		return
	var band := hole_band(h)
	if band.y <= band.x:
		return
	var hb: float = band.y - band.x
	var cy := (band.x + band.y) * 0.5
	var heat := 0.0
	if hole_is_shrinking(h) and h["open_m"] > 0.0:
		heat = clampf(1.0 - (float(h["open_m"]) - float(h["ran"])) / maxf(float(h["shrink_m"]), 0.01), 0.0, 1.0)
	var mod := Color.WHITE.lerp(Color(1.0, 0.45, 0.2), maxf(heat, 0.25 if hole_is_shrinking(h) else 0.0))
	# owner: the violet ring and the black inside stay INSIDE the wall (front face + its side face)
	var d := WALL_DEPTH_M
	# D88 owner: no square: thin walls get a dark oval inside the ring, wide walls only the round tunnel
	var dark := Color(0.03, 0.02, 0.07).lerp(Color(0.25, 0.06, 0.02), heat)
	if wtex.has("hole_ring") and (w <= 1.0 or hole_look() == 2):
		draw_hole_fit(v, x0 - (0.05 if o["mat"] == "glass" else 0.0), x0 + w + d, band.x, band.y, mod, dark, h, w)
		return
	if w <= 1.0 or not wtex.has("hole_tunnel"):
		var ov := PackedVector2Array()
		for i in 32:
			var an := TAU * i / 32.0
			ov.append(w2s(v, x0 + (w + d) * 0.5 + cos(an) * (w + d) * 0.5, cy + sin(an) * hb * 0.5))
		draw_colored_polygon(ov, dark)
	if w > 1.0 and wtex.has("hole_tunnel"):
		# wide wall: a ring at each end, inside the wall; the black between them curves into them
		var rw := minf(hb * 0.6, w * 0.3)
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var rx := rw * 0.5
		var ryy := hb * 0.5
		var lc := x0 + rx                               # left ring centre
		var rc := x0 + w + d - rx                       # right ring centre
		var span := rc - lc + 2.0 * rx
		for i in 17:                                    # left end: half ellipse, top -> bottom
			var a := PI * 0.5 + PI * i / 16.0
			var p := Vector2(lc + cos(a) * rx, cy + sin(a) * ryy)
			pts.append(w2s(v, p.x, p.y))
			uvs.append(Vector2((p.x - (lc - rx)) / span, 1.0 - (p.y - (cy - ryy)) / (2.0 * ryy)))
		for i in 17:                                    # right end: half ellipse, bottom -> top
			var a := -PI * 0.5 + PI * i / 16.0
			var p := Vector2(rc + cos(a) * rx, cy + sin(a) * ryy)
			pts.append(w2s(v, p.x, p.y))
			uvs.append(Vector2((p.x - (lc - rx)) / span, 1.0 - (p.y - (cy - ryy)) / (2.0 * ryy)))
		draw_polygon(pts, PackedColorArray([mod]), uvs, wtex["hole_tunnel"])
		if wtex.has("hole_ring"):
			# D170 owner: two holes, each fitted to its end of the wall, joined by plain black space (no light, no lines)
			draw_hole_fit(v, lc - rx, lc + rx, band.x, band.y, mod, dark, h, 0.5)
			draw_hole_fit(v, rc - rx, rc + rx, band.x, band.y, mod, dark, h, 0.5)
	elif wtex.has("hole_ring"):
		# thin wall: the ring is the hole's rim (a little bigger, so its glow covers the dark box's edges)
		draw_texture_rect(wtex["hole_ring"], wrect(v, x0 - 0.06, band.x - 0.08, w + d + 0.12, hb + 0.16), false, mod)
	# timer ring (how long until it snaps shut): dev mode only (owner)
	if h["open_m"] > 0.0 and show_debug:
		var left := clampf((h["open_m"] - h["ran"]) / h["open_m"], 0.0, 1.0)
		var tc := w2s(v, x0 + w * 0.5, (Tuning.WALL_H + maxf(base, 0.0)) * 0.5 + 0.9)
		draw_arc(tc, 0.3 * float(v["ppm"]), -PI / 2, -PI / 2 + TAU * left, 32, Color.WHITE if left > 0.2 else Color(1, 0.3, 0.3), 4)


func draw_wall_drawn(v: Dictionary, o: Dictionary, is_target: bool) -> void:
	var ppm: float = v["ppm"]
	if o["broken"]:
		# glass shards on the floor
		for i in 4:
			draw_rect(wrect(v, o["x"] + i * 0.25, 0.0, 0.12, 0.06), Color(0.7, 0.9, 1.0, 0.6))
		return
	var col := Color(0.62, 0.3, 0.22)
	if o["mat"] == "glass":
		col = Color(0.6, 0.85, 1.0, 0.45)
	elif o["mat"] == "wood":
		col = Color(0.55, 0.37, 0.2)
	elif o["mat"] == "red":
		col = Color(0.72, 0.1, 0.14)
	var base: float = -3.0 if o.get("deep", false) else float(o.get("base", 0.0))   # bridge walls go down into the gap; brick walls start on the brick
	var dy := float(o.get("drop_y", 0.0))
	if dy > 0.0:
		# D68: a drop wall waiting in the sky: its shadow on the ground warns you
		var sh_k := clampf(1.0 - dy / Tuning.DROP_FROM_Y, 0.2, 1.0)
		draw_rect(wrect(v, o["x"] - 0.1, base - 0.02, o["w"] + 0.2, 0.06), Color(0, 0, 0, 0.5 * sh_k))
		var arrow := w2s(v, o["x"] + o["w"] * 0.5, base + 0.6)
		draw_colored_polygon(PackedVector2Array([arrow, arrow + Vector2(-9, -14), arrow + Vector2(9, -14)]), Color(1, 0.4, 0.3, 0.8))
	draw_rect(wrect(v, o["x"], base + dy, o["w"], Tuning.WALL_H - base), col)
	if o["mat"] == "brick" or o["mat"] == "red":
		var y := 0.25
		while y < Tuning.WALL_H:
			var a := w2s(v, o["x"], y + dy)
			draw_line(a, a + Vector2(o["w"] * ppm, 0), Color(0.45, 0.2, 0.15) if o["mat"] == "brick" else Color(0.4, 0.03, 0.06), 2)
			y += 0.25
	elif o["mat"] == "wood":
		var px2: float = o["x"] + 0.3
		while px2 < o["x"] + o["w"]:
			var a3 := w2s(v, px2, base)
			draw_line(a3, a3 + Vector2(0, -(Tuning.WALL_H - base) * ppm), Color(0.38, 0.24, 0.12), 3)
			px2 += 0.3
	if dy > 0.0:
		return
	var h = o["hole"]
	if h != null and not o["passed"] and not h.get("locked", true):
		# D44: before the ripple finishes, show only the outline at the height it would lock now
		var pv: Dictionary = (h as Dictionary).duplicate()
		lock_hole(pv)
		var pb := hole_band(pv)
		if pb.y > pb.x:
			var pr := wrect(v, o["x"] - 0.08, pb.x, o["w"] + 0.16, pb.y - pb.x)
			draw_rect(pr, Color(0.7, 0.3, 1.0, 0.25))
			draw_rect(pr, Color(0.8, 0.5, 1.0, 0.9), false, 2.0)
	elif h != null and not o["passed"]:
		var band := hole_band(h)
		var opening := 1.0
		if band.y > band.x:
			var bh := (band.y - band.x) * opening
			var bc := (band.x + band.y) * 0.5
			var r := wrect(v, o["x"] - 0.08, bc - bh * 0.5, o["w"] + 0.16, bh)
			draw_rect(r, Color(0.02, 0.01, 0.05))
			var rim := Color(0.7, 0.3, 1.0)
			if hole_is_shrinking(h):
				rim = Color(1.0, 0.3, 0.4)
			draw_rect(r, rim, false, 3.0)
		# timer ring
		if h["open_m"] > 0.0:
			var left := clampf((h["open_m"] - h["ran"]) / h["open_m"], 0.0, 1.0)
			var c := w2s(v, o["x"] + o["w"] * 0.5, (Tuning.WALL_H + maxf(base, 0.0)) * 0.5 + 0.9)
			draw_arc(c, 0.3 * ppm, -PI / 2, -PI / 2 + TAU * left, 32, Color.WHITE if left > 0.2 else Color(1, 0.3, 0.3), 4)
	if is_target:
		var tp := w2s(v, o["x"] + o["w"] * 0.5, Tuning.HOLE_H + 0.3)
		draw_colored_polygon(PackedVector2Array([tp, tp + Vector2(-10, -16), tp + Vector2(10, -16)]), Color(1, 1, 1, 0.8))


func form_unlocked(i: int) -> bool:
	return crystals_ever >= int(Tuning.FORMS[i]["items"]) or forms_bought.has(i)   # D130: crystals ever earned


func gappi_form() -> int:
	## D67: which form to draw. D98: the player may pick any unlocked form (form_sel); -1 = the highest
	var f := 0
	for i in Tuning.FORMS.size():
		if form_unlocked(i):
			f = i
	if form_sel >= 0 and form_sel <= f and form_unlocked(form_sel):
		return form_sel
	return f


func gain_items(n: int, why: String) -> void:
	if tutorial or batch_on or n <= 0:
		return
	if not test_tpl.is_empty():
		# test bench: show it, but it does not count
		popup(px + 1.5, ry + 2.4, "+%d CRYSTAL (test: not saved)" % n, Color(0.75, 0.65, 1.0))
		return
	items += n
	crystals_ever += n                 # D130
	items_run += n
	popup(px + 1.5, ry + 2.4, "+%d CRYSTAL%s  %s" % [n, "S" if n > 1 else "", why], Color(0.75, 0.65, 1.0))
	check_unlocks()
	if not why.contains("PERFECT"):
		celebrate()                    # D147 owner; D159 owner: not for the Perfect-streak crystal (only new best etc.)
	pass   # D145 owner: no square particles around Gappi (was: burst(px + Tuning.HITBOX_W * 0.5, ry + 0.66, Color(0.7, 0.6,)
	play("crystal" if sfx.has("crystal") else "bullseye", 1.0 if sfx.has("crystal") else 1.5)


func check_unlocks() -> void:
	## D89 owner: 5 crystals -> gold Gappi (shown once, worn right away)
	if not gold_unlocked and crystals_ever >= Tuning.GOLD_SKIN_ITEMS and not spr_gold.is_empty():
		gold_unlocked = true
		if not skins_owned.has("gold"):
			skins_owned.append("gold")
		unlock_pending = "gold"            # D96 owner: a popup at game over (Use / Play again)
		write_save()
		if state == "play":
			celebrate()                    # D147 owner


func ell(c: Vector2, rx: float, ry2: float, col: Color, n := 22) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry2))
	draw_colored_polygon(pts, col)


func ear(base: Vector2, ang: float, length: float, w: float, out_c: Color, in_c: Color) -> void:
	## a long floppy ear from base, pointing at ang (radians, y up), rounded tip
	var d := Vector2(cos(ang), sin(ang))
	var n := Vector2(-d.y, d.x)
	var pts := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		var ww := w * sin(PI * (0.15 + 0.85 * t)) * (1.0 - 0.25 * t)
		pts.append(base + d * length * t + n * ww)
		inner.append(base + d * length * t * 0.92 + n * ww * 0.5)
	for i in range(11, -1, -1):          # (skip the tip: no repeated point)
		var t := float(i) / 12.0
		var ww := w * sin(PI * (0.15 + 0.85 * t)) * (1.0 - 0.25 * t)
		pts.append(base + d * length * t - n * ww)
		inner.append(base + d * length * t * 0.92 - n * ww * 0.5)
	draw_colored_polygon(pts, out_c)
	draw_colored_polygon(inner, in_c)


func crystal(c: Vector2, w: float, h: float, tilt: float, col: Color) -> void:
	var up := Vector2(sin(tilt), cos(tilt))
	var side := Vector2(up.y, -up.x)
	draw_colored_polygon(PackedVector2Array([c - side * w * 0.5, c + up * h * 0.35 - side * w * 0.5,
		c + up * h, c + up * h * 0.35 + side * w * 0.5, c + side * w * 0.5]), col)
	draw_colored_polygon(PackedVector2Array([c, c + up * h * 0.35 + side * w * 0.5, c + up * h]),
		col.lightened(0.35))


const RUN_ORDER := ["run_1", "run_2", "run_4", "run_6", "run_5", "run_7", "run_8", "run_2"]
# D161: Gaplord's run sheet: long step -> mid -> tucked -> mid, twice (frames 1,3,5,8 long; 2,6 tucked; 4,7 mid)
const RUN_ORDER_LORD := ["run_1", "run_4", "run_2", "run_7", "run_5", "run_8", "run_6", "run_3"]
const RUN_STEP_M := 0.5           # metres of running per run picture (owner: a little calmer)


func runner_frame() -> String:
	## D78: which picture of the character to show now
	if state == "dead":
		var c := death_cause.to_upper()
		if c.contains("CRUSH"):
			return "crush_1" if dead_t < 0.08 else ("crush_2" if dead_t < 0.2 else "crush_3")
		if c.contains("STUCK"):
			return "stuck"
		if c.contains("SPLASH"):
			return "splash"
		if c.contains("FELL") or c.contains("EDGE"):
			return "falling"
		# D79: the owner's hit pictures, then a random dazed ending (stars spin over the head)
		var first := "headhit" if c.contains("HEAD") else ("bodyhit" if (c.contains("BONK") or c.contains("LATE")) else "hit")
		return first if dead_t < 0.4 else daze_pick
	if belly_t > 0.1:
		return "blow"                                    # blowing the galaxy stream at the wall
	if not on_ground:
		var long_jump := spring_air or (not jump_released and rise_t > 0.2)
		if vy > 3.0:
			return "jump_2" if rise_t < 0.08 else "jump_3"
		if vy > -3.0:
			return "jump_top" if long_jump else "jump_3"
		return "jump_5"
	if victory_t >= 0.0 and victory_t < 0.8:
		return "victory_%d" % (int(victory_t / 0.2) + 1)
	if squash > 0.12:
		return "jump_1"                                  # landing: crouched
	if state != "play":
		return "run_1"
	var ro: Array = RUN_ORDER_LORD if (gappi_form() == 2 and lord_spr.has("run_1")) else RUN_ORDER
	return ro[int(leg_t / RUN_STEP_M) % ro.size()]


func draw_runner(v: Dictionary) -> void:
	if spr.size() > 0:
		draw_runner_art(v)
	else:
		draw_runner_drawn(v)


func draw_runner_art(v: Dictionary) -> void:
	## D78: the owner's pictures. Belly on the runner's body centre (or feet on the ground),
	## same scale for all, a little squash and stretch, evolution shown as crystals around it.
	var fr := runner_frame()
	if not spr.has(fr):
		fr = "run_1"
	var ra := runner_art(fr)
	var tex: Texture2D = ra["tex"]
	var m: Dictionary = ra["m"]
	var art_ppm: float = ra["ppm"]
	var belly_y: float = ra["belly"]
	var k: float = float(v["ppm"]) / art_ppm
	var a: Dictionary = m["anchor"]
	var cx := px + Tuning.HITBOX_W * 0.5
	# D84: a death at a wall is drawn where it happened: stuck = in the hole (legs in the wall),
	# a hit = pressed against the wall's face (the hitbox touches it before the picture would)
	if state == "dead" and not death_wall.is_empty():
		var wx: float = death_wall["x"]
		if death_cause.to_upper().contains("STUCK") and float(death_wall["w"]) <= 1.0:
			cx = wx + (float(death_wall["w"]) + WALL_DEPTH_M) * 0.5
		elif fr in ["hit", "headhit", "bodyhit"]:
			cx = wx - 0.25
	var at: Vector2
	if a["on"] == "belly":
		at = w2s(v, cx, ry + belly_y)
	else:
		at = w2s(v, cx, ry)
	var sq := 0.0 if state == "dead" else squash
	var sc := Vector2(k * (1.0 + sq * 0.6), k * (1.0 - sq * 0.6))
	# D79: a running bounce and a little lean, so the run never looks like one picture
	var rot := 0.0
	if fr.begins_with("run_"):
		var ph := leg_t / (RUN_STEP_M * 2.0) * TAU
		at.y -= absf(sin(ph)) * 0.06 * float(v["ppm"])
		rot = sin(ph) * 0.05
	# soft shadow on the ground under Gappi (when standing on something)
	if on_ground or state == "dead":
		var g := w2s(v, cx, ry)
		var sw := 0.36 * float(v["ppm"])
		var pts := PackedVector2Array()
		for i in 20:
			var t := TAU * i / 20.0
			pts.append(g + Vector2(cos(t) * sw, sin(t) * sw * 0.18))
		draw_colored_polygon(pts, Color(0, 0, 0, 0.28))
	var mod := Color.WHITE
	if fever_t > 0.0:
		mod = Color(1.0, 0.92, 0.7)
	if flash_t > 0.0:
		mod = Color(1.25, 1.25, 1.25)
	# evolution: Gapster / Gaplord get crystals circling them (until they have their own pictures)
	var form := gappi_form() if show_debug else 0   # D103 owner: the turning crystals only in dev mode
	if form > 0:
		var now := Time.get_ticks_msec() / 1000.0
		var c0 := w2s(v, cx, ry + 0.75)
		for i in 3 * form:
			var ang := now * (1.2 + 0.3 * form) + i * TAU / (3 * form)
			var p := c0 + Vector2(cos(ang) * 0.55, sin(ang) * 0.25) * float(v["ppm"])
			var s := (0.07 + 0.03 * form) * float(v["ppm"])
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.6), p + Vector2(s * 0.6, 0), p + Vector2(0, s * 0.6), p + Vector2(-s * 0.6, 0)]),
				Color(0.7, 0.6, 1.0, 0.9) if i % 2 == 0 else Color(0.55, 0.85, 1.0, 0.9))
	wxf(shake_off + at, rot, sc)
	draw_texture_rect(tex, Rect2(Vector2(-float(a["x"]), -float(a["y"])), Vector2(float(m["w"]), float(m["h"]))), false, mod)
	wxf(shake_off)
	# D79: dizzy stars spinning over the head after a hit
	var own_stars := gappi_form() == 2 and lord_spr.has(fr) and fr.begins_with("dazed")   # D161: drawn in his pictures
	if state == "dead" and dead_t > 0.1 and not own_stars and (fr.begins_with("dazed") or fr.ends_with("hit")):
		var hy := 0.35 if fr == "dazed_flat" else 1.0
		var hc := w2s(v, cx, ry + hy)
		var now2 := Time.get_ticks_msec() / 1000.0
		for i in 3:
			var ang2 := now2 * 4.0 + i * TAU / 3.0
			var sp2 := hc + Vector2(cos(ang2) * 0.32, sin(ang2) * 0.09) * float(v["ppm"])
			var r2 := 0.07 * float(v["ppm"])
			var star := PackedVector2Array()
			for j in 10:
				var rr := r2 if j % 2 == 0 else r2 * 0.45
				var aa := -PI / 2 + j * TAU / 10.0
				star.append(sp2 + Vector2(cos(aa), sin(aa)) * rr)
			draw_colored_polygon(star, Color(1.0, 0.85, 0.3))


func draw_runner_drawn(v: Dictionary) -> void:
	## D64: the hole-thrower. Drawn in metres with y up, origin at the feet (facing right).
	var ppm: float = v["ppm"]
	var dead := state == "dead"
	var sx := ppm * (1.0 + squash)
	var sy := ppm * (1.0 - squash)
	if dead:
		sx *= 1.25
		sy *= 0.5
	wxf(shake_off + w2s(v, px + Tuning.HITBOX_W * 0.5, ry), 0.0, Vector2(sx, -sy))
	var form := gappi_form()
	var now := Time.get_ticks_msec() / 1000.0
	var fur := Color(0.56, 0.86, 0.80)
	if form == 1:
		fur = Color(0.42, 0.80, 0.74)
	elif form == 2:
		fur = Color(0.50, 0.84, 0.80)
	if fever_t > 0.0:
		fur = fur.lerp(Color(1.0, 0.85, 0.4), 0.35)
	if flash_t > 0.0:
		fur = fur.lerp(Color.WHITE, 0.5)
	if dead:
		fur = fur.lerp(Color(1.0, 0.5, 0.5), 0.4)
	var fur_d := fur.darkened(0.22)
	var fur_l := fur.lightened(0.45)
	var pink := Color(0.86, 0.62, 0.86)
	var run := leg_t * 2.2
	var grounded := on_ground or dead
	var bob := absf(sin(run)) * 0.035 if grounded else 0.0
	var air_k := 0.0 if grounded else clampf(vy / Tuning.JUMP_V, -1.0, 1.0)   # +1 rising, -1 falling
	var swing := sin(run) * 0.18 if grounded else sin(now * 9.0) * 0.06
	var head := Vector2(0.07, 0.66 + bob)
	var body := Vector2(0.0, 0.30 + bob)
	var ear_len := 0.5 + 0.06 * form
	var ear_ang := deg_to_rad(232.0) + deg_to_rad(26.0) * air_k     # hanging; lag down rising, fly back falling
	# Gaplord: shards floating behind
	if form == 2:
		for i in 5:
			var a := now * 0.8 + i * TAU / 5.0
			crystal(head + Vector2(-0.12 + cos(a) * 0.38, 0.15 + sin(a) * 0.22), 0.07, 0.15, 0.3 * sin(a),
				Color(0.62, 0.55, 1.0, 0.75))
	# far ear, tail, far foot
	ear(head + Vector2(-0.12, 0.18), ear_ang + 0.12 - swing * 0.6, ear_len, 0.11, fur_d, pink.darkened(0.2))
	ell(Vector2(-0.25, 0.30 + bob), 0.08, 0.08, fur_l)
	var lift := 0.0 if not grounded else maxf(0.0, cos(run)) * 0.07
	var lift2 := 0.0 if not grounded else maxf(0.0, -cos(run)) * 0.07
	var f1 := Vector2(sin(run) * 0.13, 0.05 + lift) if grounded else Vector2(-0.07, 0.1)
	var f2 := Vector2(-sin(run) * 0.13, 0.05 + lift2) if grounded else Vector2(0.09, 0.08)
	ell(f2 + Vector2(0.02, 0.0), 0.1, 0.055, fur_d)
	# body + galaxy belly (it glows brighter with the combo and when a hole is thrown)
	ell(body, 0.25, 0.23, fur)
	var glow := clampf(0.25 + 0.1 * combo + belly_t * 3.0, 0.25, 1.0)
	var bc := body + Vector2(0.07, 0.0)
	ell(bc, 0.15, 0.15, Color(0.6, 0.45, 1.0, 0.35 * glow), 18)
	ell(bc, 0.12, 0.12, Color(0.1, 0.08, 0.32))
	for arm in 2:
		var pts := PackedVector2Array()
		for i in 16:
			var t := float(i) / 15.0
			var a := -now * 3.0 + arm * PI + t * 4.5
			pts.append(bc + Vector2(cos(a), sin(a)) * 0.11 * t)
		draw_polyline(pts, Color(0.55 + 0.4 * glow, 0.6, 1.0, 0.9), 0.018)
	ell(bc, 0.022, 0.022, Color(1, 1, 1, 0.6 + 0.4 * glow), 10)
	# near foot and arm
	ell(f1 + Vector2(0.03, 0.0), 0.1, 0.055, fur.darkened(0.08))
	ell(body + Vector2(0.22 - swing * 0.2, -0.1 + (0.08 if not grounded else 0.0)), 0.05, 0.06, fur.darkened(0.05))
	# head
	ell(head, 0.28, 0.26, fur)
	ell(head + Vector2(0.17, -0.09), 0.1, 0.07, fur_l)          # muzzle
	ell(head + Vector2(0.03, -0.1), 0.06, 0.035, Color(1.0, 0.6, 0.7, 0.45))   # blush
	draw_colored_polygon(PackedVector2Array([head + Vector2(0.24, -0.05), head + Vector2(0.28, -0.05), head + Vector2(0.26, -0.08)]), Color(0.9, 0.5, 0.6))
	if dead:
		for e in [Vector2(0.08, 0.02), Vector2(0.19, 0.02)]:
			draw_line(head + e + Vector2(-0.04, -0.04), head + e + Vector2(0.04, 0.04), Color(0.1, 0.1, 0.2), 0.02)
			draw_line(head + e + Vector2(-0.04, 0.04), head + e + Vector2(0.04, -0.04), Color(0.1, 0.1, 0.2), 0.02)
	else:
		# two-colour eyes: the far one purple, the near one teal
		ell(head + Vector2(0.08, 0.03), 0.055, 0.07, Color(0.08, 0.06, 0.18))
		ell(head + Vector2(0.08, 0.025), 0.04, 0.05, Color(0.55, 0.35, 0.85))
		ell(head + Vector2(0.20, 0.03), 0.065, 0.08, Color(0.08, 0.06, 0.18))
		ell(head + Vector2(0.20, 0.025), 0.048, 0.058, Color(0.2, 0.7, 0.7))
		ell(head + Vector2(0.215, 0.06), 0.018, 0.018, Color.WHITE, 8)
		ell(head + Vector2(0.095, 0.06), 0.015, 0.015, Color.WHITE, 8)
	# crystal(s): one on the forehead -> a crown -> a big crown
	var cc := Color(0.7, 0.6, 1.0)
	if form == 0:
		crystal(head + Vector2(0.04, 0.24), 0.08, 0.15, 0.1, cc)
	else:
		var n := 5 if form == 1 else 7
		var big := 1.0 if form == 1 else 1.45
		for i in n:
			var t := (float(i) / (n - 1)) - 0.5
			var hh := (0.2 - absf(t) * 0.16) * big
			crystal(head + Vector2(0.02 + t * 0.36, 0.2 - absf(t) * 0.06), 0.07 * big, hh, t * 0.9,
				cc.lerp(Color(0.55, 0.85, 1.0), absf(t)))
		if form == 2:
			draw_polyline(PackedVector2Array([head + Vector2(-0.18, 0.19), head + Vector2(0.02, 0.22), head + Vector2(0.22, 0.19)]), Color(1.0, 0.82, 0.4), 0.02)
	# near ear on top
	ear(head + Vector2(-0.04, 0.2), ear_ang - swing * 0.6, ear_len, 0.12, fur, pink)
	wxf(shake_off)


func draw_top_hud(size: Vector2) -> void:
	## owner: BEST and YOU side by side in the top centre (quick to compare, like a high score);
	## once you pass your best, BEST runs along with you (green). A thin line fills toward BEST;
	## "42 m to BEST" when close. The combo is a gold chip after your number. Coins + crystals top left.
	var rm := maxi(int(run_m()), 0)
	var cx := size.x * 0.5
	var beat := passed_best or best_m <= 0.0
	var best_now := maxi(int(best_m), rm) if beat else int(best_m)
	var gold := Color(1.0, 0.84, 0.35)
	var green := Color(0.5, 1.0, 0.6)
	var best_s := "BEST %d" % best_now
	var you_s := "%d m" % rm
	var bw := font.get_string_size(best_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var yw := font.get_string_size(you_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	var x0 := cx - (bw + 30.0 + yw) * 0.5
	var bcol := green if (passed_best and not tutorial) else gold
	text_l(best_s, Vector2(x0 + 2, 41), 26, Color(0.03, 0.02, 0.1, 0.55))
	text_l(best_s, Vector2(x0, 39), 26, bcol)
	var yx := x0 + bw + 30.0
	text_l(you_s, Vector2(yx + 2, 39), 44, Color(0.03, 0.02, 0.1, 0.55))
	text_l(you_s, Vector2(yx, 37), 44, Color.WHITE)
	if combo > 1:
		var since := run_time - combo_t
		var cs := 1.0 + 0.35 * clampf(1.0 - since / 0.15, 0.0, 1.0)
		var cpos := Vector2(yx + yw + 38, 38)
		draw_circle(cpos, 21 * cs, Color(1.0, 0.78, 0.25, 0.95))
		text("x%d" % combo, cpos, int(19 * cs), Color(0.25, 0.12, 0.02))
	if combo_shatter_t >= 0.0 and combo <= 1:
		combo_shatter_t += get_process_delta_time()
		var st := combo_shatter_t
		if st > 0.7:
			combo_shatter_t = -1.0
		else:
			var cpos := Vector2(yx + yw + 38, 38)
			for sh in shards:
				var p: Vector2 = cpos + sh["v"] * st + Vector2(0, 600.0 * st * st)
				var col := Color(1.0, 0.78, 0.25, 1.0 - st / 0.7)
				var sz: float = sh["s"]
				var ang: float = sh["r"] + st * 9.0
				draw_colored_polygon(PackedVector2Array([p + Vector2(cos(ang), sin(ang)) * sz, p + Vector2(cos(ang + 2.2), sin(ang + 2.2)) * sz * 0.7, p + Vector2(cos(ang + 4.0), sin(ang + 4.0)) * sz * 0.8]), col)
			if st < 0.4:
				text("x%d LOST" % combo_shatter_n, cpos + Vector2(0, 34), 18, Color(1.0, 0.55, 0.45, 1.0 - st / 0.4))
	if not tutorial and best_m > 50.0:
		var lw := 300.0
		var lx := cx - lw * 0.5
		var k := clampf(run_m() / best_m, 0.0, 1.0)
		draw_rect(Rect2(lx, 66, lw, 6), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(lx, 66, lw * k, 6), green if passed_best else gold)
		if passed_best:
			text("NEW BEST  +%d m" % int(run_m() - best_m), Vector2(cx, 88), 18, green)
		# (owner: the "x m to BEST" text is gone: the countdown marks on the ground say it)
	if gauntlet_t > 0.0:
		var gk := gauntlet_t / Tuning.GAUNTLET_S
		var red := Color(1.0, 0.45, 0.35)
		text("GAUNTLET  x%d   %d s" % [Tuning.GAUNTLET_MULT, int(ceil(gauntlet_t))], Vector2(cx, 112), 22, red)
		draw_rect(Rect2(cx - 120, 126, 240, 5), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(cx - 120, 126, 240 * gk, 5), red)
	# coins (the coin picture) + crystals, top left
	if wtex.has("coin_0"):
		draw_texture_rect(wtex["coin_0"], Rect2(18, 18, 30, 30), false)
	else:
		draw_circle(Vector2(33, 33), 14, Color(1, 0.82, 0.2))
	text_l("%d" % coins_run, Vector2(56, 30), 26, Color(1, 0.86, 0.3))
	draw_items_bar(Vector2(22, 64))


func draw_items_bar(p: Vector2) -> void:
	## D67: crystal shards and how far to the next form (fills up)
	var f := gappi_form()
	var c := Color(0.75, 0.65, 1.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(8, 0), p + Vector2(16, 10), p + Vector2(8, 22), p + Vector2(0, 10)]), c)
	if f + 1 < Tuning.FORMS.size():
		var lo := int(Tuning.FORMS[f]["items"])
		var hi := int(Tuning.FORMS[f + 1]["items"])
		var k := clampf(float(crystals_ever - lo) / float(hi - lo), 0.0, 1.0)
		text_l("%d / %d  -> %s" % [crystals_ever, hi, Tuning.FORMS[f + 1]["name"]], p + Vector2(24, 4), 16, c)
		draw_rect(Rect2(p + Vector2(24, 16), Vector2(160, 6)), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(p + Vector2(24, 16), Vector2(160 * k, 6)), c)
	else:
		text_l("%d  %s" % [crystals_ever, Tuning.FORMS[f]["name"]], p + Vector2(24, 4), 16, c)
	if item_streak > 0 and state == "play":
		# step 4b: Perfects toward the next crystal as small dots (was the text "perfect 2/5")
		for i in Tuning.ITEM_STREAK:
			draw_circle(p + Vector2(200 + i * 13, 18), 4.0, Color(1, 0.85, 0.4, 0.95) if i < item_streak else Color(1, 1, 1, 0.18))


func draw_hud(v: Dictionary) -> void:
	var size: Vector2 = v["size"]
	var white := Color.WHITE
	# D127 owner: metres everywhere (home, game over and here showed different numbers before)
	draw_top_hud(size)
	if show_debug:
		if fever_t > 0.0:
			text("STREAK BONUS x2  %.1f" % fever_t, Vector2(size.x * 0.5, 160), 22, Color(1.0, 0.8, 0.25))
		elif perfect_streak > 0:
			text("perfect streak %d/%d" % [perfect_streak, Tuning.FEVER_STREAK], Vector2(size.x * 0.5, 160), 16, Color(1, 0.85, 0.4, 0.8))
	# active power-ups (owner: never over the game): small chips with the power-up's own picture and a
	# draining ring, in a row at the top left under the crystals; the last 25% blinks
	var ix := 36.0
	var iy := 112.0
	var icons: Array = power_t.keys()
	if invuln_t <= 0.0:
		revive_shield = false
	if shield_on or (revive_shield and invuln_t > 0.0):
		icons.append("shield")
	if orb_fx != "" and not (orb_fx == "auto" and orb_on("auto")):
		draw_orb_chip(Vector2(ix, iy))       # D149: the orb effect first, with its own picture
		ix += 46.0
	for k in icons:
		var col: Color = Tuning.POWERS[k]["color"]
		var c2 := Vector2(ix, iy)
		var frac := 1.0
		if power_t.has(k):
			frac = clampf(power_t[k] / power_time(k), 0.0, 1.0)
		elif k == "shield" and revive_shield and not shield_on:
			frac = clampf(invuln_t / Tuning.REVIVE_SHIELD_S, 0.0, 1.0)   # D148: the extra life's shield drains
		var warn := frac < 0.25 and power_t.has(k) and fmod(Time.get_ticks_msec() / 150.0, 2.0) < 1.0
		draw_circle(c2, 19, Color(0.04, 0.03, 0.12, 0.55))
		draw_arc(c2, 19, 0, TAU, 32, Color(1, 1, 1, 0.12), 3, true)
		draw_arc(c2, 19, -PI / 2, -PI / 2 + TAU * frac, 32, Color.WHITE if warn else col, 3, true)
		if power_t.has(k) and k in ["magnet", "double", "auto"] and bonus_cells() > 0 and not warn:
			# D136: the evolution bonus time is the gold end of the ring (it runs out last)
			var bf := clampf(float(bonus_cells()) / power_time(k), 0.0, 1.0)
			draw_arc(c2, 19, -PI / 2, -PI / 2 + TAU * minf(frac, bf), 16, Color(1.0, 0.84, 0.42), 3, true)
		if wtex.has("power_" + str(k)):
			draw_texture_rect(wtex["power_" + str(k)], Rect2(c2 - Vector2(15, 15), Vector2(30, 30)), false)
		else:
			text(Tuning.POWER_LABELS[k], c2, 16, Color.WHITE)
		ix += 46.0
	draw_run_tip(size)
	if bot_on:
		text_l("AUTOPILOT: %s%s" % [Tuning.SKILLS[bot_skill]["name"], "  (batch)" if batch_on else ""], Vector2(20, size.y - 44), 18, Color(0.6, 1.0, 0.8))

	# controls: step 4: horizontal glass ovals under the land (Mode B = the buttons; Mode A = a guide)
	# D153 owner: with screen control (the default) no buttons show in play; buttons only in Mode B
	if (state == "play" and control_mode == "buttons") or state == "edit":
		for which in ["jump", "throw"]:
			draw_oval_button(which)
		if state == "edit":
			for which in ["jump", "throw"]:
				var er := frac_rect(btn_jump if which == "jump" else btn_throw)
				draw_rect(er, Color(1, 1, 1, 0.35), false, 2.0)      # the area, only while moving them
				draw_circle(er.position + er.size, 16, Color(1, 0.8, 0.2))

	# tutorial hints
	if tutorial and state == "play" and rewind_t < 0.0:
		tutorial_hint(v)
	elif state == "play":
		coach_hint(v)

	draw_orb_reveal(size)
	if msg_t > 0.0 and not orb_revealing():
		var c := msg_col
		c.a = clampf(msg_t * 2.0, 0.0, 1.0)
		text(msg, Vector2(size.x * 0.5, size.y * 0.3), 34, c)
	if banner_t > 0.0 and msg_t <= 0.0 and not orb_revealing():
		text(banner, Vector2(size.x * 0.5, size.y * 0.22), 30, Color(1, 1, 1, clampf(banner_t, 0.0, 1.0)))   # below the top numbers and timers
	if rewind_t >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.4, 0.6, 1.0, 0.15))
		text("<< REWIND", Vector2(size.x * 0.5, size.y * 0.35), 36, Color(0.7, 0.85, 1.0))

	if show_debug:
		var st: Dictionary = Tuning.stage_at(run_m())
		var open_s: float = st["brick_open_m"] / maxf(speed, 0.1)
		var dbg := "%d fps  " % int(Engine.get_frames_per_second()) + "%.1f m/s  %dm  land: %s  stage: %s  hole open %.2fs  air room +-%.2fm  perfect<=%dms good<=%dms  pattern: %s  section: %s" % [speed, int(run_m()), Tuning.land_at(run_m()), st["name"], open_s, st["air_margin"], int(st["perfect"] * 1000), int(st["good"] * 1000), last_pattern, section_here()]
		if last_grade != "":
			dbg += "  last: %s %dms" % [last_grade.to_upper(), int(round(last_ttc * 1000))]
		if dip_mul < 0.999:
			dbg += "  BREATHER"
		text_l(dbg, Vector2(20, size.y - 18), 15, Color(1, 1, 1, 0.55))
		draw_frame_graph(size)

	# D94: the menus (home, pause, game over, settings, skins) are drawn by scripts/menu.gd
	if state == "edit":
		text("Drag an oval to move it. Drag the yellow corner to resize it.", Vector2(size.x * 0.5, 160), 20, white)
		# step 4: sliders: see-through, width, height (both ovals)
		draw_rect(Rect2(size.x * 0.5 - 260, 186, 520, 228), Color(0.05, 0.05, 0.16, 0.75))
		for sl in edit_sliders():
			var sr: Rect2 = sl["rect"]
			var cy := sr.get_center().y + 8.0
			text_l(sl["label"], Vector2(sr.position.x, sr.position.y), 18, Color(1, 1, 1, 0.85))
			draw_rect(Rect2(sr.position.x, cy - 3, sr.size.x, 6), Color(1, 1, 1, 0.18))
			draw_rect(Rect2(sr.position.x, cy - 3, sr.size.x * sl["v"], 6), Color(0.7, 0.5, 1.0))
			draw_circle(Vector2(sr.position.x + sr.size.x * sl["v"], cy), 13, Color.WHITE)
			if sl["id"] == "alpha":
				text_l("%d%%" % int(round(sl["v"] * 100)), Vector2(sr.end.x - 46, sr.position.y), 18, Color(1, 1, 1, 0.7))
		for b in ui_buttons():
			draw_rect(b["rect"], Color(0.25, 0.3, 0.5, 0.95))
			draw_rect(b["rect"], Color(1, 1, 1, 0.4), false, 2.0)
			text(b["label"], b["rect"].get_center(), 22, white)
	if state == "dead" and show_debug:
		text(death_cause, Vector2(size.x * 0.5, 150), 28, Color(1, 0.45, 0.45))     # dev mode only


func draw_oval_button(which: String) -> void:
	## step 4 (owner): only the owner's own button picture, stretched to the oval size set in Settings >
	## Buttons. Pressed: the picture squashes a little. Hole button: dimmer while it recharges.
	var r := frac_rect(btn_jump if which == "jump" else btn_throw)
	var al := btn_alpha if state != "edit" else maxf(btn_alpha, 0.35)
	if al <= 0.01:
		return
	if state == "play" and ry < -0.3:
		al *= 0.3          # Gappi is down on the under-ground bricks: the buttons step out of the way
	var pic := which
	if state == "play" and orb_on("swapped"):
		pic = "throw" if which == "jump" else "jump"    # D149: SWAPPED: the pictures trade places too
	var bt = btn_tex.get(pic)
	if bt == null:
		bt = load("res://art/ui/%s.png" % ("btn_jump" if pic == "jump" else "btn_hole"))
		btn_tex[pic] = bt
	if not (bt is Texture2D):
		return
	var since := float(Time.get_ticks_msec() - int(btn_press.get(swap_act(which), -100000))) / 1000.0
	var held := swap_act(which) == "jump" and jump_held() and state == "play"
	var pk := clampf(1.0 - since / 0.16, 0.0, 1.0)
	var sq := pk if not held else maxf(pk, 0.5)
	var sz := r.size * Vector2(1.0 + 0.03 * sq, 1.0 - 0.07 * sq)
	var c := r.get_center()
	var col := Color(1, 1, 1, al)
	if swap_act(which) == "throw" and state == "play" and recharge > 0.0:
		col = Color(0.55, 0.55, 0.68, al * 0.85)
	elif pk > 0.0 or held:
		col = Color(1.15, 1.15, 1.2, minf(al * 1.25, 1.0))
	if state == "play" and orb_fx == "swapped":
		# D149: a purple glow on both buttons while SWAPPED (blinks in the warning seconds)
		var wa := 1.0 if orb_on("swapped") else (0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 90.0))
		var gsb := StyleBoxFlat.new()
		gsb.bg_color = Color(0.78, 0.45, 1.0, 0.16 * wa)
		gsb.border_color = Color(0.85, 0.6, 1.0, 0.85 * wa)
		gsb.set_border_width_all(3)
		gsb.set_corner_radius_all(int(r.size.y * 0.5))
		draw_style_box(gsb, Rect2(c - r.size * 0.52, r.size * 1.04))
	draw_texture_rect(bt, Rect2(c - sz * 0.5 + Vector2(0, 4.0 * sq), sz), false, col)
	if not DisplayServer.is_touchscreen_available() and state == "play" and runs_done < FIRST_RUNS_HINTS + 2:
		# PC, first runs: the key, small, above the button
		text("SPACE" if which == "jump" else "D", c + Vector2(0, -r.size.y * 0.5 - 12), 16, Color(1, 1, 1, 0.7))


func button_center(which: String) -> Vector2:
	return frac_rect(btn_jump if which == "jump" else btn_throw).get_center()


func draw_arrow_hint(which: String, label: String, now: bool) -> void:
	## step 4: a bouncing arrow over the oval to press (tutorial, first runs, air-hole coach)
	var r := frac_rect(btn_jump if which == "jump" else btn_throw)
	var c := r.get_center()
	var bob := sin(float(Time.get_ticks_msec()) / 110.0) * 8.0
	var tip := Vector2(c.x, r.position.y - 8.0 + bob)
	var col := Color(1.0, 0.82, 0.3) if which == "jump" else Color(0.82, 0.55, 1.0)
	var w := 22.0 if now else 16.0
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-w, -w * 1.1), tip + Vector2(-w * 0.4, -w * 1.1),
		tip + Vector2(-w * 0.4, -w * 2.4), tip + Vector2(w * 0.4, -w * 2.4), tip + Vector2(w * 0.4, -w * 1.1), tip + Vector2(w, -w * 1.1)]), col)
	# owner: readable on any land: big, the button's colour, a dark outline
	var lp := tip + Vector2(0, -w * 2.4 - 22)
	var fsz := 34 if now else 26
	for o2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(-2, -2), Vector2(2, 2), Vector2(-2, 2), Vector2(2, -2)]:
		text(label, lp + o2, fsz, Color(0.04, 0.02, 0.12, 0.9))
	text(label, lp, fsz, col.lightened(0.25))


func coach_hint(v: Dictionary) -> void:
	## Air-hole coach (until 3 air holes are passed, saved): "JUMP + HOLD" at the take-off spot, then "THROW!".
	## Step 4: for the first FIRST_RUNS_HINTS runs it also points at the right oval for every wall and jump.
	var front := px + Tuning.HITBOX_W
	var sp := maxf(speed, 1.0)
	var st: Dictionary = Tuning.stage_at(run_m())
	if air_learned < 3:
		for o in objs:
			if o["t"] != "wall" or not o.get("air", false) or o["passed"] or not o.has("take"):
				continue
			var to_take: float = (o["take"] - px) / sp
			var ttc: float = (o["x"] - front) / sp
			if on_ground and to_take > -0.1 and to_take < 0.6:
				draw_arrow_hint("jump", "JUMP + HOLD!" if to_take < 0.2 else "JUMP + HOLD", to_take < 0.2)
				return
			elif not on_ground and o["hole"] == null and ttc > 0.0 and ttc < 0.8:
				var now2: bool = ttc <= st["perfect"] and ttc >= Tuning.HOLE_OPEN_S
				draw_arrow_hint("throw", "SNAP!" if now2 else "SNAP", now2)
				return
			break
	if runs_done >= FIRST_RUNS_HINTS:
		return
	for o in objs:
		if o.get("passed", false) or o["x"] + o.get("w", 0.0) < px:
			continue
		var ttc2: float = (o["x"] - front) / sp
		if ttc2 < 0.0:
			continue
		if o["t"] == "wall" and o["hole"] == null and ttc2 < 0.7 and is_same(find_target(), o):
			var now3: bool = ttc2 <= st["perfect"] and ttc2 >= Tuning.HOLE_OPEN_S
			draw_arrow_hint("throw", "SNAP!" if now3 else "SNAP", now3)
			return
		if (o["t"] == "hurdle" or o["t"] == "pit") and on_ground and ttc2 < 0.45:
			draw_arrow_hint("jump", "JUMP!", ttc2 < 0.25)
			return
		if o["t"] in ["wall", "hurdle", "pit"]:
			return


func tutorial_hint(v: Dictionary) -> void:
	var front := px + Tuning.HITBOX_W
	for o in objs:
		if o["passed"]:
			continue
		var ttc: float = (o["x"] - front) / maxf(speed, 1.0)
		if ttc < 0.0:
			continue
		if o["t"] == "wall" and o["hole"] == null and ttc < 1.4:
			var st: Dictionary = Tuning.stage_at(0.0)
			var now: bool = ttc <= st["perfect"] and ttc >= Tuning.HOLE_OPEN_S
			draw_arrow_hint("throw", "SNAP NOW!" if now else "SNAP", now)
		elif o["t"] == "hurdle" and ttc < 1.6:
			# step 4 (owner): a jump prompt before the first hurdle, like the one before the first wall
			if not tut_jump_told:
				tut_jump_told = true
				show_banner("TAP LEFT SIDE TO JUMP  -  HOLD = HIGHER" if control_mode == "split" else "TAP THE JUMP BUTTON  -  HOLD = HIGHER")
			if ttc < 1.0:
				draw_arrow_hint("jump", "JUMP!" if ttc < 0.35 else "JUMP", ttc < 0.35)
		return
