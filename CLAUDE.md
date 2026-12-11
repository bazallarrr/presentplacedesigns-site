# Repository guide

This repo is two things:

1. **The Baztec / Present Place Designs business website** (`index.html`, `privacy.html`, `CNAME`),
   served by GitHub Pages at presentplacedesigns.com. **Do not change these files** unless the owner asks.
2. **A private kids' game arcade** in `games/`, served at presentplacedesigns.com/games/.
   It is an installable offline web app (PWA) used on Android phones and tablets.

## Kids' game arcade: making a new game

The owner's daughter (age 6–8, early reader) describes a game and Claude builds it.
When someone describes a game they want, follow this workflow without asking
lots of questions. Make sensible, fun choices and build it.

### 1. Understand the idea
- If the description is short or vague, ask **at most 2–3 very simple questions**, worded for a
  6-year-old (e.g. "Should it be a cat or a dog? 🐱🐶"). Otherwise just build it.
- Keep her ideas, even silly ones. Purple flying cows are fine. That's the point.
- Content must always be kid-friendly: no scary, violent, or upsetting content, no ads, links,
  chat, or anything that collects personal information. Gently redirect if needed.

### 2. Build it as ONE self-contained file: `games/play/<short-name>.html`
Follow `games/play/bubble-pop.html` as the reference pattern. Hard rules:
- **Must work 100% offline.** No CDNs, no web fonts, no external images, sounds, or APIs.
  Draw graphics with canvas/SVG/CSS/emoji; make sounds with the Web Audio API.
- **Touch-first, for Android phone AND tablet**, portrait and landscape. Use pointer events,
  big tap targets (≥ 64px), generous hit areas, `touch-action:none`, no pinch zoom, no hover-only UI.
- **Early reader friendly:** very few words, short and simple, big font (≥ 24px). Use emoji and pictures
  to explain. A "Play!" start screen with one-sentence instructions.
- A 🏠 home button (top-left, `href="../index.html"`, the full filename so it also works inside the Android app) on every screen, back to the arcade.
- Encouraging, never punishing: no harsh "game over". Use "Try again! 💪", celebrations, stars, sounds.
- Sound effects should be cheerful and short. Start audio only after the first tap.
- Include `<meta name="robots" content="noindex, nofollow">`.

### 3. Add it to the arcade
- Add an entry to `games/list.js` (`file`, `name`, `emoji`, `colour`, `by`, `added` = today's date).
  Newest goes last. It shows first, with a NEW! badge for two weeks.
- **Bump `ARCADE_VERSION`** in `games/list.js` so phones refresh their offline copy.

### 4. Test it before handing over
- Run it in Playwright (pre-installed) with an Android phone (`devices['Pixel 7']`) and a tablet
  (`devices['Galaxy Tab S4']`) in both orientations. Check there are no console errors, tap through
  start → play → win/try again, and look at screenshots to confirm it fits the screen.
- Fix anything broken before showing it.

### 5. Let her try it straight away
- Publish the game file as a private Artifact so it can be played immediately from the link
  (no merge needed). Give the link with one short, excited sentence she can read.

### 6. Install it on her device
- Commit on the session's working branch and push. Open a pull request into `main` titled
  `New game: <name>`. Once the parent merges it, GitHub Pages updates. Next time the arcade is opened
  online, the game appears and is saved for offline play.
- Grown-up (not for kids) games: add `hidden: true` to the `list.js` entry. They're left off the menu
  but still saved offline and opened by holding the arcade title for 1.5 seconds (e.g. Dart Face).
- Changes to an existing game: same steps (edit the file, bump `ARCADE_VERSION`, test, PR).

### 7. Rebuild the tablet app (Amazon Fire / Amazon Kids)
Her main device is an Amazon Fire Kids tablet, which runs the arcade as an Android app (APK) with all
games built in, fully offline, with no internet permission.
- Install tools once per session:
  `apt-get install -y aapt apksigner zipalign dalvik-exchange android-sdk-platform-23`
- Build: `android/build.sh`. Set `FACES_DIR` to a folder of `icon-*.png` family faces to bake them into
  Space Kitty for the APK only. **Never commit family photos/faces to this repo; the site is public.**
- Build twice: with `KIDS_ONLY=1` for her Fire tablet (hidden grown-up games are left out completely),
  and without it for the parent's phone.
- A stand-alone app of one game (e.g. Dart Face to share with grown-ups): `SINGLE_GAME=dart-face android/build.sh`.
- The APK must be signed with the **same keystore** each time (`ARCADE_KEYSTORE`) or it won't install
  as an update. Ask the parent for the keystore file if it isn't in the session. Never commit it.
- Send the APK to the parent with SendUserFile. The version number follows `ARCADE_VERSION`.

## Arcade files
- `games/index.html`: arcade menu (reads `list.js`)
- `games/list.js`: list of games + `ARCADE_VERSION`
- `games/sw.js`: service worker; precaches every game in `list.js` for offline play
- `games/manifest.webmanifest`, `games/icon-*.png`: installable app
- `games/play/*.html`: one file per game
- `games/IDEAS.md`: idea prompts for the child
- `dartface/`: stand-alone Dart Face web app for iPhone/Android "Add to Home Screen", plus its privacy policy.
  `dartface/index.html` is generated: after changing `games/play/dart-face.html`, run `python3 dartface/make.py`.
- `android/`: Android app wrapper (`MainActivity.java`, manifest, `build.sh`); `build/` and keystores are git-ignored
