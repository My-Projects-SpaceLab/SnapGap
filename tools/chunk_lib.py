"""D150: read / write hand-made sections (game/sections/*.tscn) and cut them into beats.
A beat = one obstacle group with its take-off marks and coins, cut where the runner is on flat ground
with nothing near. New chunks are made from proven beats (and a few new ones), then tested with
`godot --headless -- --secsim=NAME --skill=N`."""
import re, glob, os

PX = 64.0
ROOT = os.path.join(os.path.dirname(__file__), "..", "game")
PIECES = ["brick", "coin", "gap", "glass", "hurdle", "spring", "takeoff", "wall", "wood", "red", "crumble", "dropwall", "step", "power"]
DEF_W = {"wall": 0.5, "gap": 2.0, "brick": 4.0, "glass": 0.3, "crumble": 2.0, "dropwall": 0.5, "step": 3.2}
SPAN_W = {"wood": 1.5, "red": 0.5, "spring": 0.8, "hurdle": 0.5, "coin": 0.3, "power": 0.4, "takeoff": 0.0}


def parse(path):
    t = open(path).read()
    ext = {m.group(2): m.group(1).replace(".tscn", "") for m in re.finditer(r'path="res://scenes/pieces/([^"]+)" id="(\w+)"', t)}
    head = {}
    for k in ["stage_from", "stage_to", "difficulty", "weight", "design_speed", "notes", "zone", "intro"]:
        m = re.search(r'^%s = (.+)$' % k, t, re.M)
        if m:
            head[k] = m.group(1)
    items = []
    for blk in re.split(r'\n(?=\[node)', t):
        m = re.search(r'instance=ExtResource\("(\w+)"\)', blk)
        if not m:
            continue
        k = ext.get(m.group(1), "?")
        p = re.search(r'position = Vector2\(([-\d.e]+), ([-\d.e]+)\)', blk)
        x, y = (float(p.group(1)) / PX, -float(p.group(2)) / PX) if p else (0.0, 0.0)
        it = {"k": k, "x": x, "y": y}
        w = re.search(r'width_m = ([\d.]+)', blk)
        if w:
            it["w"] = float(w.group(1))
        h = re.search(r'height_m = ([\d.]+)', blk)
        if h:
            it["h"] = float(h.group(1))
        if re.search(r'^air = true', blk, re.M):
            it["air"] = True
        if re.search(r'^tap = true', blk, re.M):
            it["tap"] = True
        items.append(it)
    items.sort(key=lambda i: i["x"])
    return head, items


def width(it):
    return it.get("w", DEF_W.get(it["k"], SPAN_W.get(it["k"], 0.5)))


def beats(items, quiet=2.2):
    """cut where nothing occupies x-quiet..x+quiet (flat ground, nothing near)"""
    out, cur, end = [], [], -99.0
    for it in items:
        if cur and it["x"] - end > quiet * 2 and it["k"] != "coin" or (cur and it["x"] - end > quiet * 3):
            out.append(cur)
            cur = []
        cur.append(it)
        end = max(end, it["x"] + width(it)) if cur else it["x"] + width(it)
        if len(cur) == 1:
            end = it["x"] + width(it)
    if cur:
        out.append(cur)
    res = []
    for b in out:
        x0 = min(i["x"] for i in b)
        x1 = max(i["x"] + width(i) for i in b)
        res.append({"items": [dict(i, x=i["x"] - x0) for i in b], "len": x1 - x0,
                    "kinds": sorted(set(i["k"] for i in b if i["k"] not in ("coin", "takeoff")))})
    return res


def write(name, items, stage_from, stage_to, difficulty, weight, notes):
    kinds = sorted(set(i["k"] for i in items))
    ids = {k: str(n + 2) for n, k in enumerate(kinds)}
    lines = ['[gd_scene load_steps=%d format=3]' % (len(kinds) + 2), '',
             '[ext_resource type="Script" path="res://scripts/section.gd" id="1"]']
    for k in kinds:
        lines.append('[ext_resource type="PackedScene" path="res://scenes/pieces/%s.tscn" id="%s"]' % (k, ids[k]))
    lines += ['', '[node name="%s" type="Node2D"]' % name, 'script = ExtResource("1")',
              'stage_to = %d' % stage_to, 'stage_from = %d' % stage_from, 'difficulty = "%s"' % difficulty,
              'weight = %.1f' % weight, 'design_speed = 8.0', 'notes = "%s"' % notes.replace('"', "'")]
    cnt = {}
    for it in sorted(items, key=lambda i: i["x"]):
        cnt[it["k"]] = cnt.get(it["k"], 0) + 1
        lines += ['', '[node name="%s%d" parent="." instance=ExtResource("%s")]' % (it["k"], cnt[it["k"]], ids[it["k"]]),
                  'position = Vector2(%.1f, %.1f)' % (it["x"] * PX, -it["y"] * PX + 0.0)]
        if "w" in it:
            lines.append('width_m = %.2f' % it["w"])
        if "h" in it:
            lines.append('height_m = %.2f' % it["h"])
        if it.get("air"):
            lines.append('air = true')
        if it.get("tap"):
            lines.append('tap = true')
    open(os.path.join(ROOT, "sections", name + ".tscn"), "w").write("\n".join(lines) + "\n")


def all_sections():
    out = {}
    for f in sorted(glob.glob(os.path.join(ROOT, "sections", "*.tscn"))):
        out[os.path.basename(f)[:-5]] = parse(f)
    return out
