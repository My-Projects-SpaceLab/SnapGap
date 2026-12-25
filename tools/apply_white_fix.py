"""D161 (owner yes): put the Gapster white-spot fix (tools/fur_fix_areas.py + .json) into the game.
Every frame gets the areas of the pose picture it shares (same teal picture). Teal frame stays the guide.
The pictures before the fix are kept in archive/cleanup_d181/art_source/gapster_before_white_fix/.
Use:  python3 tools/apply_white_fix.py"""
import hashlib
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fur_fix_areas  # noqa: E402

ROOT = os.path.join(HERE, "..")
GAP = os.path.join(ROOT, "game", "art", "gappi")
KEEP = os.path.join(ROOT, "archive", "cleanup_d181", "art_source", "gapster_before_white_fix")
FOLDERS = ["gapster", "gapster_berry", "gapster_coral", "gapster_lime", "gapster_plum", "gapster_shadow", "gapster_snow"]


def md5(p):
    return hashlib.md5(open(p, "rb").read()).hexdigest()


def main():
    if not os.path.isdir(KEEP):
        for d in FOLDERS:
            shutil.copytree(os.path.join(GAP, d), os.path.join(KEEP, d), ignore=shutil.ignore_patterns("*.import"))
    teal_dir = os.path.join(KEEP, "gapster")
    frames = sorted(f[:-4] for f in os.listdir(teal_dir) if f.endswith(".png"))
    pose_of_md5 = {md5(os.path.join(teal_dir, p + ".png")): p for p in fur_fix_areas.AREAS if not p.startswith("_")}
    for d in FOLDERS:
        for fr in frames:
            pose = pose_of_md5.get(md5(os.path.join(teal_dir, fr + ".png")))
            src = os.path.join(KEEP, d, fr + ".png")
            if pose and os.path.exists(src):
                fur_fix_areas.fix(pose, os.path.join(teal_dir, pose + ".png"), src, os.path.join(GAP, d, fr + ".png"))
        print(d, "done", flush=True)


if __name__ == "__main__":
    main()
