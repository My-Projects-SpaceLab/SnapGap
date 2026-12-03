# Game-over lines and start hints (plan, not built yet)

Goal: one short line on the game-over card that matches what **really** happened in that run.
The player should think "WHAT? I'll show you." Nothing random, no fake claims.

## What the game already knows (real data, no server)
| Data | Already in the game |
|---|---|
| Distance this run, best distance, last 20 runs | yes (run_m, best_m; keep a short list of recent runs) |
| How you died: crushed, too late, head hit, tripped, glass, stuck, fell, splash | yes (death reason) |
| Where you died: the section, and how many times you died there | yes (section_deaths) |
| Perfects this run, best Perfect chain | yes |
| New land reached this run (frost, purple, tile, sea, master) | yes (land at distance) |
| Day streak, games today | yes |
| Hole timing: how late or early (seconds) | yes (the hole timer) |
| A friend's score | **no.** Only with CrazyGames invite links or a leaderboard (v2). Friend lines stay off until then. |

## Rules
1. Check the situations **from the top of the list down**; the first one that is true picks the group.
2. Inside a group, pick a line not shown in the **last 10 games**.
3. **Mocking or funny lines at most once every 3 games.** Respect and shock lines only when earned. They are rare by nature.
4. Numbers in a line are always the real numbers.
5. **Brutal from the very first game** (owner). Kind or respect lines only when earned: a new best, a badge, a big Perfect chain.
6. Style: red for anger or revenge, gold for respect, white for rush or pressure. Big, one line, top of the card.

## Situations (priority order)
| # | Situation (real check) | Mood | Lines (examples, more can be added) |
|---|---|---|---|
| 1 | **New best by 25%+** (run_m ≥ old best × 1.25, old best ≥ 300 m) | Shocked | "YOU'RE NOT NORMAL." · "Who are you?! +{gain} m." |
| 2 | **New best** | Respect | "YOUR OLD RECORD WAS WEAK." · "New best: {m} m. Again?" · "Your old self just got destroyed." |
| 3 | **Missed best by 1–5%** (or under 60 m) | Rush | "{gap} m. That's all you needed." · "You let your record escape." · "ONE move away." |
| 4 | **Same section killed you 3+ times in a row** | Revenge | "Not this one again." · "It got you {n} times. Make it pay." · "That wall is starting to own you." |
| 5 | **Died before the next land by under 100 m** | Pressure | "{gap} m from the sea. So close." · "The purple world was RIGHT there." |
| 6 | **Long run lost** (≥ 2× your recent average, not a best) | Pressure | "All that distance. Gone." · "You will think about this run." |
| 7 | **Hole a hair late** (crushed, under 0.08 s late) | Anger | "{t} s late. The wall was faster." · "You blinked. It didn't." |
| 8 | **Tripped on a simple hurdle** | Funny | "The hurdle wasn't even trying." · "Gravity sends its regards." |
| 9 | **Died very early** (under 120 m, not in the first 3 games) | Mocking | "That was your warm-up, right?" · "We don't talk about this run." |
| 10 | **Many short runs in a row** (3+ under 200 m) | Challenge | "Prove the last three were a fluke." · "One clean run. I dare you." |
| 11 | **Great skill moment this run** (Perfect chain ≥ 8) | Respect (rare) | "{n} Perfects in a row. That's rare." · "Frame-perfect. Inhuman." |
| 12 | **Normal run** | General | "Is this really where you stop?" · "Your next run could be the one." · "Come back with a better number." |
| (v2) | Friend beat you / you nearly beat a friend | Ego | "{name} is {gap} m ahead." · "Your crown has been stolen." (only with real friend data) |

From your list, the lines that claim things we can't prove are **left out**: "Your friend survived that", "Somebody just beat your score", "Your competition isn't sleeping". They come back in v2, only when there's real friend or leaderboard data.

## Start hints (bottom of the screen, 4 seconds, at the start of a run)
Only a **useful** tip, chosen from what went wrong lately. Not random. Only in the first ~30 games, then rarely.
| Real check (last 5 deaths) | Hint |
|---|---|
| Crushed / too late 3+ times | "Throw the hole a little earlier." |
| Head hit 2+ times | "Holding jump goes higher. Tap = small hop." |
| Glass deaths | "Glass never closes. Just throw." |
| Wood stuck | "Wood is thick: throw early, run through fast." |
| Red wall crushed | "Red walls snap fast: throw late." |
| Fell into gaps | "Hold jump for the long gaps." |
| Never used a power-up | "Power-ups glow on the track. Grab them." |
| Close to a new land | "The sea starts at 5,000 m." |

## Also noted (to do)
- The game-over picture of Gappi should use the skin you're wearing.

## Card styles (owner's 3 designs, chosen by mood)
| Box | Used for |
|---|---|
| Gold ribbon banner (top) | Respect / shocked: new best, big Perfect chain, badge |
| Ornate plate with a warning sign (top) | Anger / revenge / pressure: same wall again, hair late, long run lost |
| Speech bubble from Gappi (under the numbers) | Funny / mocking / rush: early death, tripped, near best |

The owner will send each box as a separate picture; the text is fitted to the box (the font shrinks for long lines).

## How many lines
- About 95 lines from the owner's list, sorted into the 12 situations (friend lines wait for v2), plus 2–4 of our own per situation.
- 8 start hints now (more can be added; each tied to a real reason).
