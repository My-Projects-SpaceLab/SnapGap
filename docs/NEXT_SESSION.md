# Start here (new chat)

## Owner rules (always)
- Simple, short English (the owner's English is not native). Explain step by step and wait for "done".
- Change only what the owner asks; for anything else, ask first. Never remove things without asking.
- Never name other games.
- Commit as `Yugen <yugen@users.noreply.github.com>` (`git -c user.name=Yugen -c user.email=yugen@users.noreply.github.com commit`), with no AI names or co-author lines. Push to branch `claude/relaxed-cannon-r5jwe3`.
- Art: zoom in and check (sharp, clean, HD); never disturb other pictures.
- After pushing, give the owner the Windows commands: close Godot, then `git stash`, `git fetch origin claude/relaxed-cannon-r5jwe3`, `git reset --hard origin/claude/relaxed-cannon-r5jwe3`, `git log --oneline -1`.

## Read first
1. `docs/design/FEEL_REVIEW.md`: why the game isn't gripping yet (5-reviewer panel) and the ranked plan. **This is the current focus.**
2. `docs/TODO.md`: everything open (v1 / v2).
3. `docs/DECISIONS.md`: the last decisions are D120–D131 (store art, website, Android, ads, purchases, crystals, share).
4. `docs/design/GAME_OVER_LINES.md`: the planned brutal game-over lines (the box art is in `game/art/ui/line_*.png`).
5. `docs/ADS_SETUP.md`: ads (MODE is "test"; switch to "live" before the public release).

## Where things stand (2026-12-04)
- CrazyGames rejected the game ("overall quality"). Branch `crazygames-v1` = the uploaded web build.
- Google Play: internal test version 1 is live; version 2 (purchases, fixes) is ready to export (the owner installs the "Godot Google Play Billing" plugin first).
- Next work: FEEL_REVIEW steps 1 (difficulty curve), 2 (instant retry) and 6 (power-ups with risk), tested on PC and phone.
