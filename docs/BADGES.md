# Badges v2 (D132, owner approved 2026-12-09)

The code is in `game/scripts/progress.gd` (`BADGES`). Pictures are in `game/art/badges/`.

## Rules
- 5 categories (Trophies tabs): Journey, Skill, Explorer, Collector, Secret.
- Each badge level has a tier: common (100 coins), rare (200), epic (400), legendary (600), funny (0).
- Each tier has its own sound: `game/sound/sfx/badge_common / badge_rare / badge_epic / badge_legend / badge_funny.wav`.
- Max 1 badge popup per game (the rarest first). The others wait for the next games.
- Two levels of the same badge at once: only the higher one pops up (both are paid).
- Easy first steps (owner, D133): Starpath 500 m, Snap Chain 10, Pocket 150 coins, Whisker 3 CLOSE!.
- Overdrive: 20 Perfects at x5. Greed Master: 25 / 100 arcs.
- "Quiet" badges never pop up. They pay coins and wait in Trophies.
- An old save: what you already reached counts, with no popups and no coins (one time).

## Borrowed pictures (until the owner makes new ones)
| Badge | Pictures |
|---|---|
| Gold Snapper | perfect_1, perfect_4, treasury_5 |
| Gauntlet Survivor | gapwalker_8, starpath_6, starpath_3 |
| Madness | whisker_2, whisker_4, whisker_x500 |
| Overdrive | snapchain_0 |
| Clean Hands | perfect_3 |
| Greed Master | treasury_1, treasury_x1500 |

To use a new picture: put it in `game/art/badges/` and change the name in that badge's `"art"` list.

## Spare (kept, not used now)
- Badge: Welcome to the Snap (in `SPARE_BADGES`, progress.gd). Move it back into `BADGES` to use it again.
- Pictures not used by any badge: the `SPARE_ART` list in progress.gd. All files stay in the folder.
