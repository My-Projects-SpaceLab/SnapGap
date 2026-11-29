#!/usr/bin/env python3
"""Decode Super Mario Bros. (NES) level object data and measure its placement rules.

Input: src/levels/objects.asm from the public SMB1 disassembly (github.com/Xkeeper0/smb1).
The file is NOT stored in this repo (it is Nintendo's level data); pass its path:

    python3 tools/smb_levels.py path/to/objects.asm            # summary tables
    python3 tools/smb_levels.py path/to/objects.asm --dump 1-1  # every object of one level

Object format (from DecodeAreaData / AreaParserCore in the disassembly):
  2 bytes per object, $fd = end. Byte 1: high nibble = column in page (0-15), low nibble = row.
  Byte 2: bit 7 = object starts a new page.
  rows 0-11: bits 6-4 != 0 -> large object (type = bits 6-4, length = low nibble):
             1 AreaStyle, 2 RowOfBricks, 3 RowOfSolidBlocks, 4 RowOfCoins, 5 ColumnOfBricks,
             6 ColumnOfSolidBlocks, 7 VerticalPipe;  bits 6-4 == 0 -> small object (low nibble):
             0 ?power-up, 1 ?coin, 2 hidden coin, 3 hidden 1-up, 4 brick power-up, 5 brick vine,
             6 brick star, 7 brick coins, 8 brick 1-up, 9 water pipe, A empty block, B jumpspring
  row 12: bits 6-4 -> 0 Hole, 1 pulley rope, 2-4 bridge high/mid/low, 5 water hole,
          6 ?-block row high, 7 ?-block row low   (length = low nibble)
  row 13: d6 clear = page skip (low 5 bits = page); d6 set -> special (flagpole, intro pipe...)
  row 14: area attribute change (scenery / floor pattern)
  row 15: bits 6-4 -> 0 rope, 1 balance rope, 2 castle, 3 staircase, 4 exit pipe, 5 flag balls
Units: 1 tile = 16 px = 1 small-Mario height (= 1 SnapGap metre). Checked on World 1-1: pipe tops
at rows 9/8/7 with heights 2/3/4 put the floor surface at row 11, so a block at row r is the
(11 - r)-th tile above the ground (1 = resting on the ground; ?-blocks at row 7 = 4th tile up).
Pipe height = (low nibble & 7) + 1 (bit 3 marks warp pipes). Validated against 1-1: ? at col 16,
bricks 20-24, pipes 28/38/46/57 (2/3/4/4 tall), pits at 69 (2 wide), 86 (3), 153 (2), stairs 134/148/181.
"""
import re
import sys
from collections import Counter, defaultdict

LARGE = {1: "area-style", 2: "brick-row", 3: "solid-row", 4: "coin-row", 5: "brick-column",
         6: "solid-column", 7: "pipe"}
SMALL = {0: "?-powerup", 1: "?-coin", 2: "hidden-coin", 3: "hidden-1up", 4: "brick-powerup",
         5: "brick-vine", 6: "brick-star", 7: "brick-coins", 8: "brick-1up", 9: "water-pipe",
         10: "empty-block", 11: "jumpspring"}
ROW12 = {0: "hole", 1: "pulley-rope", 2: "bridge-high", 3: "bridge-mid", 4: "bridge-low",
         5: "water-hole", 6: "?-row-high", 7: "?-row-low"}
ROW15 = {0: "rope", 1: "balance-rope", 2: "castle", 3: "staircase", 4: "exit-pipe", 5: "flag-balls"}
FLOOR_ROW = 11


def parse(path):
    """-> list of (level names, label, [bytes])"""
    areas, cur, names, pending = [], None, [], []
    for line in open(path, encoding="utf-8", errors="replace"):
        s = line.strip()
        m = re.match(r";\s*level\s+(.*)", s, re.I)
        if m:
            pending = [n.strip() for n in m.group(1).split("/")]
            continue
        m = re.match(r"(L_\w+):", s)
        if m:
            cur = [pending, m.group(1), []]
            areas.append(cur)
            pending = []
            continue
        if cur and s.startswith(".db"):
            cur[2] += [int(x, 16) for x in re.findall(r"\$([0-9a-fA-F]{2})", s)]
    return areas


def decode(data):
    objs, page, i = [], 0, 2          # first 2 bytes = header
    while i < len(data) and data[i] != 0xFD:
        b1, b2 = data[i], data[i + 1]
        i += 2
        if b2 & 0x80:
            page += 1
        col, row = page * 16 + (b1 >> 4), b1 & 0x0F
        typ, low = (b2 >> 4) & 0x07, b2 & 0x0F
        if row == 13 and not (b2 & 0x40):
            page = b2 & 0x1F
            continue
        if row <= 11:
            name, length = (LARGE[typ], low + 1) if typ else (SMALL.get(low, f"small{low}"), 1)
            if typ == 7:
                length = (low & 7) + 1           # pipe height
        elif row == 12:
            name, length = ROW12[typ], low + 1
        elif row == 15:
            name, length = ROW15.get(typ, f"row15-{typ}"), low + 1
        elif row == 14:
            name, length = "attr", 0
        else:
            name, length = "special", 0
        objs.append(dict(col=col, row=row, name=name, len=length))
    return objs


def stats(areas):
    gaps, above, coins_rows, pipes = Counter(), Counter(), Counter(), Counter()
    spacing = []
    blocks_per_level, out = {}, []
    for names, label, data in areas:
        if not names or not label.startswith(("L_Ground", "L_Underground")):
            continue
        objs = decode(data)
        lvl = "/".join(names)
        last_x = None
        for o in objs:
            n = o["name"]
            if n in ("hole", "water-hole"):
                gaps[o["len"]] += 1
            if n.startswith(("?", "brick", "hidden", "empty")) or n in ("brick-row", "?-row-high", "?-row-low"):
                h = FLOOR_ROW - o["row"] if o["row"] <= 11 else ({"?-row-high": FLOOR_ROW - 3, "?-row-low": FLOOR_ROW - 7}.get(n))
                if h is not None:
                    above[h] += 1
            if n == "coin-row":
                coins_rows[(FLOOR_ROW - o["row"], o["len"])] += 1
            if n == "pipe":
                pipes[o["len"]] += 1
            if n in ("hole", "pipe", "brick-row", "?-powerup", "?-coin", "staircase", "solid-column", "coin-row"):
                if last_x is not None and o["col"] > last_x:
                    spacing.append(o["col"] - last_x)
                last_x = o["col"] + max(o["len"], 1)
        out.append((lvl, label, len(objs)))
    return gaps, above, coins_rows, pipes, spacing, out


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return
    areas = parse(sys.argv[1])
    if "--dump" in sys.argv:
        want = sys.argv[sys.argv.index("--dump") + 1]
        for names, label, data in areas:
            if want in names:
                print(f"# {want} ({label})")
                for o in decode(data):
                    h = f"{FLOOR_ROW - o['row']:>3} up" if o["row"] <= 11 else "     "
                    print(f"col {o['col']:4d}  row {o['row']:2d} {h}  {o['name']:14} len {o['len']}")
        return
    gaps, above, coins_rows, pipes, spacing, out = stats(areas)
    print("levels decoded:", ", ".join(f"{l}" for l, _, _ in out))
    print("\npit widths (tiles = metres):", dict(sorted(gaps.items())))
    print("block heights above ground (tiles):", dict(sorted(above.items())))
    print("coin rows (height, length):", dict(sorted(coins_rows.items())))
    print("pipe heights:", dict(sorted(pipes.items())))
    sp = sorted(spacing)
    if sp:
        print(f"distance between features (tiles): min {sp[0]}, median {sp[len(sp)//2]}, "
              f"25% {sp[len(sp)//4]}, 75% {sp[3*len(sp)//4]}, max {sp[-1]}  (n={len(sp)})")


if __name__ == "__main__":
    main()
