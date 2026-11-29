# Progress log

Update at the end of every work session. Newest session on top.

## Session 1 — 2026-11-29

**Done**
- Repo set up: GDD, research notes and the 2D sample copied in (see `docs/FILE_INDEX.md`).
- Built `tools/chain_check.py`: computes every speed-linked number and checks the safety rules.
- Reviewed the sample against the GDD (`docs/analysis/sample_review.md`).
- Logged decisions D01–D06 (`docs/DECISIONS.md`), including the two touch-control modes.

**Analysed**
- Timing chain: 0.40 s safety rule holds, but only by 5 ms at top speed for wood and red brick.
- The 0.25 s snap shrink must be visual only, or Perfect throws become deadly from ~1,600 m.
- Wood and red brick punish the exact same throw time (identical latest-safe values).
- Speed curve: 400 m at 58 s, 800 m at 106 s, 1,600 m at 189 s (fits the GDD's target death times).
- Research file (Subway / Temple Run / Cat Runner): useful shapes — milestone difficulty table, weighted chunk schedule with minimum repeat distance, faster re-acceleration after revive. Study only.

**Fixing / in progress**
- Nothing in code yet.

**Not done yet**
- Godot project (needs the laptop for running; code can be written here).
- Chunks, zones, art, sound, social, ads.

**Errors and how they were handled**
- Godot is not installed in the cloud session → do math and code here, run on the laptop (D05).

**Open questions for the owner**
1. Timing windows: keep steps at 400/1200/2400 m, or make them smooth with speed?
2. Wood vs red brick: same punish time on purpose?
3. Mode B buttons: fixed or movable/resizable? Dead zone in the middle for Mode A?
4. More runner analyses (speed, spacing) are welcome; add them to `docs/research/`.

**Next**
1. Answer the open questions above.
2. Week 1 of the build order: Godot project skeleton, runner + jump physics from the chain config, magic hole (target, open, snap, crush), brick and glass, both control modes.
3. Put the chain constants into one Godot config resource, mirrored by `tools/chain_check.py`.
