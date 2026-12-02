"""D111: put the two web export presets ("Web CrazyGames", "Web Poki") into game/export_presets.cfg.
Their page header (html/head_include) comes from game/web/*_head.html. Other presets (Android ...)
are kept as they are. Run again after changing a *_head.html file:  python3 tools/make_web_presets.py"""
import os, re

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "..", "game")
CFG = os.path.join(GAME, "export_presets.cfg")
PRESETS = [("Web CrazyGames", "crazygames"), ("Web Poki", "poki")]


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def block(i, name, key):
    head = open(os.path.join(GAME, "web", key + "_head.html")).read().strip()
    return f"""[preset.{i}]

name={q(name)}
platform="Web"
runnable=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="sound_lab/*"
export_path={q("../export/" + key + "/index.html")}
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.{i}.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=true
html/custom_html_shell=""
html/head_include={q(head)}
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
"""


text = open(CFG).read() if os.path.exists(CFG) else ""
# split into presets: each starts at [preset.N] and runs until the next [preset.M] (M != N)
parts = re.split(r"(?m)^(?=\[preset\.\d+\]\s*$)", text)
keep = []
for p in parts:
    m = re.search(r'(?m)^name="([^"]*)"', p)
    if p.strip() and not (m and m.group(1) in [n for n, _ in PRESETS]):
        keep.append(p.strip())
out = []
for i, p in enumerate(keep):           # renumber the kept presets 0..n-1
    out.append(re.sub(r"\[preset\.\d+(\.options)?\]", lambda mm: f"[preset.{i}{mm.group(1) or ''}]", p))
for name, key in PRESETS:
    out.append(block(len(out), name, key).strip())
open(CFG, "w").write("\n\n".join(out) + "\n")
print("export presets:", len(out))
