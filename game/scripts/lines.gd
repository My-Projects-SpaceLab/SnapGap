extends RefCounted
## The game-over line: the owner's statements (2026-12-09) + 2 per group that speak TO the player (added with the
## owner's OK: "should feel like it's talking to us"; the owner's lines come first in each list), matched to what really happened in the run.
## Situations are checked from the top; the first true one picks the group. Inside a group: a line not
## shown in the last 10 games. Mocking / funny lines at most once every 3 games. Lines that need numbers
## use the real numbers ({gap} {n} {goal}). Lines about friends or other players ("Your friend would have
## survived that", "Somebody just beat your score", "STILL PLAYING SECOND PLACE?" ...) are NOT used until
## the game has real friend / leaderboard data (v2): the game never claims what it cannot prove.
## box: ribbon (gold: respect, shock), plate (anger, revenge, ego, pressure), bubble (rush, funny, mocking).
## col: red = anger / revenge / ego, gold = respect, white = rush / pressure / funny.

const GROUPS := [
	# exceptional run: shocked (new best by 25%+)
	{"id": "shock", "box": "ribbon", "col": "gold", "lines": [
		"YOU'RE NOT NORMAL.", "YOU'RE GETTING DANGEROUS.",
		"I didn't think you had that in you.", "Okay. Now I'm scared of you."]},
	# new personal best: respect / dominance
	{"id": "best", "box": "ribbon", "col": "gold", "lines": [
		"YOUR OLD SELF JUST GOT DESTROYED.", "YOUR OLD RECORD WAS WEAK.",
		"Fine. You earned that one.", "Now YOU have to beat that."]},
	# missed the best by a little: rush / provoking
	{"id": "near_best", "box": "bubble", "col": "white", "lines": [
		"YOU LET YOUR RECORD ESCAPE.", "{gap} metres. That's all you need.", "You were ONE move away.",
		"That was painfully close.", "You were almost somebody.", "You were so close to something special.",
		"Your record is within reach. Go.",
		"{gap} m. I felt that from here.", "Your record just watched you fall.", "That close... and you stopped?"]},
	{"id": "near_best_tiny", "box": "bubble", "col": "white", "lines": [
		"You lost your crown by ONE STEP.", "That was painfully close.", "YOU LET YOUR RECORD ESCAPE."]},
	# the same obstacle got you again: revenge
	{"id": "revenge", "box": "plate", "col": "red", "lines": [
		"NOT THIS OBSTACLE AGAIN.", "DIE HERE AGAIN? I DARE YOU.", "Same obstacle. One more fight.",
		"You owe that obstacle a rematch.", "That obstacle needs to pay.", "Go back. Settle the score.",
		"Don't give it another victory.", "That obstacle got away again.",
		"It's laughing at you right now.", "Again? It knows your moves now."]},
	{"id": "revenge_2", "box": "plate", "col": "red", "lines": [
		"It got you once. Don't let it happen twice.", "Same obstacle. One more fight.", "You owe that obstacle a rematch."]},
	{"id": "revenge_jump", "box": "plate", "col": "red", "lines": [
		"THAT JUMP IS STARTING TO OWN YOU.", "That jump was personal.", "Same obstacle. One more fight."]},
	# a long run lost (not a best)
	{"id": "long_lost", "box": "plate", "col": "white", "lines": [
		"ALL THAT DISTANCE. ALL FOR NOTHING.", "You will think about this run.", "You were doing so well. What happened?",
		"One stupid mistake. That's all it took.", "You didn't come this far to stop here.",
		"I almost believed in you.", "That one is going to hurt tonight."]},
	# died very early: mocking
	{"id": "early", "box": "bubble", "col": "white", "mock": true, "lines": [
		"THAT WAS YOUR WARM-UP, RIGHT?", "You call that a run?", "We don't talk about this run.",
		"Should we pretend that didn't happen?", "Did your fingers disconnect?", "Maybe try keeping your eyes open.",
		"Big confidence. Small score.",
		"Wait... that's it?", "Blink and you missed your own run."]},
	# tripped / fell on a simple piece: funny but insulting
	{"id": "funny", "box": "bubble", "col": "white", "mock": true, "lines": [
		"The obstacle wasn't even trying.", "Gravity sends its regards.", "Even gravity is surprised.",
		"Your character is disappointed.", "Your character deserves better.", "Maybe the obstacle deserves the coins.",
		"Your feet had one job.", "Even Gappi looked away."]},
	# a crash at a wall (late, crushed, bonk): anger
	{"id": "anger", "box": "plate", "col": "red", "lines": [
		"You blinked. It didn't.", "The obstacle won. Again.", "You really let THAT kill you?",
		"You know exactly where you messed up.", "One stupid mistake. That's all it took.", "You're really letting it win?",
		"Seriously? THAT one?", "I watched that. Painful."]},
	# several short runs in a row: challenging
	{"id": "short_streak", "box": "plate", "col": "red", "lines": [
		"Prove this run was a fluke.", "One more run. I dare you.", "Take the challenge. No excuses.",
		"Imagine quitting now.", "Close the game? After that?", "Think you can beat this without dying?",
		"Stop warming up. Run."]},
	# a good player (best 500 m+) far below their best: ego
	{"id": "ego", "box": "plate", "col": "red", "lines": [
		"Your best run is getting embarrassed.", "Someone your level should do better.", "Still calling yourself good?",
		"You thought you were better than this?", "Your skills need an update.", "That's your definition of a good run?",
		"Talk less. Run further.", "You peaked too early.", "You haven't earned that crown.",
		"I expected more from you.", "Your record is ashamed of this."]},
	{"id": "ego_prev", "box": "plate", "col": "red", "lines": [
		"Even your previous run did better."]},
	{"id": "crown_dust", "box": "plate", "col": "red", "lines": [
		"Your crown is collecting dust."]},
	# owner: the gold ribbon also comes SOMETIMES to motivate (positive), after a normal run or a near best
	{"id": "motivation", "box": "ribbon", "col": "gold", "lines": [
		"Your record is within reach. Go.", "Your next run could be the one.", "You can do better. Right now.",
		"The next run decides everything.", "You know you can do better.", "You didn't come this far to stop here.",
		"You're close. I can feel it.", "Breathe. Then destroy it."]},
	# a big Perfect chain this run (rare respect)
	{"id": "chain", "box": "ribbon", "col": "gold", "lines": [
		"YOU'RE GETTING DANGEROUS.", "YOU'RE NOT NORMAL."]},
	# normal run: pressure / rush / challenge
	{"id": "general", "box": "bubble", "col": "white", "lines": [
		"Is this really where you stop?", "You know you can do better.", "Don't make me watch that again.",
		"You're really going to end on that?", "Your next run better be personal.", "You owe yourself a better score.",
		"Come back with a better number.", "Your next run could be the one.", "You can do better. Right now.",
		"Don't stop on this run.", "The next run decides everything.", "Don't let that be your final score.",
		"I bet you can't reach {goal}.", "Bet you won't survive another 30 seconds.",
		"Go on. Prove me wrong.", "You're not done. I can tell."]},
]


static func group(id: String) -> Dictionary:
	for g in GROUPS:
		if g["id"] == id:
			return g
	return GROUPS[-1]
