#!/usr/bin/env python3
"""Super Mario Bros. (NES, 1985) jump, frame by frame, from the game's own data tables,
converted to SnapGap units and compared with SnapGap's jump.

Source: SMBpedia "Movement" (from doppelganger's SMB1 disassembly)
  https://simplistic6502.github.io/smb1_tll/smbpedia_movement.html
  - take-off speed tier by horizontal speed (subpixels/frame): < 9, < 16, < 25, < 28, >= 28
  - PlayerYSpdData   (start vertical speed, px/frame) = [-4, -4, -4, -5, -5]
  - JumpMForceData   (gravity while rising with A held, 1/256 px/frame^2) = [0x20, 0x20, 0x1e, 0x28, 0x28]
  - FallMForceData   (gravity after A is released or once falling)        = [0x70, 0x70, 0x60, 0x90, 0x90]
  - "VerticalForceDown is copied to VerticalForce when Mario is in the air and either his speed is
     greater or equal to zero, or the A button has been released."  -> once switched, it stays.
  - horizontal speed caps: 24 subpixels/frame walking, 40 running (16 subpixels = 1 px)
NOT on that page: the vertical speed cap value. 4 px/frame is assumed here (MAX_FALL_PX).

Units: small Mario is 16 px (one tile) tall = our runner (1.0 m). So 16 px = 1 m. NES ~60 frames/s.

Run: python3 tools/mario_jump.py
"""
FPS = 60.0
PX_PER_M = 16.0
MAX_FALL_PX = 4.0          # assumed (not on the source page)
TIERS = [  # name, take-off x speed (subpx/frame), start vy (px/f), rise force, fall force (1/256 px/f^2)
    ("standing/slow walk", 8, 4, 0x20, 0x70),
    ("walk", 15, 4, 0x20, 0x70),
    ("fast walk", 24, 4, 0x1E, 0x60),
    ("run (just)", 27, 5, 0x28, 0x90),
    ("full run", 40, 5, 0x28, 0x90),
]


def mario(v0, rise, fall, hold_frames):
    """returns list of heights (px, up = +) per frame until landing"""
    y, vy, force, out, f = 0.0, -float(v0), rise / 256.0, [], 0
    while True:
        f += 1
        released = f > hold_frames
        if vy >= 0 or released:
            force = fall / 256.0              # copied once, stays for the rest of the jump
        y -= vy                               # NES: positive speed = down
        vy = min(vy + force, MAX_FALL_PX)
        if y <= 0:
            return out
        out.append(y)


def shape(h):
    top = max(h)
    k_top = h.index(top)
    near = sum(1 for y in h if y >= top * 0.9)   # frames within 10% of the top = "float" time
    return top, k_top + 1, len(h) + 1 - (k_top + 1), len(h) + 1, near


def main():
    print("# Super Mario Bros. jump in SnapGap units (16 px = 1 m runner, 60 fps)\n")
    print("```")
    print("tier                x speed     jump  | height        | rise         | fall         | total        | within 10% of top | fall g / rise g")
    for name, xs, v0, r, fl in TIERS:
        vx = xs / 16.0 * FPS / PX_PER_M        # m/s
        for hold, label in ((10**6, "HOLD"), (1, "tap ")):
            h = mario(v0, r, fl, hold)
            top, fr, ff, ft, near = shape(h)
            print(f"{name:19} {vx:4.1f} m/s  {label} | {top:5.1f} px {top/PX_PER_M:4.2f} m | "
                  f"{fr/FPS*1000:4.0f} ms {fr/FPS*vx:4.1f} m | {ff/FPS*1000:4.0f} ms {ff/FPS*vx:4.1f} m | "
                  f"{ft/FPS*1000:4.0f} ms {ft/FPS*vx:4.1f} m | {near/FPS*1000:4.0f} ms          | {fl/r:4.2f}")
    print("```")
    print("\nIn SI units (1 m = 16 px): start speed 4 px/f = 15.0 m/s, 5 px/f = 18.8 m/s;")
    for name, xs, v0, r, fl in TIERS[::2]:
        print(f"  {name:19}: rise gravity {r/256*FPS*FPS/PX_PER_M:5.1f} m/s^2, fall gravity {fl/256*FPS*FPS/PX_PER_M:5.1f} m/s^2")


if __name__ == "__main__":
    main()
