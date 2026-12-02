# Ads setup (SnapGap)

The game has ONE ad system: `game/scripts/ads.gd`. Change `MODE` at the top of that file:

| MODE | What happens | When |
|---|---|---|
| `dev` | A fake "TEST AD" screen inside the game (countdown, then tap to close). No internet, no account. | Testing the flow anywhere |
| `test` (set now) | Phone with the AdMob plugin: Google's real TEST ads. PC: the fake ad. Safe: no money, no ban risk. | Now, until release |
| `live` | Your real ad IDs. Never tap your own live ads (Google can ban the account). | Only in the released game |

## Where ads appear
- **Game over, 1st crash:** Extra Life (1 ad) and x2 Coins (1 ad), side by side. Taking x2 Coins ends the run's offers.
- **2nd crash:** Extra Life +50 coins (2 ads). **3rd crash:** Extra Life +100 coins (2 ads), the last one. The numbers are in `tuning.gd` (`EXTRA_LIVES`).
- **Home screen:** "+50 coins" for an ad, under the crystals, 5 a day (`HOME_AD_COINS`, `HOME_AD_PER_DAY`).
- **Between runs** (interstitial): on the 4th game, only if no ad at all (rewarded or not) was watched in the last 3 games, and never in the player's first 4 games. It shows when a game starts (Play Again or Play). "No Ads" (to buy) turns these off; rewarded ads stay because they are the player's choice.

## What you need to do (owner)

### Android / iPhone: Google AdMob
1. Create an AdMob account (admob.google.com). Add the app (Android and iOS separately).
2. Create two ad units for each: **Rewarded** and **Interstitial**. Copy their IDs into `LIVE_IDS` in `ads.gd`.
3. In Godot: AssetLib tab, search **AdMob** by **Poing Studios**, Download, Install. Then Project, Project Settings, Plugins: enable it. Then Project, Tools, AdMob Manager, Android (and iOS), Download & Install. Put your **App ID** (`ca-app-pub-...~...`) in the plugin's settings (Android export).
   `ads.gd` already has the calls for this plugin (load, show, reward, consent). They are found by name, so the game still runs without the plugin (fake ad).
4. Test on a phone with `MODE = "test"`: you should see Google's "Test Ad" banners. Then fill `LIVE_IDS`, set `MODE = "live"`, and release.
5. Privacy: the consent form (EU / UK) is asked for at start (`_ask_consent`). Make the message in AdMob: Privacy & messaging, GDPR.
6. Later (more money): turn on **mediation** in AdMob: every ad request asks many networks and shows the best-paying one.

### Web: CrazyGames / Poki (D111)
Two web export presets are ready in `game/export_presets.cfg`: **Web CrazyGames** and **Web Poki**.
Each one puts that portal's SDK and a small helper (`game/web/*_head.html`) into the web page. The game
finds the helper by itself and follows the portal's rules:
- loading done, gameplay start / stop (playing vs pause, game over, menus),
- sound muted while an ad plays,
- rewarded ads (Extra Life, x2 Coins, +50) through the portal,
- a between-games ad is *asked for* at every new game; the portal decides if one shows (they limit it
  themselves; our own 4th-game rule is for the phone only).
On any other web page (itch.io, your own site) there are no portal ads: the fake ad shows.
If you change a `*_head.html` file, run `python3 tools/make_web_presets.py`.

**Export (owner, in Godot):** Editor, Manage Export Templates, Download (once). Then Project, Export,
choose **Web CrazyGames** (or **Web Poki**), Export Project. Keep "Thread Support" off: the
portals need that. Zip *everything inside* the `export/crazygames` (or `export/poki`) folder (not
the folder itself) and upload the zip.

**CrazyGames:** sign up at developer.crazygames.com, Submit game, upload the zip. Their page has a
preview where you see their test ads. They ask for cover pictures (landscape 1920x1080, portrait
800x1200, square 800x800) and a short gameplay video helps.
**Poki:** apply at developers.poki.com (they choose games). Test locally with their **Poki Inspector**
(inspector.poki.dev): drop the zip in and it checks the SDK events. Read their contract: they may
ask for web exclusivity (then the game is not also on CrazyGames).

### Steam / PC
- No ads (people buy the game, or extras).

## Your real IDs (Android, in `ads.gd` LIVE_IDS)
- App ID: `ca-app-pub-1522963200705787~9083529858` (goes in the AdMob plugin's Android settings)
- Rewarded: `ca-app-pub-1522963200705787/2814469123`
- Interstitial: `ca-app-pub-1522963200705787/8210266032`
- `MODE` stays `"test"` until release; then set it to `"live"`.

## Google's test IDs (already in `ads.gd`, public, safe)
- Android rewarded `ca-app-pub-3940256099942544/5224354917`, interstitial `ca-app-pub-3940256099942544/1033173712`
- iOS rewarded `ca-app-pub-3940256099942544/1712485313`, interstitial `ca-app-pub-3940256099942544/4411468910`
