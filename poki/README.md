# Small web version (for Poki, also good for CrazyGames)
Start download ~8 MB (6.9 MB with brotli) instead of 56 MB; ~15 MB more comes while the player already plays. The normal game (`game/`) is not touched.

- `make_small.py`: makes it from `game/` in about 30 s: `python3 poki/make_small.py PATH_TO_GODOT [OUT_FOLDER]`
- `small_web.patch`: the few script lines that differ (loading the second part; Madness = song 1 played faster).
- `godot_small_engine.zip`: Godot 4.7.2 for the web without what SnapGap does not use (20 MB instead of 39.5). Made in ~9 minutes with emsdk 4.0.11:

```
scons platform=web target=template_release threads=no production=yes optimize=size lto=full debug_symbols=no deprecated=no vulkan=no use_volk=no d3d12=no openxr=no \
  brotli=no accesskit=no disable_3d=yes disable_physics_2d=yes disable_navigation_2d=yes disable_xr=yes disable_advanced_gui=yes disable_overrides=yes disable_path_overrides=yes \
  minizip=no modules_enabled_by_default=no module_gdscript_enabled=yes module_freetype_enabled=yes module_text_server_fb_enabled=yes module_ogg_enabled=yes \
  module_vorbis_enabled=yes module_webp_enabled=yes
```
A new Godot version needs a new small engine. No zip reader, video, 3D, physics or big text widgets in it: the game must not start to use those.

Still to do before it goes to Poki: hide the packs and "+" buttons, no links out (Share, privacy, terms), never 2 ads for one Extra Life, gameplayStart at the first touch, test in Poki Inspector.
