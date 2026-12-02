extends RefCounted
## D99: the player's long-term progress: stats, badges (levels), daily challenges, rewards.
## main.gd calls add() / best() during a run and end_run() after a crash; the rewards waiting to be
## shown (badge levels, finished challenges, new badges to discover) are in `queue`.
## Saved as one dictionary (to_dict / from_dict) in the save file.

# ---------------- badges ----------------
# tab: journey / skill / collector / secret. stat: what it counts. levels: the numbers to reach.
# names: one name per level. art: picture prefix (art/badges/<art><i>.png) or a list of pictures.
# reveal: games played before the badge is shown (0 = from the start). Secret badges show "?" until earned.
const BADGES = [
	{"id": "starpath", "name": "Starpath", "tab": "journey", "stat": "best_run_m", "reveal": 0,
		"levels": [500, 1000, 2000, 3000, 4000, 5000, 6000, 7000, 8000],
		"names": ["First Light", "Frostborn", "Into the Violet", "Crystal Heart", "Stoneglow", "Moonshore", "Tidewalker", "Starseeker", "Skyborne"],
		"art": "starpath_", "what": "metres in one run"},
	{"id": "regular", "name": "Galaxy Regular", "tab": "journey", "stat": "games", "reveal": 0,
		"levels": [5, 25, 50, 100, 250, 500, 1000],
		"names": ["Welcome, Runner", "Getting Hooked", "Part of the Galaxy", "Star Regular", "Moon Resident", "Galaxy Hero", "Living Legend"],
		"art": "regular_", "what": "games played"},
	{"id": "moon", "name": "Moon Calendar", "tab": "journey", "stat": "days", "reveal": 5,
		"levels": [10, 30, 60, 100],
		"names": ["Ten Bright Nights", "Moon Friend", "Moon Companion", "Hundred Moons"],
		"art": "moon_", "what": "days played"},
	{"id": "streak", "name": "Day Streak", "tab": "journey", "stat": "best_streak", "reveal": 5,
		"levels": [3, 7, 15, 21, 30],
		"names": ["Spark Streak", "Shining Week", "Loyal Star", "Moon Bond", "Eternal Orbit"],
		"art": "streak_", "what": "days in a row"},
	{"id": "crown", "name": "Crystal Crown", "tab": "journey", "stat": "crystals", "reveal": 10,
		"levels": [30, 50, 70],
		"names": ["Gapster: Awakened", "Rising Crystal", "Gaplord: Crowned in Light"],
		"art": "crown_", "what": "crystals"},
	{"id": "snapchain", "name": "Snap Chain", "tab": "skill", "stat": "best_chain", "reveal": 0,
		"levels": [10, 25, 40, 70],
		"names": ["In the Zone", "Flow State", "Snapstorm", "Pure Rhythm"],
		"art": ["snapchain_1", "snapchain_2", "snapchain_3", "snapchain_4"], "what": "Perfects in a row"},
	{"id": "gapwalker", "name": "Gapwalker", "tab": "skill", "stat": "holes", "reveal": 0,
		"levels": [25, 100, 250, 500, 1000, 2000, 3500, 5000, 7500, 10000],
		"names": ["First Doorway", "Gap Explorer", "Wall Breaker", "Portal Runner", "Thousand Doors", "Rift Rider", "Gapmaster", "Wallsplitter", "Portal Legend", "Keeper of Gaps"],
		"art": "gapwalker_", "what": "holes passed"},
	{"id": "perfect", "name": "Perfect Pulse", "tab": "skill", "stat": "perfects", "reveal": 5,
		"levels": [50, 200, 500, 1000, 2500, 5000],
		"names": ["Sharp Eyes", "Golden Touch", "Born Precise", "Snap Virtuoso", "Timekeeper", "Heart of the Snap"],
		"art": "perfect_", "what": "Perfects"},
	{"id": "whisker", "name": "Whisker Escape", "tab": "skill", "stat": "escapes", "reveal": 5,
		"levels": [1, 10, 50, 150, 300, 500, 1000],
		"names": ["Phew!", "Brave Whiskers", "Daredevil", "Snap Dancer", "Edgewalker", "Fearless Heart", "Master of the Last Second"],
		"art": "whisker_", "what": "escapes just before the snap"},
	{"id": "sky", "name": "Sky Slipper", "tab": "skill", "stat": "air_holes", "reveal": 15,
		"levels": [10, 50, 150, 300, 500],
		"names": ["Lift Off", "Cloud Hopper", "Sky Weaver", "Starflyer", "Lord of the Air"],
		"art": "sky_", "what": "jump holes passed"},
	{"id": "glass", "name": "Glass Whisperer", "tab": "skill", "stat": "glass", "reveal": 15,
		"levels": [50, 200, 500],
		"names": ["Glass Breaker", "Glass Cutter", "Crystal Phantom"],
		"art": "glass_", "what": "glass walls passed"},
	{"id": "mushroom", "name": "Mushroom Bounce", "tab": "skill", "stat": "springs", "reveal": 5,
		"levels": [10, 25, 100, 300],
		"names": ["Tiny Hop", "Boing!", "Spring Hero", "Bounce King"],
		"art": "mushroom_", "what": "springs used"},
	{"id": "crumble", "name": "Crumbling Courage", "tab": "skill", "stat": "crumbles", "reveal": 5,
		"levels": [50, 100, 300],
		"names": ["Light Feet", "Never Look Down", "Fearless Feather"],
		"art": "crumble_", "what": "crumbling bricks crossed"},
	{"id": "bubble", "name": "Bubble Guard", "tab": "skill", "stat": "shield_saves", "reveal": 15,
		"levels": [10, 30, 75, 100],
		"names": ["Safe Bubble", "Bubble Keeper", "Guardian Heart", "Unbreakable"],
		"art": "bubble_", "what": "saved by the shield"},
	{"id": "thuds", "name": "Thuds", "tab": "skill", "stat": "bonks", "reveal": 15,
		"levels": [50, 150, 250, 500],
		"names": ["Thud!", "Hard Knock", "Head-to-Wall", "Wall Breaker"],
		"art": "thuds_", "what": "bonks"},
	{"id": "treasury", "name": "Orbit Treasury", "tab": "collector", "stat": "coins_earned", "reveal": 0,
		"levels": [500, 1500, 5000, 10000, 25000, 50000],
		"names": ["Lucky Paws", "Shimmer Saver", "Star Hoarder", "Comet Banker", "Galaxy Tycoon", "Golden Orbit"],
		"art": "treasury_", "what": "coins in total"},
	{"id": "pocket", "name": "Pocketful of Comets", "tab": "collector", "stat": "best_run_coins", "reveal": 15,
		"levels": [100, 200, 350, 500],
		"names": ["Jingle Dash", "Gold Rush", "Treasure Storm", "Coin Comet"],
		"art": "pocket_", "what": "coins in one run"},
	# secret, one time
	{"id": "welcome", "name": "Welcome to the Snap", "tab": "secret", "stat": "games", "levels": [1], "names": ["Welcome to the Snap"],
		"art": ["welcome"], "hint": "Just start.", "what": "your first game"},
	{"id": "pancake", "name": "Pancake Club", "tab": "secret", "stat": "crushes", "levels": [1], "names": ["Pancake Club"],
		"art": ["pancake"], "hint": "Something about a closing hole...", "what": "crushed by a hole"},
	{"id": "headhurter", "name": "Head Hurter", "tab": "secret", "stat": "bonks", "levels": [1], "names": ["Head Hurter"],
		"art": ["headhurter"], "hint": "Ouch.", "what": "bonked into a wall"},
	{"id": "freepaws", "name": "Free Paws", "tab": "secret", "stat": "free_paws", "levels": [1], "names": ["Free Paws"],
		"art": ["freepaws"], "hint": "Far, with nothing to help you.", "what": "1,000 m with no power-up"},
	{"id": "oceanheart", "name": "Ocean Heart", "tab": "secret", "stat": "sea_crossed", "levels": [1], "names": ["Ocean Heart"],
		"art": ["oceanheart"], "hint": "Something about the sea...", "what": "crossed the whole sea"},
	{"id": "lightspeed", "name": "Lightspeed", "tab": "secret", "stat": "top_speed", "levels": [1], "names": ["Lightspeed"],
		"art": ["lightspeed"], "hint": "Faster. Even faster.", "what": "reached top speed"},
	{"id": "threeworlds", "name": "Three Worlds", "tab": "secret", "stat": "three_lands", "levels": [1], "names": ["Three Worlds"],
		"art": ["threeworlds"], "hint": "Visit every land.", "what": "all three lands in one run"},
	{"id": "nevergiveup", "name": "Never Give Up", "tab": "secret", "stat": "comeback", "levels": [1], "names": ["Never Give Up"],
		"art": ["nevergiveup"], "hint": "Keep trying.", "what": "beat your best right after 5 crashes"},
]
const TABS = [["journey", "Journey"], ["skill", "Skill"], ["collector", "Collector"], ["secret", "Secret"]]


static func reward_for(level_index: int, secret: bool) -> int:
	## coins for reaching a badge level: grows with the level, never huge
	if secret:
		return 300
	return mini(100 + level_index * 75, 600)


# ---------------- daily challenges ----------------
# stat: a day counter (or "run_*" = best in one run today). per_game: about how much a normal game
# gives at level 1 (the target is ~5 games' worth, growing with the player's level).
# need: the player's best distance before it can appear (content they have seen).
const CHALLENGES = [
	{"id": "coins", "text": "Collect %d coins", "stat": "coins", "per_game": 30.0, "need": 0, "badge": "treasury"},
	{"id": "perfects", "text": "Get %d Perfects", "stat": "perfects", "per_game": 4.0, "need": 0, "badge": "perfect"},
	{"id": "holes", "text": "Pass %d holes", "stat": "holes", "per_game": 10.0, "need": 0, "badge": "gapwalker"},
	{"id": "distance", "text": "Run %s m in total", "stat": "metres", "per_game": 400.0, "need": 0, "badge": "starpath"},
	{"id": "games", "text": "Play %d games", "stat": "games", "per_game": 1.0, "need": 0, "badge": "regular"},
	{"id": "escapes", "text": "Escape %d snaps just in time", "stat": "escapes", "per_game": 0.5, "need": 150, "badge": "whisker"},
	{"id": "glass", "text": "Pass %d glass walls", "stat": "glass", "per_game": 1.5, "need": 150, "badge": "glass"},
	{"id": "air", "text": "Pass %d jump holes", "stat": "air_holes", "per_game": 1.0, "need": 600, "badge": "sky"},
	{"id": "springs", "text": "Use %d springs", "stat": "springs", "per_game": 1.0, "need": 600, "badge": "mushroom"},
	{"id": "crumbles", "text": "Cross %d crumbling bricks", "stat": "crumbles", "per_game": 1.0, "need": 900, "badge": "crumble"},
	{"id": "chain", "text": "Get %d Perfects in a row", "stat": "run_best_chain", "one_run": true, "need": 0, "badge": "snapchain"},
	{"id": "far", "text": "Run %s m in one run", "stat": "run_best_run_m", "one_run": true, "need": 300, "badge": "starpath"},
]
const DAY_REWARDS = [100, 100, 150, 150, 250]   # the 5 challenges of a day: 2 easy, 2 medium, 1 hard
const ALL_DONE_BONUS = 200

var stats := {}                  # lifetime: name -> number
var levels := {}                 # badge id -> levels reached
var seen := {}                   # badge id -> true once it has been shown on the Trophies screen
var day_key := ""                # today's date (challenges, days played)
var last_day := ""               # the last day you played (streak)
var day := {}                    # today's counters (challenges)
var challenges: Array = []       # today's 5: {id, text, stat, target, reward, done, claimed}
var yesterday_ids: Array = []
var bonus_claimed := false
var queue: Array = []            # rewards to show: {kind, badge?, level?, title, sub, art, coins}
var crashes_since_best := 0
var revealed_games := 0          # games at the last "new badges" message


func to_dict() -> Dictionary:
	return {"stats": stats, "levels": levels, "seen": seen, "day_key": day_key, "last_day": last_day, "day": day,
		"challenges": challenges, "yesterday_ids": yesterday_ids, "bonus_claimed": bonus_claimed,
		"crashes_since_best": crashes_since_best, "revealed_games": revealed_games}


func from_dict(d) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	stats = d.get("stats", {})
	levels = d.get("levels", {})
	seen = d.get("seen", {})
	day_key = d.get("day_key", "")
	last_day = d.get("last_day", "")
	day = d.get("day", {})
	challenges = d.get("challenges", [])
	yesterday_ids = d.get("yesterday_ids", [])
	bonus_claimed = d.get("bonus_claimed", false)
	crashes_since_best = d.get("crashes_since_best", 0)
	revealed_games = d.get("revealed_games", 0)
	# D100: if a badge's numbers changed, a saved level never stays above what the stats really reach
	for b in BADGES:
		var met := 0
		for v in b["levels"]:
			if stat(b["stat"]) >= float(v):
				met += 1
		if level_of(b["id"]) > met:
			levels[b["id"]] = met


func stat(n: String) -> float:
	return float(stats.get(n, 0))


func add(n: String, v := 1.0) -> void:
	## count something (lifetime and today)
	stats[n] = stat(n) + v
	day[n] = float(day.get(n, 0)) + v


func best(n: String, v: float) -> void:
	## keep the highest value (lifetime) and today's best for the one-run challenges
	if v > stat(n):
		stats[n] = v
	var dn := "run_" + n
	if v > float(day.get(dn, 0)):
		day[dn] = v


func flag(n: String) -> void:
	stats[n] = 1


func badge(id: String) -> Dictionary:
	for b in BADGES:
		if b["id"] == id:
			return b
	return {}


func level_of(id: String) -> int:
	return int(levels.get(id, 0))


func visible(b: Dictionary) -> bool:
	return b["tab"] == "secret" or level_of(b["id"]) > 0 or stat("games") >= int(b.get("reveal", 0))


func art(b: Dictionary, i: int) -> String:
	var a = b["art"]
	if typeof(a) == TYPE_ARRAY:
		return a[mini(i, a.size() - 1)]
	return "%s%d" % [a, i]


func total_levels() -> Vector2i:
	var got := 0
	var all := 0
	for b in BADGES:
		got += level_of(b["id"])
		all += b["levels"].size()
	return Vector2i(got, all)


# ---------------- days ----------------
static func today() -> String:
	return Time.get_date_string_from_system()


static func days_between(a: String, b: String) -> int:
	if a == "" or b == "":
		return 9999
	var ta := Time.get_unix_time_from_datetime_string(a + "T00:00:00")
	var tb := Time.get_unix_time_from_datetime_string(b + "T00:00:00")
	return int(round(float(tb - ta) / 86400.0))


func new_day_check(best_m: float) -> int:
	## call when a run starts. A new day: days played +1, streak, new challenges. Returns the streak
	## bonus coins for the first game of the day (0 if not a new day).
	var t := today()
	if t == day_key:
		return 0
	var gap := days_between(last_day, t)
	if gap == 1:
		stats["streak"] = stat("streak") + 1
	else:
		stats["streak"] = 1
	if stat("streak") > stat("best_streak"):
		stats["best_streak"] = stat("streak")
	stats["days"] = stat("days") + 1
	last_day = t
	yesterday_ids = []
	for c in challenges:
		yesterday_ids.append(c["id"])
	day_key = t
	day = {}
	bonus_claimed = false
	make_challenges(best_m)
	return mini(int(stat("streak")), 6) * 50


func player_level(best_m: float) -> float:
	## how strong the player is: grows with the best distance and with days played (1 .. 12)
	return clampf(1.0 + best_m / 800.0 + stat("days") / 10.0, 1.0, 12.0)


static func nice(v: float) -> int:
	## round a target to a friendly number
	if v < 10:
		return maxi(1, int(round(v)))
	if v < 100:
		return int(round(v / 5.0)) * 5
	if v < 1000:
		return int(round(v / 10.0)) * 10
	return int(round(v / 100.0)) * 100


func make_challenges(best_m: float) -> void:
	## 5 for today: never yesterday's ones; the numbers grow with the player (about 4-8 games each)
	var lv := player_level(best_m)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(day_key)
	var pool: Array = []
	for c in CHALLENGES:
		if best_m >= float(c["need"]) and not yesterday_ids.has(c["id"]):
			if c["id"] == "games" and lv > 4.0:
				continue
			pool.append(c)
	# badges you are close to come first (the challenge pushes them)
	pool.sort_custom(func(a, b): return _closeness(a) > _closeness(b))
	var pick: Array = pool.slice(0, 3)
	var rest: Array = pool.slice(3)
	while pick.size() < 5 and not rest.is_empty():
		pick.append(rest.pop_at(rng.randi() % rest.size()))
	challenges = []
	for i in pick.size():
		var c: Dictionary = pick[i]
		var hard := 0.8 + 0.2 * i                      # later ones a little harder
		var target := 0
		if c.get("one_run", false):
			if c["id"] == "chain":
				target = mini(5 + 2 * int(lv), 40)
			else:
				target = nice(maxf(300.0, best_m * (0.55 + 0.05 * i)))
		else:
			var games := 4.0 + 1.0 * i                 # 4 .. 8 games
			target = nice(float(c["per_game"]) * games * (1.0 + 0.25 * (lv - 1.0)) * hard)
		var txt: String = c["text"] % (_num(target) if "%s" in c["text"] else target)
		challenges.append({"id": c["id"], "text": txt, "stat": c["stat"], "target": target,
			"reward": DAY_REWARDS[mini(i, DAY_REWARDS.size() - 1)], "done": false, "badge": c["badge"]})


func _closeness(c: Dictionary) -> float:
	var b := badge(c["badge"])
	if b.is_empty():
		return 0.0
	var lv := level_of(b["id"])
	if lv >= b["levels"].size():
		return 0.0
	var need: float = float(b["levels"][lv])
	var have := stat(b["stat"])
	return clampf(have / maxf(need, 1.0), 0.0, 1.0)


func challenge_value(c: Dictionary) -> float:
	return float(day.get(c["stat"], 0))


static func _num(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func undo_run(run_m: float, run_coins: int) -> void:
	## D108 extra life: the run goes on, so its end is counted again at the next crash
	stats["games"] = maxf(stat("games") - 1, 0)
	stats["metres"] = maxf(stat("metres") - run_m, 0)
	stats["coins_earned"] = maxf(stat("coins_earned") - run_coins, 0)
	stats["coins"] = maxf(stat("coins") - run_coins, 0)
	day["games"] = maxf(float(day.get("games", 0)) - 1, 0)
	day["metres"] = maxf(float(day.get("metres", 0)) - run_m, 0)
	day["coins"] = maxf(float(day.get("coins", 0)) - run_coins, 0)


# ---------------- after a run ----------------
func end_run(run_m: float, run_coins: int, was_best: bool, crystals: int) -> int:
	## check badges and challenges; put what was reached in `queue`. Returns the coins won.
	stats["crystals"] = crystals
	add("games")
	add("metres", run_m)
	add("coins_earned", run_coins)
	add("coins", run_coins)
	best("best_run_m", run_m)
	best("best_run_coins", run_coins)
	if run_m >= 4000.0:
		flag("three_lands")
	if run_m >= 7000.0:
		flag("sea_crossed")
	if was_best:
		if crashes_since_best >= 5 and stat("games") > 6:
			flag("comeback")
		crashes_since_best = 0
	else:
		crashes_since_best += 1
	var won := 0
	for b in BADGES:
		var id: String = b["id"]
		var lv := level_of(id)
		var have := stat(b["stat"])
		while lv < b["levels"].size() and have >= float(b["levels"][lv]):
			var secret: bool = b["tab"] == "secret"
			var coins := reward_for(lv, secret)
			won += coins
			queue.append({"kind": "badge", "badge": id, "level": lv, "art": art(b, lv),
				"title": b["names"][lv], "sub": b["name"] if b["levels"].size() > 1 else "Secret badge",
				"coins": coins, "count": lv + 1, "total": b["levels"].size()})
			lv += 1
		levels[id] = lv
	for c in challenges:
		if not c["done"] and challenge_value(c) >= float(c["target"]):
			c["done"] = true
			won += int(c["reward"])
			queue.append({"kind": "challenge", "art": "challenges", "title": "Challenge complete", "sub": c["text"],
				"coins": int(c["reward"])})
	if not bonus_claimed and challenges.size() > 0 and challenges.all(func(c): return c["done"]):
		bonus_claimed = true
		won += ALL_DONE_BONUS
		queue.append({"kind": "challenge", "art": "challenges", "title": "All challenges done!", "sub": "Come back tomorrow for new ones",
			"coins": ALL_DONE_BONUS})
	# new badges appear on the Trophies screen
	var newly := 0
	for b in BADGES:
		if b["tab"] != "secret" and int(b.get("reveal", 0)) > revealed_games and int(b.get("reveal", 0)) <= int(stat("games")):
			newly += 1
	if newly > 0:
		revealed_games = int(stat("games"))
		queue.append({"kind": "info", "art": "frame_soon", "title": "New badges to discover!", "sub": "%d new in Trophies" % newly, "coins": 0})
	return won
