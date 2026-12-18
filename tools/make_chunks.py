"""D150 owner: new hand-made chunks (s300+). Built from beats of the proven sections plus a few new
beats (two / three walls touching, glass on the beat). Run: python3 tools/make_chunks.py
then test: godot --headless --path game -- --secsim=s3* --skill=N"""
import random, chunk_lib as c

rng = random.Random(150)
# not the new ones, and not the "edge" sections (their jumps start past the edge: even the perfect
# autopilot falls there, so their beats are not safe to reuse)
SECS = {n: v for n, v in c.all_sections().items() if v[0].get("zone", '"land"') == '"land"' and not n.startswith("s3") and "_edge_" not in n}
LIB = {}
for n, (h, items) in SECS.items():
    diff = h.get("difficulty", '"medium"').strip('"')
    for b in c.beats(items):
        b["from"] = n
        b["diff"] = diff
        LIB.setdefault("+".join(b["kinds"]), []).append(b)


def pick(kinds, diff=None):
    pool = [b for b in LIB.get(kinds, []) if not bad_start(b)]
    if diff:
        pool = [b for b in pool if b["diff"] == diff] or pool
    return rng.choice(pool) if pool else None


def bad_start(b):
    """a take-off mark inside a gap that started earlier in the beat = a jump from thin air"""
    for g in b["items"]:
        if g["k"] == "gap":
            for t in b["items"]:
                if t["k"] == "takeoff" and abs(t["y"]) < 0.01 and g["x"] + 0.05 < t["x"] < g["x"] + g.get("w", 2.0):
                    return True
    return False


def coins(x, n=3, y=0.43, step=0.7):
    return [{"k": "coin", "x": x + i * step, "y": y} for i in range(n)]


def wall_beat(kind="wall", n=1, gap=1.07):
    """n walls side by side, coins after. gap 0.72 = touching (the front + side face of one wall);
    D153 owner: 1.07 = a small gap you can see, so it reads as 2 walls (still snap, snap)"""
    its = []
    for i in range(n):
        its.append({"k": kind, "x": i * gap, "y": 0.0})
    end = (n - 1) * gap + (1.5 if kind == "wood" else 0.5) + 0.22
    its += coins(end + 1.0)
    return {"items": its, "len": end + 2.6, "kinds": [kind]}


def build(name, parts, stage_from, stage_to, diff, weight, notes, rest=5.0):
    items, x = [], 0.0
    used = []
    for b in parts:
        if b is None:
            continue
        for it in b["items"]:
            items.append(dict(it, x=it["x"] + x))
        x += b["len"] + rest
        if "from" in b:
            used.append(b["from"])
    c.write(name, items, stage_from, stage_to, diff, weight, notes + (" | beats from " + ", ".join(sorted(set(used))) if used else ""))
    return name


made = []
# 1. Snap-Snap: two walls touching, twice; tap SNAP twice fast (D149 makes the second hole quick)
made.append(build("s300_snap_snap", [wall_beat(), wall_beat(n=2), wall_beat(n=2)], 2, 10, "medium", 1.2,
                  "Snap-Snap: two walls touching. Snap, snap, no delay."))
# 2. Snap Train: 3 walls touching (later)
made.append(build("s301_snap_train", [wall_beat(n=2), wall_beat(n=3), pick("hurdle+wall"), wall_beat(n=3)], 5, 10, "hard", 1.0,
                  "Snap Train: three walls touching. 'I did THAT?'"))
# 3. Glass Beat: glass walls on a steady beat
made.append(build("s302_glass_beat", [wall_beat("glass"), wall_beat("glass"), wall_beat("glass"), wall_beat("glass")], 2, 10, "easy", 1.0,
                  "Glass Beat: four glass walls on one rhythm.", rest=4.0))
# 4. Spring Snap: spring throws you into an air wall, twice, then a ground wall
made.append(build("s303_spring_snap", [pick("spring+wall"), pick("spring+wall"), wall_beat()], 3, 10, "medium", 1.2,
                  "Spring Snap: a spring throws you up to an air wall. Snap in the air."))
# 5. Greed Ladder: bricks + spring up, power-up spot up high, then down to a wall
made.append(build("s304_greed_ladder", [pick("brick+spring"), pick("brick+power"), pick("brick+spring+wall"), wall_beat()], 3, 10, "medium", 1.0,
                  "Greed Ladder: climb the springs for the coins and the power-up spot; the high path pays."))
# 6. Crumble Sprint: crumbling bricks over gaps, no stopping, then a wall on the far side
made.append(build("s305_crumble_sprint", [pick("crumble+gap"), pick("crumble+gap"), pick("crumble+gap"), pick("crumble+gap+wall")], 4, 10, "hard", 1.0,
                  "Crumble Sprint: crumbling bricks, gap after gap, then a wall."))
# 7. Fake Rest: it looks like a breather, then two fast walls
fake = {"items": coins(2.0, 5, 0.43, 1.2), "len": 9.0, "kinds": []}
made.append(build("s306_fake_rest", [fake, wall_beat("red"), wall_beat(n=2)], 3, 10, "medium", 0.8,
                  "Fake Rest: quiet and flat... then a lava wall and two walls touching."))
# 8. Drop Duel: falling walls one after another
made.append(build("s307_drop_duel", [pick("dropwall"), pick("dropwall"), pick("dropwall+hurdle+wall")], 4, 10, "hard", 1.0,
                  "Drop Duel: walls fall from the sky one after another."))
# 9. Last Gap: long jumps with coin arcs, then a wall
made.append(build("s308_long_gaps", [pick("gap"), pick("gap"), pick("gap+wall")], 1, 10, "easy", 1.0,
                  "Long Gaps: big jumps with coin arcs, then one wall."))
# 10. Hurdle Rush: jump, snap, jump, snap
made.append(build("s309_hurdle_rush", [pick("hurdle+wall"), pick("hurdle+wall"), pick("hurdle+wall")], 2, 10, "medium", 1.2,
                  "Hurdle Rush: hop, snap, hop, snap."))
# 11. Sky Road: up on bricks, springs, and down again (air the whole time)
made.append(build("s310_sky_road", [pick("brick+spring"), pick("brick+gap+hurdle+wall"), pick("brick+spring+wall")], 4, 10, "hard", 1.0,
                  "Sky Road: up and down, mostly in the air."))
# 12. Wood + Lava: the materials mixed (wood is wide, lava snaps fast)
made.append(build("s311_wood_lava", [wall_beat("wood"), wall_beat("red"), wall_beat("wood"), wall_beat("red")], 3, 10, "medium", 1.0,
                  "Wood and Lava: a wide wall, then a fast one, twice."))
# 13-18. Mega combos: 5 beats from different families (each one different, bigger)
fams = ["wall", "hurdle+wall", "crumble+gap", "gap", "spring+wall", "glass+hurdle+wall", "red", "dropwall", "gap+hurdle+wall", "brick+gap+hurdle+wall", "wood"]
for i, (nm, sf, df) in enumerate([("s312_galaxy_mix_a", 2, "medium"), ("s313_galaxy_mix_b", 3, "medium"), ("s314_galaxy_mix_c", 4, "hard"),
                                  ("s315_galaxy_mix_d", 5, "hard"), ("s316_galaxy_mix_e", 1, "easy"), ("s317_galaxy_mix_f", 6, "hard")]):
    fs = rng.sample(fams, 5)
    parts = [pick(f, df if df != "medium" else None) for f in fs]
    if df == "easy":
        parts = [wall_beat(), pick("gap", "easy"), pick("hurdle+wall", "easy"), wall_beat("glass"), pick("gap", "easy")]
    made.append(build(nm, parts, sf, 10, df, 0.8, "Galaxy Mix: five different beats in one long chunk (%s)." % ", ".join(fs if df != "easy" else ["wall", "gap", "hurdle+wall", "glass", "gap"])))
print(" ".join(made))
