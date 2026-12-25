"""D187: the small web version (for Poki; also good for CrazyGames). The normal game is not touched: everything happens in a copy.
  First part (start download): a stripped Godot engine + home, Gappi, the first land, sounds. Second part (more.pck): songs, Gapster, Gaplord,
  skins, badges, orbs, later walls: fetched while the player already plays, used at the next pause / card / home (songs at once).
Needs: Godot 4.7.2 with its web export, ffmpeg, Pillow, patch.   Use: python3 poki/make_small.py PATH_TO_GODOT [OUT_FOLDER]
If the patch does not fit any more (the game changed at those lines): update poki/small_web.patch by hand."""
import fnmatch
import glob
import gzip
import os
import re
import shutil
import subprocess
import sys
import tempfile
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
GODOT = os.path.abspath(sys.argv[1])
OUT = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, "..", "export", "poki_small"))
W = os.path.join(tempfile.mkdtemp(), "game")
LATER = """art/gappi/gapster*,
art/gappi/gaplord/*,
art/gappi/gold/*,
art/gappi/pink/*,
art/gappi/lilac/*,
art/gappi/cream/*,
art/gappi/peach/*,
art/forms/*,
art/badges/*,
sound/music/*,
sound/sfx/badge_*,
art/world/fx_celebrate*,
art/world/fx_magic*,
art/world/fx_comet*,
art/world/fx_meteor*,
art/world/pillar_fire_chain*,
art/world/pillar_lava_dark*,
art/world/pillar_brick_lava*,
art/world/pillar_wood_gold*,
art/world/orb_*,
art/ui/dizzy_*,
art/ui/stand_gold*,
art/ui/stand_pink*,
art/ui/stand_lilac*,
art/ui/stand_cream*,
art/ui/stand_peach*,
art/ui/replay_card*,
art/ui/logo.png,
art/ui/btn_play.png,
art/ui/line_*,
art/world/hurdle_black*,
art/world/sea.png,
art/ui/btn_play_orb*,
art/world/ground_calm_*,
art/ui/bg_home_blur*"""
later = [x.strip() for x in LATER.replace("\n", "").split(",")]
p = lambda *a: os.path.join(W, *a)


def godot(*a):
    r = subprocess.run([GODOT, "--headless", "--path", W, *a], capture_output=True, text=True)
    bad = [x for x in (r.stdout + r.stderr).split("\n") if "SCRIPT ERROR" in x or "Parse Error" in x]
    if bad:
        sys.exit("\n".join(bad[:5]))


shutil.copytree(os.path.join(HERE, "..", "game"), W)
subprocess.run(["patch", "-p1", "-d", W, "-i", os.path.join(HERE, "small_web.patch")], check=True, stdout=subprocess.DEVNULL)
# never seen on the web: the extra-sharp set, packs, the Android add-ons, the share-video card, hidden or unused pictures
for g in ["art/world/hd", "art/ui/packs", "addons", "web", ".godot/imported", ".godot/exported"]:
    shutil.rmtree(p(g), ignore_errors=True)
for g in ["art/ui/share_card.png*", "fonts/cinzel*", "fonts/montserrat*", "sound/music/madness*", "art/forms/*_side_*", "art/forms/*_back*", "art/forms/*ruby*", "art/forms/*emerald*",
          "art/forms/*sapphire*", "art/world/ground_*_grass.png*", "art/ui/btn_blue*", "art/ui/btn_dark*", "art/ui/icon_shop*", "art/ui/icon_skins*", "art/ui/icon_trophy*", "art/ui/icon_plain*", "art/ui/icon_settings*"]:
    for f in glob.glob(p(g)):
        os.remove(f)
for f in glob.glob(p("sound/music/*.ogg")):              # songs: 3.3 MB -> 1 MB each (Madness = song 1, faster)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f, "-c:a", "libvorbis", "-q:a", "0", "-ar", "44100", f + ".tmp.ogg"], check=True)
    os.replace(f + ".tmp.ogg", f)
Image.open(p("icon.png")).convert("RGBA").resize((128, 128), Image.LANCZOS).save(p("icon.png"), optimize=True)
for f in glob.glob(p("art/**/*.import"), recursive=True):
    s = open(f).read()
    s = re.sub(r"compress/mode=\d", "compress/mode=1", s)
    s = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=" + ("0.55" if "fx_celebrate" in f else "0.75"), s)
    open(f, "w").write(s)
s = open(p("project.godot")).read()
open(p("project.godot"), "w").write(re.sub(r"\[editor_plugins\]\n\nenabled=.*\n", "", s))
# two exports: the first part without `later`, the second part with only that
files = [os.path.relpath(f, W) for f in glob.glob(p("art/**/*.*"), recursive=True) + glob.glob(p("sound/**/*.wav"), recursive=True) if not f.endswith(".import")]
core = [f for f in files if not any(fnmatch.fnmatch(f, x) for x in later)]
cfg = [x for x in re.split(r"(?m)^(?=\[preset\.\d+\]\s*$)", open(p("export_presets.cfg")).read()) if 'name="Web Poki"' in x][0]


def preset(i, name, skip):
    q = re.sub(r"\[preset\.\d+", "[preset.%d" % i, cfg).replace('name="Web Poki"', 'name="%s"' % name)
    q = re.sub(r'exclude_filter=""', lambda m: 'exclude_filter="%s"' % ", ".join(skip), q, count=1)
    return q.replace('custom_template/release=""', 'custom_template/release="%s"' % os.path.join(HERE, "godot_small_engine.zip")).rstrip() + "\n\n"


open(p("export_presets.cfg"), "w").write(preset(0, "First", later) + preset(1, "More", ["scripts/*", "scenes/*", "sections/*", "shaders/*", "fonts/*", "icon.png"] + core))
godot("--import")
shutil.rmtree(OUT, ignore_errors=True)
os.makedirs(OUT)
godot("--export-release", "First", os.path.join(OUT, "index.html"))
godot("--export-pack", "More", os.path.join(OUT, "more.pck"))
size = {f: len(gzip.compress(open(os.path.join(OUT, f), "rb").read(), 9)) / 1e6 for f in os.listdir(OUT)}
print("start download %.2f MB, second part %.1f MB (gzip) -> %s" % (sum(v for k, v in size.items() if k != "more.pck"), size["more.pck"], OUT))
shutil.rmtree(os.path.dirname(W), ignore_errors=True)
