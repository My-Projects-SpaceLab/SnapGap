# To do / remind the owner

## START HERE FIRST: handoff, 2026-12-25 (end of chat D161-D172). Newer than everything below.
Branch: `claude/stoic-faraday-88w6qu`. Commit name and rules: next section. Details of every step: `docs/DECISIONS.md` D161-D172.

**How the owner wants it (learned in this chat):**
- Short, simple English. Do exactly what is asked, nothing extra, no extra polishing. Preview first, then put it in after a yes.
- When unsure what is meant, ask ONE short question with a picture; do not make many versions.
- Do not touch the wall foot / planting, Gapster's holes, or the small holes: they are OK now.

**In the game and OK with the owner:** Gappi: soft ring hole on small walls; wide wall = two holes joined by plain black space.
Gapster / Gaplord: snapped hole, straight bottom (air holes too). No grass strip on pillar bases. Sharp ground (calm ground is off).
Ground line fixed on screen while zooming. Power-ups never at a wall. New clear glass wall. Soft song change. Replay plays its own
sounds and song.

**SOUNDS: DONE (D177, owner's final pick, in the game):** Gappi's hit, dizzy, fall + the better badge sounds. All other sounds and the song
change stay old. Do not make new sounds unless the owner asks. Everything not used is in `archive/sounds/` (D178).
- [x] Perfect + New Best crackle: fixed (D181).

**WEB SOUND: fixed (D182), owner checks on itch (laptop + phone browser): sound there? stutter?**
**Owner's picks done (D181):** camera even, view width unchanged, gold ring only at 10 / 30 Perfects + new best.
**Speed / blur, answered:** the pictures are sharp; the blur is walls moving ~25 px a frame on a 60 Hz screen. Top speed is 16 m/s
(15 at 3,000 m). The background stays slow (the owner slowed it on purpose).

**Next work:** owner tests the share video on the phone (D179); more glass looks
(must look clearly different); then "BEFORE LIVE" below.

## START HERE (new chat, 2026-12-17; updated end of chat D149)
**How we work (owner rules):** simple short English. Change only what is asked; ask first when unsure.
Never remove things without asking; keep originals (make new files). Check every change with screenshots
(zoom in), no blind coding. Commit as Yugen
(`git -c user.name=varalaakshay-arch -c user.email=274014343+varalaakshay-arch@users.noreply.github.com commit` (owner, 2026-12-25; before: Yugen)), no AI names, push to
the branch the owner names (D149 chat: `claude/stoic-faraday-88w6qu`), then give the 4 Windows update commands (each in its own block):
`git stash` / `git fetch origin BRANCH` / `git reset --hard origin/BRANCH` / `git log --oneline -1`.
Lines never insult who someone is, never name a specific obstacle, never claim what the game cannot prove.
Gappi stays where he is on home. Last commit of the old chat: `456b0d6`.
Godot runs in the cloud now: download `Godot_v4.7.2-stable_linux.x86_64.zip` from github.com/godotengine/godot-builds
releases, then `xvfb-run -a godot --path game --resolution 1280x720 -- --shots=DIR ...` for real screenshots.

**Test tools:** `--uitest` (27 checks, with a fresh save), `--musictest`, `--shots=DIR` with `--shot-state=...`, `--start-m=`,
`--skill=0..5` (bot skill), `--orb=NAME --orb-now` (start with an orb effect), `--replaytest` (pictures of the replay),
`--set=best_m=...`, `--section=NAME` (one section), `--revive` (extra life at the first crash), `--line-id=`.
After adding new pictures/sounds run `godot --headless --path game --import` (or open the editor).
Editor keys: F3 dev numbers, Z next land, 0-9 stages, B autopilot, N skill, I music fresh/continue.
Save file: `%APPDATA%\Godot\app_userdata\SnapGap\snapgap.cfg` (deleting it resets everything).

**Done in the last chat (D142-D148):** Star Rail home + all pages, daily calendar, music (4 tracks,
fresh start each run), shield sounds, taunt sting + haptic + safe Gemini lines, no square pixels,
walls/steps planted in the ground, glass 90%, sharp small pictures (Lanczos mipmaps), bigger icons,
evolution bar, trophy text fits, packs only via Google Play in real builds, celebration ring (owner's
sparkle video), new crystal crown on all Gappi skins, clean sea, red best line on the far ground edge,
extra life on a safe platform + 4 s shield, tips 2 s in a glass pill, speed 7 -> 8 -> curve, shorter
tutorial gaps and rewind.

**Done in the D149 chat:** tips only before the first obstacle (first obstacle after ~4 s), one centre text at
a time, premium NEXT pill + news bar, MADNESS Mystery Orb (from 1,000 m, 7 effects + Mirror spare), smooth
movement (no stutter), walls side by side (snap, snap), SO CLOSE replay + replay button. See D149.

## BEFORE LIVE: the work, in order (D161, 2026-12-19). Older lists below are history.

**New (D163, 2026-12-25):**
- [x] D163: new sounds: done (D177). Calm ground: off (D164).
- [ ] **Share video (D179, new card D180): built, tested on the PC; owner tests on the phone:** export as always, install, crash, press Share, send to WhatsApp and
  Instagram. Check: how long "Making your video" takes, picture, sound, text with the link. The link opens only when the game is live on Play.
- [ ] Share video on the web (itch; check what CrazyGames / Poki allow) and iPhone (with the iPhone build).
- [ ] 120 Hz on phones that have it (needs the owner's phone to test).

1. [ ] **Sound pass:** every sound checked, balanced with the music.
2. [ ] **Gaplord 2 jump pictures** (owner makes: going up + coming down; Gappi's as the guide in
   `docs/art_refs/gaplord/gappi_jumps_for_gaplord.png`), then I cut them in (`tools/make_gaplord_frames.py`,
   then `tools/hd_upscale.py` for 4K). Now his normal jump uses his long-leap picture.
3. [x] (D181: ring only at 10 / 30 / new best; copies off) **Perfect trail:** keep it off for release, or on? (now off; F3 dev mode shows it; `COMBO_TRAIL` in tuning.gd)
4. [x] (D181) **Clean-up:** zip / move the files listed in `docs/CLEANUP_NOTES.md` ("D161 additions"); add `sound_lab/*`
   to the web exports' exclude filter.
5. [ ] (D181 / D182: builds, plays, sound fixed; owner to hear it in a real browser) **Web build check** (CrazyGames + Poki exports), on a phone browser too.
6. [ ] **Store screenshots** (5-6 clean ones) + a 15-30 s gameplay video.
7. [ ] **CrazyGames:** not active: v1 rejected ("overall quality"; owner: 3 rejections in all). Non-established developer: no new submissions 21 Dec - 10 Jan; 3 rejections in a row = also 14 days
   from the third review. Improve with the closed test feedback first, then submit once.
8. [x] **itch.io:** public (owner). [ ] New zip without the Y / F11 keys (the uploaded one is from D185). [ ] Poki wants the web only for itself: ask Poki, or hide the itch page before Poki goes live.
9. [ ] **Poki:** signed up, waiting for their answer; nothing uploaded. To do first: hide packs + "+" buttons, no links out, Extra Life = 1 ad, start signal at the first touch; owner picks: only Poki's ads, or none. The small version is ready to finish (`poki/README.md`, D187: 8 MB start).
10. [ ] **Google Play:** closed test uploaded (owner). Now: 12 testers for 14 days without a break, collect feedback, then Production.
11. [ ] **AdMob:** `MODE` to "live", GDPR + US-states messages, app-ads.txt, link the app once it is on Play.

**Owner reminders (owner plays and checks, not work items):** every skin perk (wear each skin, play a run;
Peach Combo Protector + Cream Coin Rush were only checked in the code); Gaplord (pictures, Royal Shield, feel next
to Gappi); HD Gapster + Gaplord in the run; music fades, speed, Mystery Orb, SO CLOSE replay, pause (notification
bar / home / recent apps), smooth movement (F3 fps), screen control. On PC, phone and web.

**Done in D161 (owner yes):** HD in the game (Gapster 2K all colours, Gaplord 4K), Gapster white-spot fix, test
Gapster v2 deleted (sources kept in `art_source/gapster_hd_v2/`), Gold = 1.5x coins + Magnet at start (no big coin),
new perk names + lines (owner words), edge sections (D155), chunks s300-s317 all kept.

**After live (not needed for launch):** Gaplord skins (Ruby / Emerald / Sapphire, hidden now), Madness world after
~4 km, Madness tab in Trophies, double snap, camera look-ahead, share card + video card, challenge-a-friend link,
leaderboard + cloud save, hole magic effect, NEWS text each update, "Delete my data" page, more portals, iPhone.

### 0. Owner tests (D161)
- Skin perks: wear each skin and play (store card shows the perk lines first). Gold: are the gold coin + trail OK?
- Gaplord: his own pictures in the run (run, jump, landing, take-off, fly out, hit, stuck, splash, dizzy, win).
  Royal Shield bigger and brighter. Play him next to Gappi: feel the same or better?
- HD: owner said yes: in the game (D161).

### 0. Owner tests (D160)
- Music: every change is a slow 3.5 s fade (song to song in a run, Play again, Home, back to song 1).
  Song 1 just goes on looping between runs (no restart each Play again). Dev key I: old restart mode.
- Speed: 12 at 450 m, 13 at 800, 14 at 1,500, 15 at 3,000, 16 at 5,000. Bot runs done (D160): all levels go further.
- New HD Gapster set: owner says the old one is better: dropped. Still in the game for now as a test
  (`game/art/gappi/gapster_v2/`, dev key V). Owner: delete it, or keep? (ask before deleting)
- Old Gapster white spots: fixed one area at a time per picture (`tools/fur_fix_areas.json`), natural, no sharpening.
  Owner: no blush on cheeks (plain fur). All 16 pictures done, every colour: `docs/art_refs/gapster/white_fix_run.png`,
  `white_fix_other.png`, `white_fix_zoom_*.png`. White cut marks filled (run_8 arm, jump_1 head, win ear).
  Build into the game after owner OK (keep the originals).
  (The first try `old_colour_fix_*` is not used: specks + tinted galaxy at 4x zoom.)
- Gapster HD for 2K / 4K: the old pictures are small (about 160 px tall). Ways: (a) an AI upscaler x2/x4
  on the owner's PC (keeps the same art, crown, pixels), (b) the owner makes each old pose again big,
  (c) leave it (phones look good). Owner to pick.

### 0. Owner tests (D159)
- Perfect: no copies behind Gappi; small sparkle + short gold orbit only at 10 Perfects in a row. Keep the trail off for release? (dev F3 shows it)
- Land change at 1,800 / 3,600 / 5,000 m: the music changes right there. (Play again / Home fade: changed in D160)
- [x] Speed curve: owner picked (D160).
- Next: Gapster + Gaplord pictures (owner art) and Gaplord's power advantage.

### 0. Owner tests (D154)
- Late walls (1,500 m+): still quick, but never impossible?
- The sea (5,000 m, editor key Z 4 times): the path at land height, high above the water. Good?
- Pass 1,500 m once: the surprise card + the gold cells in the Store. Statements OK?

### 0. Owner tests (D153)
- Pull the notification bar / open recent apps while playing: pauses at once?
- Screen control: no buttons in play. Settings > Controls > Two buttons: the buttons come back (and "Buttons" row).
- Snap-Snap: the small gap between the two walls shows? Purple land: few vine walls?
- Editor: Z = next land (frost, purple 1,800, tile 3,600, sea, loop).
- Decide: the "edge" sections s200-s215 end most good runs (bot test in D153). Make them rarer / softer?
- Later: a new better Mystery Orb effect in place of Upside Down / Mirror Run.

### 0. Owner tests (D152)
- Play on the phone and the PC (full screen): walls, coins, hurdles, power-ups, orbs sharp at every speed?
- Wood wall = the flower-vine pillar. Fewer glass walls on land.
- Settings > Guide: every card readable, pictures right?
- Pull the notification bar / press home: the game pauses.
- Gappi HD set (256 px per metre): next step, ask before.

### 0-1. Owner tests (D151)
- Run fast and watch the walls and obstacles: clear and sharp, no soft flicker? (compare with the ground)
- Land walls = new pillars; on bricks / bridges / sea = old walls. Falling wall on land = fire pillar, fits the ground.
- Wall looks: 2 at the start, a new one about every 350 m.
- Ice rock instead of the black crystal. Red Mystery Orb; its card a little lower during the count.
- Crash: Gappi's dizzy moment plays live, then the replay shows it too; zoom only at the end.
- Slow motion / close call / restart: the hills stay still. Home + loading + hills 5% dimmer.

### 0a. Owner tests (D150)
- [ ] Mystery Orb count: 3 ("?" spins), 2 (what you got), 1, GO. Calm before and after OK? First orb at 600 m.
  Dev keys: **O** = each orb effect in turn, **U** = start at 560 m.
- [ ] Blackout with the violet belly light.
- [ ] Instant Replay card (die near your record, or the replay button on the game-over card).
- [ ] New pillar walls (dev key **P** = old / new). If they look good, they stay; old ones are kept.
- [ ] New chunks s300-s317 (Snap-Snap, Snap Train, Glass Beat, Spring Snap...). Which to keep, which to change?
- [ ] Home NEXT goal: a different goal after each game.

### 0b. Owner tests (D149)
- [ ] Mystery Orb: play past 1,000 m (or F3 + Z / stage keys). Is each effect fun? Times OK (bad ones 12-15 s)?
  Change the pool or times in `tuning.gd` (`ORB_POOL`, `ORB_EFFECTS`). Blackout light size: `BLACKOUT_LIGHT_M`.
- [ ] Your 2 local chunks with walls side by side: tap SNAP twice fast. Does it feel right now?
- [ ] SO CLOSE replay: die close to your record. Length / slow motion OK? Replay button on the card OK?
- [ ] Smooth movement on your PC, phone and web (F3 shows fps).
- [ ] Pick chunk ideas from `docs/design/CHUNK_IDEAS.md`.
- [ ] Owner pictures for Slow-mo and Mirror (now temporary green / pink copies of the blue crystal).

### 1. Waiting on the owner
- [x] **Madness:** now the Mystery Orb (D149). Old list (1 Taste of Power ... 8 Fake Finish) kept as ideas.
- [ ] **Madness tab** in Trophies (orbs taken, longest bad effect survived).
- [ ] **Share card + video card** (owner designs): the SO CLOSE replay as a short video / picture to share;
  find the best moments (near miss, long perfect chain, escape) to replay, not only "so close".
- [ ] **Bridges in the air** (~1 m up, jump onto them; re-test every section with the bot). Owner tests first.
- [ ] **Home page text** in the new glass-pill style: which text.
- [ ] **"Load test save" button** (dev only: coins, crystals, best, Gapster, dev numbers).
- [x] Tips only before the first obstacle (D149).

### 2. Before any upload
- [ ] **Sound pass:** every sound checked; badge / daily / button sounds balanced with the music.
- [ ] **Web build check** (CrazyGames + Poki exports), on a phone browser too.
- [ ] **Store screenshots:** 5-6 clean ones (home, run, hole, power-up, game over, Gappi), then the framed set.
- [ ] Short gameplay video (15-30 s) for stores and portals.

### 3. Release plan (in this order)
1. [ ] **CrazyGames:** v1 submitted 2026-12-03 (Basic, no ads). Upload the new build as an update; when
   invited to Full launch set `adsAllowed: true` (see "Ads" below).
2. [ ] **itch.io:** free web page for testers (no ads, no money): HTML5 zip from the "Web" export,
   "Kept secret" or public. Share the link for feedback (no talking needed: watch the numbers + comments).
3. [ ] **Poki:** apply at developers.poki.com, check their exclusivity rule first (do it before other
   portals if they want it), test with Poki Inspector ("Web Poki" export is ready).
4. [ ] **Google Play:**
   - [ ] Android export: Godot Google Play Billing plugin + Poing Studios AdMob plugin, Gradle build,
     release key (keep a backup), package `com.varala07studios.snapgap`.
   - [x] Play Console: the 6 products, all with an active `buy` option (2026-12-18, owner).
   - [x] Data safety: Purchase history added (owner, 2026-12-18).
   - [x] Internal test: code 5 (1.0.3) uploaded, license tester, buys + crystals + Restore work on the phone (owner, 2026-12-18).
   - [x] Test ads on the phone (code 5): Extra Life, x2 Coins, between-games ads, No Ads, consent popup: all work (owner, 2026-12-18).
   - [ ] Closed test: owner first makes a better version (more improvements), then starts it.
   - [ ] **Internal test** (you + a few people, instant) -> fix -> **Closed test: 12 testers for 14 days**
     (needed for a new personal account; testers via r/AndroidClosedTesting or tester-swap apps)
     -> **Production**. Start the closed test early: the 14 days are the slowest part.
   - [ ] AdMob: `MODE = "test"` on a phone, then `"live"`; GDPR + US-states messages, rating T,
     test device, payments, app-ads.txt, link the app after it is on Play.
5. [ ] Later: GameDistribution / GameMonetize, iPhone (Mac + $99/year).

### 4. Gameplay and art (after release work starts)
- [ ] Gapster full-size pictures (run, stuck, splash, dazed, win) from the owner -> redo one by one.
- [ ] Gaplord gameplay pictures + 3 hidden skins (remove `"hidden": true`) + his power advantage.
- [ ] New HD 8-frame Gappi run cycle (owner).
- [ ] Madness world after ~4 km (Blood Moon / Sky Breaks / Eclipse).
- [ ] Double snap, camera look-ahead; challenge-a-friend link; share picture card; leaderboard.
- [ ] Repository clean-up (`docs/CLEANUP_NOTES.md`) in one go at the end.


## PRIORITY LIST (2026-12-10, one place for everything open)
**Critical (before Google Play closed testing)**
- [ ] Sound pass: every sound checked, badge / daily / UI sounds balanced (next step).
- [ ] Play Console: store listing, app content, the 6 products, internal test, then closed test.
- [ ] Android export: Godot Google Play Billing plugin + AdMob plugin, test ads, then live ads.
- [ ] AdMob website: GDPR + US-states messages, rating T, test device, payments.
- [ ] Better Play screenshots (5-6 clean ones: home, run, hole, power-up, game over, Gappi).
- [ ] Web build check (last step before any upload).
**Important (gameplay first)**
- [ ] Gapster single full-size pictures from the owner (run, stuck, splash, dazed, win) -> redo one by one.
- [ ] Gaplord: gameplay pictures + his skins (Ruby / Emerald / Sapphire are in tuning.gd with "hidden": true:
  remove that to show them) + his power advantage (now "coming soon").
- [ ] Double snap (risk step), camera look-ahead.
- [ ] Madness world after ~4 km (Blood Moon / Sky Breaks / Eclipse; monster idea at 4,100 m).
- [x] Music (owner's file). (D144)
- [ ] Run cycle: new HD 8-frame Gappi run pictures (owner).
**Polish (closed-testing feedback)**
- [ ] Drop wall size check in play (2 m fire rock, 0.5 m hitbox).
- [x] Glass wall: solid or see-through. (D147: 90% solid)
- [ ] Hole magic effect (noodle / dragon-fire stream).
- [ ] Announcement bar: write `NEWS` in tuning.gd for each update.
**Later / optional**
- [ ] Challenge a friend link (same run); friend / leaderboard game-over lines (only with real data).
- [ ] Share a picture card; Play Games leaderboard + cloud save.
- [ ] Other portals (Poki, GameDistribution), iPhone.
- [ ] "Delete my data" page; Play Age Signals when asked.

## V2: after the first launch (CrazyGames Basic, submitted 2026-12-03)
**Now:** wait for the CrazyGames review. Nothing else is needed for v1.

**Open list (2026-12-03):**
- [x] Home page redesign: Star Rail built (D142 / D143). Was: owner picks A Galaxy Dock / B Star Rail / C Cosmic Floors (live preview), then
  build it in the game: page opening motion, mouse / tilt depth, sparkles, NEXT goal, streak chip. Gappi,
  logo and PLAY keep their places. Then the same style for Store, Gappi, Trophies (tree), Settings.
- [ ] Gapster single full-size pictures from the owner (run, stuck, splash, dazed, win) -> redo one by one.
- [ ] Gaplord gameplay pictures (owner, at production time).
- [ ] Sound pass (after the home page).
- [ ] Madness world after ~4 km (owner choosing: Blood Moon / Sky Breaks / Eclipse; monster idea at 4,100 m).
- [ ] Challenge a friend link (same run for the friend; last).
- [ ] Double snap (risk step), camera look-ahead, music, web build check (last).
- [ ] Gapster hit / stuck / splash frames sharper (they show in slow motion and in shared clips): needs a bigger
  picture of only those poses from the owner (now from the small pose sheet). (owner, 2026-12-09)
- [ ] Gapster win pose: it plays 0.8 s when you pass your best in a run; now it is the home picture (one frame).
  Better: a small cheer (2-4 frames, a hop or paws up) from the owner. (owner, 2026-12-09)
- [ ] Gapster in the run and on the game-over card as sharp and clear as on the home page (not brighter):
  sharper drawing when the picture is shown small. (owner, 2026-12-09)
- [ ] Friend / leaderboard game-over lines (owner, 2026-12-09): add them ONLY when the game has real friend or
  leaderboard data (never claim what the game cannot prove): "Your friend would have survived that.",
  "Your friend survived longer than you.", "Your friend is 3 metres ahead.", "Somebody just beat your score.",
  "Your competition isn't sleeping.", "Your friends are moving ahead.", "Second place looks comfortable on you.",
  "Someone just made your record look easy.", "Are you going to let them keep winning?",
  "STILL PLAYING SECOND PLACE?", "YOUR CROWN HAS BEEN STOLEN.", "YOU WERE 3 METRES FROM TAKING THEIR CROWN."
  (lines live in game/scripts/lines.gd).
- [x] Game-over card: the Gappi picture uses the skin you're wearing (its store / home picture, D133).
- [ ] Game-over lines + start hints: plan in `docs/design/GAME_OVER_LINES.md` (owner to approve, then build).
- [x] Prices + two crystal counts + previews + crystal packs (D130). Owner: Gaplord has 3 paid skins; the 10/10/15/15 list had 4 values, so 10/10/15 was used. Check.
- [x] Gold surprise also on home (D129).
- [x] Website live: https://my-projects-spacelab.github.io (home, privacy, terms, app-ads.txt). Rebuild it with `npm run build` in `website/` and upload `dist/` again after changes.
- [ ] Run cycle: new HD 8-frame run pictures (the owner makes them; the first try mixed crown colours, front-facing heads and small leg moves, so it's redone frame by frame from one reference).
- [ ] Drop wall: the owner checks in play whether the 2 m wide fire rock is OK (hitbox 0.5 m).
- [ ] Glass wall: solid or see-through, decided after the review.
- [ ] Badges: max 2 popups per game, extra first steps, a "next badge" bar on the game-over card, star ranks for later games, mystery rewards (owner picks).
- [x] Google Play Billing in the game (D125): Shop → Special Packs, 4 one-time packs + Restore. Owner: install the "Godot Google Play Billing" plugin, upload a build, create the 4 products, test as a license tester. No RevenueCat for v1 (Android only).
- [x] "Privacy options" button in Android Settings (D123).
- [x] AdMob website: GDPR + US-states messages both active (checked 2026-12-18); blocking + rating T done (D126).
- [x] AdMob payments profile verified + US tax info (W-8BEN) done (2026-12-18).
- [x] AdMob test device: owner's phone added (2026-12-18).
- [ ] AdMob: PIN letter + bank account (the button shows only after ~$10 earned); link the app once it is live on Play.
- [ ] Play Console: create the app, store listing, app content (ads, 13+, data safety), products, internal test, then closed test.
- [x] Share-score button (D131, text + Play link). v2: share a picture card; Google Play Games leaderboard + cloud save + friend lines.

**Play Console: done and "come back later" (2026-12-03):**
- Done: app created (SnapGap: Galaxy Bunny Run; package `com.varala07studios.snapgap`, unless the owner says otherwise), privacy policy link, Ads = yes, Sign-in details = no restrictions, content rating (PEGI 3 / Everyone / 3+; Brazil 14+ is their rule), target audience 13+, data safety (approximate location, app interactions, crash logs, diagnostics, device IDs; collected + shared; advertising, analytics, fraud prevention; deletion link `privacy.html#choices`).
- [ ] Play Console products: 6 now (4 packs + snapgap_crystals_20 / _50, both "consumable" in the game). When billing is added: Data safety: add **Financial info → Purchase history**; Content rating already says "can purchase digital goods".
- [ ] If a "Share my score" or leaderboard is added: check that the content rating "users interact" answer is still No (sharing through the phone menu doesn't count).
- [ ] Optional: a separate "Delete my data" page on the website (now `privacy.html#choices`).
- [ ] Watch for Play Console asking about US app store age laws (Play Age Signals). Handle it when asked.
- [ ] Android export: package name the same as Play Console; the AD_ID permission is there (the AdMob plugin adds it); target the newest Android API Play asks for.
- [ ] Website: add the Google Play link to `site.config.json` once it's live, then rebuild and upload `dist/`.
- [ ] Gmail: filters for varala07studios+snapgap / +gulplock (owner).
- [ ] **Before production:** better Play screenshots (now 2 quick ones in `store/play_shot_1.png`, `play_shot_2.png` from the owner's PC screenshots; one mouse arrow only partly removed). Take 5-6 clean full-screen shots with no mouse (home, run, hole, power-up, game over, Gappi screen), then make the framed set again in the same style (tag, 2-line title, phone frame, check pill).

**Ads (later; everything is already built and tested only with fake ads):**
- **CrazyGames Full launch** (when they invite us): in `game/web/crazygames_head.html` set `adsAllowed: true`, run `python3 tools/make_web_presets.py`, export, upload. Then the Extra Life / x2 Coins / +50 buttons and the between-games ads come back. Test their test ads in the preview.
- **Android / AdMob:** install the Poing Studios AdMob plugin, put the App ID in the plugin settings (`ca-app-pub-1522963200705787~9083529858`), Android export with Gradle build, test on a phone with `MODE = "test"`, then `MODE = "live"`. The real IDs are already in `ads.gd`. See `docs/ADS_SETUP.md`.
- **AdMob website settings:** GDPR + US-states privacy messages, block sensitive categories, max content rating T, payments + PIN, add the phone as a test device, link the app after Google Play, app-ads.txt.
- **Mediation** (AppLovin, Unity, Liftoff, Meta) once there are real players.
- **In-app purchases:** No Ads, starter pack, coin packs (price plan in the reply of 2026-12-02).

**Other releases (later):**
- **Poki:** apply at developers.poki.com, test with Poki Inspector (the "Web Poki" export is ready). Check the exclusivity question first.
- **Google Play:** Play Console ($25), privacy policy page, Data safety form, target age 13+, release signing key (keep a backup).
- **iPhone:** needs a Mac (or a rented one) + an Apple Developer account ($99 a year).
- **Other web portals** (GameDistribution, GameMonetize): their own SDK, same helper idea.

**Dev mode:** test keys and Dev numbers are hidden in exports. `Tuning.DEV_TOOLS_IN_EXPORT = true` brings them back.


- **Difficulty review (owner, 2026-12-01):** if the game feels too easy, look again at the pass rates in
  `docs/analysis/section_pass_rates.md` (hand-made 61 / 82 / 95 / 99, combos 30 / 57 / 84 / 98,
  sea 15 / 47 / 82 / 90 for beginner / average / good / pro). Re-run `python3 tools/human_test.py`.
- **More air walls** after the sea is finished (owner: "we have less jumping air walls").
- **Second life with a rewarded ad** (owner idea): for the few sections kept very hard (s134, s142, s147).
- **Art, sound, store, ads:** not started (see the plan in the reply of 2026-12-01).

## Road to the store (status 2026-12-01)

| Part | Done | What is left |
|---|---|---|
| Gameplay (hole, jump, walls, springs, crumbles, sea, power-ups, crystals) | ~90% | more air walls after the sea, difficulty check with real players, second life |
| Levels (sections, combos, stages to 7 km+) | ~90% | review after real players |
| Character art | ~80% | own pictures for the Gapster / Gaplord forms |
| World art (lands, walls, hurdles, sea, sky) | ~85% | red wall vs lava stone (owner to check), menu background |
| Clarity / readability | ~80% | owner's test at speed |
| Sound and music | ~5% | all sound effects + music (only simple test beeps now) |
| Menus and screens (title, settings, game over, HUD design) | ~25% | title screen, settings (sound, controls), nicer HUD, app icon |
| Store and skins (gold done) | ~10% | store screen, prices, more skins, coin balance |
| Ads (rewarded second life) | 0% | ad plugin, second life, privacy consent |
| Daily reasons to come back (rewards, missions, leaderboard) | 0% | pick 1-2 for launch |
| Phone build and performance | 0% | Android export, test on a cheap phone, 60 fps |
| Publishing (store page, icon, screenshots, trailer, privacy policy) | 0% | all |
| Real player test (50-100 people) | 0% | web link (itch.io) for testers |
| Repository clean-up | notes ready | `docs/CLEANUP_NOTES.md`, in one go at the end |
