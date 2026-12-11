# Dart Face on Google Play: release checklist

App: **Dart Face**, package `com.presentplacedesigns.dartface`, developer Present Place Designs (Baztec).
Grown-up game (13+), fully offline, no INTERNET permission, no ads, no data collected.

Files in this folder:
- `listing.md`: app name, short and full description (limits checked)
- `icon-512.png`: Play icon, 512 x 512, full-bleed square (Play rounds the corners itself)
- `feature-graphic-1024x500.png`: feature graphic
- `make-graphics.py`: redraws both images (`python3 android/play/make-graphics.py android/play`)
- Privacy policy: `dartface/privacy.html` at the repo root, live at
  https://presentplacedesigns.com/dartface/privacy.html once merged to `main`.
  Contact email is filled in (barry.hewett@gmail.com).

## 0. Build the bundle

```bash
sudo apt-get install -y aapt apksigner zipalign dalvik-exchange android-sdk-platform-23   # once; aapt ships aapt2 too
SINGLE_GAME=dart-face AAB=1 ARCADE_KEYSTORE=/path/to/arcade.keystore android/build.sh
```

Output: `android/build/DartFace.aab` (for Play) and `android/build/DartFace.apk` (for sideloading).
The script prints the package, versionCode and targetSdk read back from the bundle; check them.
- versionCode = `ARCADE_VERSION * 100 + APP_BUILD` (from `games/list.js` / `build.sh`). Every upload to Play
  needs a **higher** versionCode than the last one, so bump `ARCADE_VERSION` or `APP_BUILD` before each upload.
- targetSdk is 36 (Android 16), Play's requirement for new apps and updates since 31 Aug 2026.
- If you can get Google's `bundletool` (it lives on maven.google.com / GitHub), also run
  `java -jar bundletool.jar validate --bundle=android/build/DartFace.aab`. Play Console validates on upload anyway.
- **Keystore = upload key.** Keep `arcade.keystore` (pass `arcade-kids`, alias `arcade`) backed up somewhere safe
  and never commit it. If it is lost, Play support can reset the upload key, but that takes days.

## 1. Developer account

- Sign up at https://play.google.com/console (one-off USD 25 fee, identity verification, Android device
  verification via the Play Console app).
- **Personal account** (created after Nov 2023): before you can publish to production you must run a
  **closed test with at least 12 testers who stay opted in for 14 days in a row**, then apply for production
  access (answer questions about the test). Plan for this: invite friends/family with Google accounts
  (adults; it is a 13+ game) through a Google Group or email list.
- **Organisation account** (Present Place Designs as a business): needs a **D-U-N-S number** for the business
  (free from Dun & Bradstreet, can take a couple of weeks), a business website and email/phone that Google
  verifies. No 12-tester rule. The developer name shown on Play is the verified organisation name.
- Either way the public developer page shows a contact email; for organisations also the address.

## 2. Create the app

Play Console > **Create app**:
- App name: `Dart Face: Pub Darts Games` (or `Dart Face`)
- Default language: English (United Kingdom) (or US)
- App or game: **Game**; Free or paid: **Free** (free apps can never become paid later)
- Tick the declarations (Developer Program Policies, US export laws).

## 3. Upload the bundle and Play App Signing

1. **Test and release > Testing > Closed testing** (personal account: required first) or **Internal testing**
   for a quick check, then **Production** later. Create a track, add testers, **Create new release**.
2. Play App Signing: accept **Google-generated app signing key** (default). Google re-signs the APKs it delivers;
   your `arcade.keystore` becomes the **upload key** (Play registers it from the first signed .aab you upload).
3. Upload `android/build/DartFace.aab`. Release name e.g. `1.7`. Release notes: short, e.g.
   `First release: 10 game modes, photo faces, leaderboards and stats.`
4. Note: the sideloaded `DartFace.apk` (signed with the upload key) and the Play install (signed by Google) have
   different signatures, so one cannot update the other: uninstall the sideloaded copy before installing from Play.
   (Play Console > App integrity shows Google's app-signing certificate if you ever need it.)

## 4. Store listing (Grow users > Store presence > Main store listing)

Text: copy from `listing.md`. Graphics:

| Asset | Spec | File |
|---|---|---|
| App icon | 512 x 512 PNG, max 1 MB | `icon-512.png` |
| Feature graphic | 1024 x 500 PNG/JPEG | `feature-graphic-1024x500.png` |
| Phone screenshots | 2 to 8, PNG/JPEG, 16:9 or 9:16, each side 320 to 3840 px; 4+ at 1080 px or more helps | take on a phone (portrait) |
| 7" and 10" tablet screenshots | optional but recommended (Dart Face is portrait-only; Android 16 may still show it full width on tablets) | take on a tablet |

Screenshot ideas: the board mid-throw, the mode menu, a 501 checkout suggestion, Fly-By targets, stats heatmap,
leaderboard. **For the photo-face screenshot, use a cartoon or a consenting adult's photo; never a child's
photo or a real person who hasn't agreed.** No real brand logos.

Category: **Games > Sports** (alternative: Casual). Tags: Darts, Sports, Casual, Offline, Multiplayer (pick from list).
Contact details: email `barry.hewett@gmail.com`, website https://presentplacedesigns.com.

## 5. App content (Policy and programs > App content)

**Privacy policy**: `https://presentplacedesigns.com/dartface/privacy.html`

**Ads**: **No, my app does not contain ads.**

**App access**: All functionality is available without special access (no login).

**Content rating** (IARC questionnaire), category **Game**:
- Violence: cartoon/stylised darts thrown at a dartboard (and at balloons, birds, UFOs, flies, stars in
  Fly-By; targets pop or fly away, no blood, no injury). If asked "Does the app contain violence?" the
  honest answer is that the only action is throwing darts at a board/targets. Answer **No** to violence
  against realistic humans/animals, blood, gore. If the questionnaire asks about the photo face: a
  see-through photo is shown on the board, the player chooses it, it is not depicted being hurt.
  (If unsure, answering "cartoon/fantasy violence: mild" is the conservative choice.)
- Fear/horror: No. Sexuality/nudity: No. Language: No. Controlled substances: No (do not mention
  alcohol in screenshots; "pub" in the text is fine).
- Gambling / simulated gambling: **No** (no betting, no real or virtual currency).
- User interaction: **No** user-to-user communication, no chat, no sharing of user content, no location
  sharing, no digital purchases.
- Expected result: PEGI 3/7, ESRB Everyone or E10+. That is fine even though the target audience is 13+.

**Target audience and content**:
- Target age groups: **13-15, 16-17, 18 and over** (do not tick any under-13 group).
- "Could your store listing unintentionally appeal to children?" Answer honestly; the art is cartoon-like.
  If Play flags it, add "Designed for teens and adults" and keep screenshots clearly grown-up.
- The app is **not** in the Families programme and not "Designed for Families"/Teacher Approved.

**Data safety**:
- Does your app collect or share any of the required user data types? **No.**
  (Google's definition: "collect" means sent off the device. Dart Face has no INTERNET permission, so photos,
  names and scores are processed and stored only on the device; that is not collection.)
- Is all user data encrypted in transit? Not applicable (nothing is transmitted); Play will skip it after "No".
- Do you provide a way for users to request that their data is deleted? Not applicable; mention in the
  policy that uninstalling or clearing app storage deletes everything (already there).
- Result shown on Play: "No data collected", "No data shared with third parties".

**Government app**: No. **Financial features**: None. **Health**: None. **News**: No.
**Advertising ID**: the app does not use it (no ads/analytics SDKs, targetSdk 36). Declare **No**.

## 6. Pricing and countries

Free; choose countries (all, or start with your own). No in-app products.

## 7. Review and publish

- Send for review from **Publishing overview**. First reviews can take several days.
- Personal account: after 14 days of closed testing with 12+ testers, **Apply for production**, then promote the
  release to Production.

## Policy-risk notes

- Photo faces are the main risk area (bullying/harassment policy). Frame it as **consensual fun**: "put a friend
  who's up for a laugh on the board". Never use "dartboard your boss/ex/teacher", "get revenge", or similar,
  in the listing, screenshots, or release notes.
- The app says to only use photos of people who agree, and keeps photos on the device. Keep both true.
- Do not show children's photos or real celebrities in any store asset.
- No "best", "#1", "top-rated", "free" claims or keyword lists in title/descriptions (metadata policy).
- Each upload needs a higher versionCode, and must keep targetSdk at Play's current minimum (re-check every
  August: Play raises it each year).
- Android 16 / targetSdk 36 behaviour to test before release: the app is shown edge-to-edge (status/nav bars
  overlap the page unless handled), `screenOrientation="portrait"` is ignored on large screens (tablets,
  foldables), and with predictive back the old `onBackPressed()` is no longer called (back just closes the
  activity unless the app registers an `OnBackInvokedCallback`). Check the game on an Android 16 device.
