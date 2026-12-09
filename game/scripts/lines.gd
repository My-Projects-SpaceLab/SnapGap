extends RefCounted
## Step 5 (2026-12-09): the game-over line. One short line that matches what REALLY happened in the run
## (docs/design/GAME_OVER_LINES.md). Situations are checked from the top; the first true one picks the
## group. Inside a group: a line not shown in the last 10 games. Mocking / funny lines at most once every
## 3 games. Numbers are always the real numbers. {gain} {gap} {n} {t} {land} {m} are filled in by main.gd.
## box: ribbon (gold: respect, shock), plate (anger, revenge, pressure), bubble (funny, mocking, rush).
## mood colour: red = anger / revenge, gold = respect, white = rush / pressure.

const GROUPS := [
	{"id": "shock", "box": "ribbon", "col": "gold", "lines": [
		"YOU'RE NOT NORMAL.", "Who are you?! +{gain} m.", "That was a different person.", "+{gain} m. Unreal.",
		"Your old record never saw it coming."]},
	{"id": "best", "box": "ribbon", "col": "gold", "lines": [
		"YOUR OLD RECORD WAS WEAK.", "New best: {m} m. Again?", "Your old self just got destroyed.",
		"{m} m. Now defend it.", "New record. The galaxy noticed."]},
	{"id": "near_best", "box": "bubble", "col": "white", "lines": [
		"{gap} m. That's all you needed.", "You let your record escape.", "ONE move away.",
		"{gap} m short. Feel that?", "So close it hurts."]},
	{"id": "revenge", "box": "plate", "col": "red", "lines": [
		"Not this one again.", "It got you {n} times. Make it pay.", "That wall is starting to own you.",
		"{n} times. Same place. Again?", "It knows your name now."]},
	{"id": "land", "box": "plate", "col": "white", "lines": [
		"{gap} m from {land}. So close.", "{land} was RIGHT there.", "{gap} m. {land} was waiting."]},
	{"id": "long_lost", "box": "plate", "col": "white", "lines": [
		"All that distance. Gone.", "You will think about this run.", "{m} m of work. One mistake."]},
	{"id": "late", "box": "plate", "col": "red", "lines": [
		"{t} s late. The wall was faster.", "You blinked. It didn't.", "{t} s. That's all it took.",
		"Late by {t} s. Again."]},
	{"id": "tripped", "box": "bubble", "col": "white", "mock": true, "lines": [
		"The hurdle wasn't even trying.", "Gravity sends its regards.", "Tripped. On THAT.", "Watch your feet, star."]},
	{"id": "early", "box": "bubble", "col": "white", "mock": true, "lines": [
		"That was your warm-up, right?", "We don't talk about this run.", "{m} m. Gappi is embarrassed.",
		"Did you even start?"]},
	{"id": "short_streak", "box": "plate", "col": "red", "lines": [
		"Prove the last three were a fluke.", "One clean run. I dare you.", "Shake it off. Run."]},
	{"id": "chain", "box": "ribbon", "col": "gold", "lines": [
		"{n} Perfects in a row. That's rare.", "Frame-perfect. Inhuman.", "{n} in a row. Respect."]},
	{"id": "general", "box": "bubble", "col": "white", "lines": [
		"Is this really where you stop?", "Your next run could be the one.", "Come back with a better number.",
		"The wall wins this time.", "Again. Faster.", "You're better than {m} m."]},
]

const LAND_NAMES := [[2000.0, "the purple world"], [4000.0, "the tile land"], [5000.0, "the sea"], [7000.0, "the master zone"]]


static func group(id: String) -> Dictionary:
	for g in GROUPS:
		if g["id"] == id:
			return g
	return GROUPS[-1]
