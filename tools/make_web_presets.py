"""D111: put the two web export presets ("Web CrazyGames", "Web Poki") into game/export_presets.cfg.
Their page header (html/head_include) comes from game/web/*_head.html. Other presets (Android ...)
are kept as they are. Run again after changing a *_head.html file:  python3 tools/make_web_presets.py"""
import os, re

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "..", "game")
CFG = os.path.join(GAME, "export_presets.cfg")
PRESETS = [("Web CrazyGames", "crazygames"), ("Web Poki", "poki"), ("Web itch", "itch")]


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
exclude_filter=""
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
# D124: the Android preset (Google Play). Added once; if it is already there (maybe changed in
# Godot), it is kept as it is. Passwords and the release key path are NOT here: Godot keeps them in
# .godot/export_credentials.cfg on the owner's PC.
if not any('platform="Android"' in p for p in out):
    i = len(out)
    out.append(f"""[preset.{i}]

name="Android"
platform="Android"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="sound_lab/*, web/*"
export_path="../export/android/SnapGap.aab"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.{i}.options]

custom_template/debug=""
custom_template/release=""
gradle_build/use_gradle_build=true
gradle_build/export_format=1
gradle_build/min_sdk=""
gradle_build/target_sdk=""
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=2
version/name="1.0.0"
package/unique_name="com.varala07studios.snapgap"
package/name="SnapGap"
package/signed=true
package/show_in_android_tv=false
screen/immersive_mode=true
permissions/internet=true
permissions/access_network_state=true""")
open(CFG, "w").write("\n\n".join(out) + "\n")
print("export presets:", len(out))
