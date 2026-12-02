# Ads setup (SnapGap)

The game has ONE ad system: `game/scripts/ads.gd`. Change `MODE` at the top of that file:

| MODE | What happens | When |
|---|---|---|
| `dev` | A fake "TEST AD" screen inside the game (countdown, then tap to close). No internet, no account. | Now, testing on the PC |
| `test` | The real ad networks with their official TEST ads. Safe: no money, no ban risk. | Testing on a phone / web page |
| `live` | Your real ad IDs. Never tap your own live ads (Google can ban the account). | Only in the released game |

## Where ads appear
- **Extra Life** (game over, rewarded): watch an ad, the run goes on from where you crashed (once per run).
- **x2 Coins** (game over, rewarded): watch an ad, this run's coins count twice (once per run).
- **Between runs** (interstitial): never in the first 4 runs, then at most once every 4 crashes, shown when you press Play Again. "Remove ads" (to buy later) turns these off.

## What you need to do (owner)

### Android / iPhone: Google AdMob
1. Create an AdMob account (admob.google.com). Add the app (Android and iOS separately).
2. Create two ad units for each: **Rewarded** and **Interstitial**. Copy their IDs into `LIVE_IDS` in `ads.gd`.
3. Install the AdMob plugin for Godot 4 in the project (from the Godot Asset Library: search "AdMob"), and enable it for the Android / iOS export. Tell Claude which plugin and version: the plugin calls in `ads.gd` (`_admob`) are then written for it and tested on a phone. Until then the phone build shows the fake ad.
4. Later (more money): turn on **mediation** in AdMob (or use AppLovin MAX): every ad request asks many networks and shows the best-paying one.
5. Privacy: AdMob's consent form (GDPR / EU users) must be shown on first start. Claude adds it with the plugin.

### Web: CrazyGames / Poki
- Make an account on the portal, upload the web build. Their SDK script is added to the page; `ads.gd` finds it by itself and uses it.

### Steam / PC
- No ads (people buy the game, or extras).

## Google's test IDs (already in `ads.gd`, public, safe)
- Android rewarded `ca-app-pub-3940256099942544/5224354917`, interstitial `ca-app-pub-3940256099942544/1033173712`
- iOS rewarded `ca-app-pub-3940256099942544/1712485313`, interstitial `ca-app-pub-3940256099942544/4411468910`
