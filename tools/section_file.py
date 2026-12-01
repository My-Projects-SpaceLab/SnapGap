"""Read a game/sections/*.tscn file into a make_sections.Section (for the checkers)."""
import sys, re, glob, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_sections as M
PX = 64.0
def load(path):
    txt = open(path).read()
    ext = {m.group(2): m.group(1) for m in re.finditer(r'path="res://scenes/pieces/(\w+)\.tscn" id="([^"]+)"', txt)}
    zone = (re.search(r'zone = "(\w+)"', txt) or [None, "land"])[1]
    stage = int((re.search(r'stage_from = (\d+)', txt) or [0, 0])[1])
    diff = (re.search(r'difficulty = "(\w+)"', txt) or [None, "medium"])[1]
    sec = M.Section(os.path.basename(path)[:-5], stage, 1.0, "", diff, False, zone)
    sec.weight = float((re.search(r'\nweight = ([\d.]+)', txt) or [0, 1.0])[1])
    sec.stage_to = int((re.search(r'stage_to = (\d+)', txt) or [0, 10])[1])
    for blk in txt.split('\n\n'):
        m = re.search(r'instance=ExtResource\("([^"]+)"\)', blk)
        if not m: continue
        kind = ext[m.group(1)]
        pm = re.search(r'position = Vector2\(([-\d.]+), ([-\d.]+)\)', blk)
        x, y = (float(pm.group(1)), float(pm.group(2))) if pm else (0.0, 0.0)
        it = dict(kind=kind, x=x / PX, y=-y / PX)
        for key in ('width_m', 'height_m'):
            km = re.search(key + r' = ([-\d.]+)', blk)
            if km: it[key] = float(km.group(1))
        if kind in ('gap', 'brick', 'crumble'): it.setdefault('width_m', 2.0)
        if kind == 'step': it.setdefault('width_m', 2.0); it.setdefault('height_m', 1.25)
        if kind == 'gap': it['y'] = 0.0
        it['tap'] = 'tap = true' in blk
        it['air'] = 'air = true' in blk
        sec.items.append(it)
    return sec
if __name__ == '__main__':
    bad = 0
    for f in sorted(glob.glob('/home/user/SnapGap/game/sections/*.tscn')):
        s = load(f); res = []
        for v in [float(a) for a in sys.argv[1:]] or (8.0, 11.0, 14.0):
            inf = {}; ok, got, tot = M.check(s, v, inf)
            if not ok or got < tot: res.append((v, ok, f"{got}/{tot}", inf.get('why'), inf.get('x')))
        if res: bad += 1; print(s.name, res)
    print("problems:", bad)
