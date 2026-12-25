extends RefCounted
## The game-over line (owner-approved list, 2026-12-09; D146 adds safe picks from Gemini's list): 12 per situation, matched to what really happened.
## Situations are checked from the top in main.gd pick_line(); inside a group: a line not shown in the last
## 10 games; mocking / funny lines at most once every 3 games. Numbers are always the real numbers:
## {gap} {n} {m} {best} {gain} {goal}.
## Safety rules (UK / USA / Australia, app stores, portals): no remarks about who someone is (body, looks,
## intelligence, age, gender, background); no false claims; no guilt about quitting; never linked to ads or
## buying; no swearing; cartoon game words only.
## Friend / leaderboard lines ("Your friend would have survived that", "Somebody just beat your score", ...)
## come back ONLY when the game has real friend / leaderboard data (docs/TODO.md).
## box: ribbon (gold: respect, shock, motivation), plate (anger, revenge, ego, challenge, long run lost),
## bubble (rush, funny, mocking, normal). col: red = anger / revenge / ego, gold = respect, white = the rest.
## Owner: no line names a specific obstacle (wall, hurdle, jump, ground, hole): what stops you changes every run.
## Settings > Tough talk (On by default): Off = the gentle groups below for everything that is not respect /
## motivation; they still push you to run again.

const GROUPS := [
	{"id": "shock", "box": "ribbon", "col": "gold", "lines": [
		"YOU'RE NOT NORMAL.", "YOU'RE GETTING DANGEROUS.", "+{gain} m?! Who ARE you?",
		"That wasn't a run. That was a statement.", "Okay. Now I'm scared of you.", "Did that really just happen?",
		"+{gain} m. Unreal.", "Your old record never saw it coming.", "Somebody stop this runner.",
		"That's a different level.", "Where was THAT hiding?", "Even the stars stopped to watch.",
		# D159 owner picks
		"Where did THAT come from?", "+{gain} m. That's not luck."]},
	{"id": "best", "box": "ribbon", "col": "gold", "lines": [
		"YOUR OLD SELF JUST GOT DESTROYED.", "YOUR OLD RECORD WAS WEAK.", "NEW RECORD. Now defend it.",
		"Now everyone has to beat YOU.", "Remember this feeling. Do it again.", "{m} m. The galaxy noticed.",
		"That's how it's done.", "You just raised the bar.", "History. Written by you.",
		"That run? Legendary.", "The record is yours. For now.", "Again. Higher.",
		# D159 owner picks
		"Your old record just retired.", "New record. New target on your back.", "You just made your old self look slow."]},
	{"id": "near_best", "box": "bubble", "col": "white", "lines": [
		"YOU LET YOUR RECORD ESCAPE.", "You were ONE move away.", "That was painfully close.",
		"{gap} m. That's all you needed.", "{gap} m. You'll feel that one tonight.", "Your record just watched you slip.",
		"So close. And you stopped.", "You touched it. Now take it.", "The record was RIGHT THERE.",
		"{gap} m from glory.", "Your record barely survived that.", "Next time, it's yours. Go.",
		# D159 owner picks
		"{gap} m. Your record felt that.", "Close isn't a record.", "Your record just got lucky.", "{gap} m. That's one breath.", "Your record is sweating."]},
	{"id": "revenge", "box": "plate", "col": "red", "lines": [
		"DIE HERE AGAIN? I DARE YOU.", "That obstacle needs to pay.", "Go back. Settle the score.",
		"Don't give it another victory.", "NOT THIS OBSTACLE AGAIN.", "It knows your weak spot now.",
		"{n} times. It's starting to enjoy this.", "Same place. Same ending. Change it.", "Go back. Look it in the eye.",
		"This obstacle is keeping score.", "It beat you {n} times. Make it the last.", "That one owns you. For now.",
		# D146: picked from Gemini's list (safety-checked: no obstacle names, no false claims, no habit guesses)
		"That exact spot again.", "It's still sitting there. Waiting.", "Don't let it have the last word.", "You're letting it keep score.", "Score's not settled yet.", "You know where it is. Go take it.",
		# D159 owner picks
		"Same spot. Again. Change the ending.", "{n} times. Not {n} plus one."]},
	{"id": "long_lost", "box": "plate", "col": "white", "lines": [
		"ALL THAT DISTANCE. ALL FOR NOTHING.", "You will think about this run.", "You were doing so well. What happened?",
		"You were flying. Then you looked down.", "That was your run. You dropped it.", "{m} m of work. One second to lose it.",
		"The best part of the run never came.", "That run deserved a better ending.", "So far. So close. So gone.",
		"That's going to sting for a while.", "You were in the zone. Where did it go?", "Remember how that felt. Use it.",
		# D159 owner picks
		"{m} m. Gone in one second.", "The best runs hurt the most to lose."]},
	{"id": "early", "box": "bubble", "col": "white", "mock": true, "lines": [
		"THAT WAS YOUR WARM-UP, RIGHT?", "You call that a run?", "We don't talk about this run.",
		"Should we pretend that didn't happen?", "Did you even want this one?", "That run ended before it started.",
		"{m} m. Even Gappi wasn't ready.", "Blink and the run was over.", "Okay. Now a REAL run.",
		"That one doesn't count. Right?", "Shake it off. Again.", "Fast exit. Faster comeback?",
		# D146: picked from Gemini's list (safety-checked: no obstacle names, no false claims, no habit guesses)
		"That ended faster than it started.", "That was... a choice.", "A brief appearance.", "That's one to skip past. Fast.",
		# D159 owner picks
		"Warm-up done. Now run.", "Let's call that practice."]},
	{"id": "funny", "box": "bubble", "col": "white", "mock": true, "lines": [
		"The obstacle wasn't even trying.", "Gravity sends its regards.", "Even gravity is surprised.",
		"That one was personal.", "Tripped? YOU?", "Gappi saw nothing. Promise.",
		"The obstacle is celebrating right now.", "That's going in the blooper reel.", "Gappi is still seeing stars.",
		"One small hop. One big fall.", "Your feet had other plans.", "Gappi needs a minute.",
		# D146: picked from Gemini's list (safety-checked: no obstacle names, no false claims, no habit guesses)
		"Bold strategy. Bad ending.", "You really committed to that mistake.", "A creative way to end it.", "Speedrunning the game over screen.", "One way to test the restart button.", "Smooth. Until the sudden stop.", "Tactical retreat.", "Class dismissed."]},
	{"id": "anger", "box": "plate", "col": "red", "lines": [
		"You blinked. It didn't.", "You really let THAT stop you?", "One mistake. That's all it took.",
		"You know exactly where it went wrong.", "You saw it coming. And still.", "You had it. Then you gave it away.",
		"Say it. That one was on you.", "It didn't move. You did.", "The way was open. Was.",
		"IT WINS THIS ROUND.", "Half a second. That's the whole story.", "You're better than that ending.",
		# D146: picked from Gemini's list (safety-checked: no obstacle names, no false claims, no habit guesses)
		"That wasn't bad luck.", "Same rhythm. Different crash.", "You had the line. Then you lost it.", "Right back to square one."]},
	{"id": "short_streak", "box": "plate", "col": "red", "lines": [
		"Prove this run was a fluke.", "One more run. I dare you.", "Take the challenge. No excuses.",
		"Think you can beat this without dying?", "Three tries. You're better than this. Show it.", "Stop warming up. Run like you mean it.",
		"Come back and finish this.", "That can't be the last word.", "Reset. Breathe. Run.",
		"The next run is yours.", "Bad streak. Break it.", "One clean run. That's all.",
		# D159 owner picks
		"Enough short ones. The long one is next."]},
	{"id": "ego", "box": "plate", "col": "red", "lines": [
		"Your best run is getting embarrassed.", "You peaked too early.", "That's your definition of a good run?",
		"Big confidence. Small score.", "That's not the player who ran {best} m.", "Where did the record-breaker go?",
		"You've run twice this far. Remember?", "Big record. Small run. Fix it.", "Your record is waiting for the real you.",
		"You set the bar. Now reach it.", "That run didn't look like you.",
		# D146: picked from Gemini's list (safety-checked: no obstacle names, no false claims, no habit guesses)
		"You looked sure. Right up until you weren't.", "Confidence alone doesn't finish runs.", "A veteran move with a rookie finish.", "All style. No finish.", "You didn't miss by much. You just missed.", "Pride doesn't soften the impact.", "Big energy for a short run."]},
	{"id": "ego_prev", "box": "plate", "col": "red", "lines": [
		"Even your previous run did better.", "Your last run is laughing at this one.", "Backwards? Really?"]},
	{"id": "chain", "box": "ribbon", "col": "gold", "lines": [
		"{n} Perfects in a row. That's a statement.", "That rhythm? Dangerous.", "YOU'RE GETTING DANGEROUS.",
		# D159 owner picks
		"{n} Perfects. Clean hands.", "That timing is getting scary."]},
	{"id": "motivation", "box": "ribbon", "col": "gold", "lines": [
		"Your next run could be the one.", "Your record won't beat itself.", "You can do better. Right now.",
		"The next run decides everything.", "Every run gets sharper.", "You were built for this. Go.",
		"Breathe. Then destroy it.", "Every run gets you closer.", "One run away from greatness.",
		"You've got more in you.", "Make today a record day.", "Trust the run. Go."]},
	{"id": "general", "box": "bubble", "col": "white", "lines": [
		"Is this really where you stop?", "You're really going to end on that?", "You owe yourself a better score.",
		"Come back with a better number.", "Don't let that be your final score.", "I bet you can't reach {goal}.",
		"Go on. Prove me wrong.", "That run deserved more.", "You know there's more in you.",
		"The next run won't forgive mistakes.", "Not bad. Not enough.", "Again. Faster. Further.",
		# D146: picked from Gemini's list (safety-checked: no obstacle names, no false claims, no habit guesses)
		"The next one is right there.", "Don't walk away on that.", "Ten seconds to erase that.", "Again. While the rhythm's fresh.", "One clean run changes the whole mood.", "Don't stop on a slip.", "That's not where the run ends.",
		# D159 owner picks
		"One more. The good one.", "Your best run hasn't happened yet.", "Good. Now better."]},
]


# Tough talk OFF: gentle, but every line still pulls you into the next run
const GENTLE := {"id": "gentle", "box": "bubble", "col": "white", "lines": [
	"Good try! The next run is the one.", "Shake it off. You've got this.", "That's a warm-up. Now the real run.",
	"Every run makes you stronger. Again!", "Gappi believes in you. Go!", "You're getting better. Keep going!",
	"Almost! One more try.", "Ready? The next one is yours.", "Fresh start. Fresh record?",
	"Learn it. Beat it. Run!", "Nice moves. Now go further!", "Your best run is still ahead."]}
const GENTLE_NEAR := {"id": "gentle_near", "box": "ribbon", "col": "gold", "lines": [
	"So close! {gap} m to your record.", "Your record is right there. Go get it!", "Just {gap} m more. You can do it!",
	"Almost a new record! Try again!", "The record is shaking. One more run!", "That close? Next run, it's yours!"]}


static func group(id: String) -> Dictionary:
	if id == "gentle":
		return GENTLE
	if id == "gentle_near":
		return GENTLE_NEAR
	for g in GROUPS:
		if g["id"] == id:
			return g
	return GROUPS[-1]


# D180 owner: the share video: [heading on the ribbon, line under it]. {m} = the big number on the card.
# Rules: you talk to a friend; at most ~16 letters on the ribbon; never say what the game cannot know about the friend.
const SHARE := {
	"normal": [["TALK IS CHEAP", "Beat {m} m. Then talk."], ["BEAT THAT", "Go on. Prove me wrong."]],
	"best": [["TOP THIS", "I raised the bar. Your turn."], ["TAKE MY CROWN", "If you've got what it takes."], ["COME TAKE IT", "My new best is waiting."],
		["RAISED THE BAR", "Now show me your best."], ["RECORD BROKEN", "Think you can do better?"]],
	"close": [["SO CLOSE", "Even I couldn't beat my best. Can you?"]],
	"long": [["CATCH ME", "I went far. Now it's your turn."], ["CAN YOU KEEP UP?", "I went further. Your turn."]],
	"short": [["BEAT MY BEST", "I dare you."]],
	"any": [["DON'T BACK DOWN", "Accept the challenge."], ["YOU VS ME", "Let's settle this."], ["PROVE YOURSELF", "There's only one way to find out."]],
}
const SHARE_LONG_M := 1000       # a long run
const SHARE_SHORT := 0.35        # under this part of the best distance: the card shows the best instead


static func num(n: int) -> String:
	var s := str(n)
	return s if s.length() < 4 else s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)


static func share(m: int, best: int, new_best: bool, close: bool, last: String) -> Dictionary:
	## what the share card says about this run. Only one number: the run, or (weak run) the best
	var kind := "normal"
	if new_best or m >= best:
		kind = "best"
	elif close:
		kind = "close"
	elif m >= SHARE_LONG_M:
		kind = "long"
	elif m < best * SHARE_SHORT:
		kind = "short"
	var pool: Array = SHARE[kind] + SHARE["any"]
	pool = pool.filter(func(l): return l[0] != last)      # never the same heading twice in a row
	var own: Array = pool.filter(func(l): return l in SHARE[kind])
	var l: Array = own.pick_random() if not own.is_empty() and randf() < 0.75 else pool.pick_random()
	return share_words(l, kind, m, best)


static func share_words(l: Array, kind: String, m: int, best: int) -> Dictionary:
	var n := num(best if kind == "short" else m)
	return {"kind": kind, "head": l[0], "line": String(l[1]).replace("{m}", n), "num": n + " m",
		"label": {"short": "MY BEST", "best": "NEW BEST"}.get(kind, "MY RUN")}
