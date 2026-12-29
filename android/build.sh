#!/usr/bin/env bash
# Builds the offline game arcade as an Android app (APK) for Fire / Amazon Kids tablets.
#
# Needs Ubuntu packages:  aapt apksigner zipalign dalvik-exchange android-sdk-platform-23  (+ a JDK)
#   sudo apt-get install -y aapt apksigner zipalign dalvik-exchange android-sdk-platform-23
#
# Usage:  android/build.sh
#   FACES_DIR=/path/to/faces  -> bake icon-*.png family faces into the games (this APK only,
#                                never into the repo/website)
#   KIDS_ONLY=1               -> leave out the hidden grown-up games (for the kids' Fire tablet)
#   SINGLE_GAME=dart-face     -> a stand-alone app of just that game (own name, icon and package),
#                                e.g. Dart Face for grown-ups. Output: build/<Name>.apk
#   VOICES_DIR=/path          -> bake 1.mp3 … 90.mp3 family voice recordings into Christmas Bingo,
#                                plus calls.json ({"n": ["their words", "who said it"]}) if present
#                                (APK only, never into the repo/website)
#   ARCADE_KEYSTORE=/path     -> signing key (default: android/arcade.keystore, git-ignored).
#                                Keep the same key so updates install over the old app.
#   AAB=1                     -> also make build/<Name>.aab (Android App Bundle for Google Play),
#                                via android/build-aab.sh, signed with the same keystore (Play upload key)
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$(cd .. && pwd)
ANDROID_JAR=/usr/lib/android-sdk/platforms/android-23/android.jar
KS=${ARCADE_KEYSTORE:-$PWD/arcade.keystore}
OUT=build
rm -rf "$OUT" && mkdir -p "$OUT"/{assets,res,classes,gen}

# version number follows the arcade version, so every new game is an upgrade
VERSION=$(grep -o 'ARCADE_VERSION = [0-9]*' "$ROOT/games/list.js" | grep -o '[0-9]*$')
APP_BUILD=0   # bump when only the app wrapper changes (no new games)
CODE=$((VERSION * 100 + APP_BUILD))
PKG=com.presentplacedesigns.arcade; APK_NAME=MyGameArcade; ORIENT=fullSensor
if [ -n "${SINGLE_GAME:-}" ]; then
  GAME_NAME=$(node -e "global.self={};require('$ROOT/games/list.js');const g=self.ARCADE_GAMES.find(g=>g.file==='$SINGLE_GAME.html');if(!g)process.exit(1);console.log(g.name)")
  PKG=com.presentplacedesigns.${SINGLE_GAME//-/}; APK_NAME=$(printf %s "$GAME_NAME" | tr -cd "A-Za-z0-9")
  # per-game screen direction and microphone, from list.js (orient: "landscape" or "any", mic: true)
  ORIENT=$(node -e "global.self={};require('$ROOT/games/list.js');const g=self.ARCADE_GAMES.find(g=>g.file==='$SINGLE_GAME.html');console.log(g.orient==='landscape'?'sensorLandscape':g.orient==='any'?'fullSensor':'portrait')")
  MIC=$(node -e "global.self={};require('$ROOT/games/list.js');const g=self.ARCADE_GAMES.find(g=>g.file==='$SINGLE_GAME.html');console.log(g.mic?1:'')")
  # same version numbering as the arcade, so each rebuild installs as an update
fi
sed -e "s/package=\"[^\"]*\"/package=\"$PKG\"/" \
    -e "s/android:name=\".MainActivity\"/android:name=\"com.presentplacedesigns.arcade.MainActivity\"/" \
    -e "s/android:screenOrientation=\"[^\"]*\"/android:screenOrientation=\"$ORIENT\"/" \
    -e "s/android:versionCode=\"[0-9]*\"/android:versionCode=\"$CODE\"/" \
    -e "s/android:versionName=\"[^\"]*\"/android:versionName=\"1.$VERSION\"/" AndroidManifest.xml > "$OUT/AndroidManifest.xml"
# microphone only for stand-alone games that record voices (never in the kids' arcade build)
if [ -n "${MIC:-}" ]; then
  sed -i 's|    <uses-sdk|    <uses-permission android:name="android.permission.RECORD_AUDIO" />\n    <uses-sdk|' "$OUT/AndroidManifest.xml"
fi

# resources: strings + app icon
cp -r res/* "$OUT/res/"
mkdir -p "$OUT/res/drawable"
cp "$ROOT/games/icon-512.png" "$OUT/res/drawable/icon.png"

# assets: the games themselves
mkdir -p "$OUT/assets/games"
cp -r "$ROOT/games/." "$OUT/assets/games/"
rm -f "$OUT/assets/games/IDEAS.md"

# kids' tablet build: drop the hidden grown-up games entirely (not just hidden from the menu)
if [ -n "${KIDS_ONLY:-}" ]; then
  python3 - "$OUT/assets/games" <<'PYEOF'
import sys, re, os
d = sys.argv[1]; p = d + '/list.js'; src = open(p).read()
for b in re.findall(r',?\n  \{[^{}]*?\}', src):
    if 'hidden: true' in b:
        f = re.search(r'file: "([^"]+)"', b).group(1)
        os.remove(d + '/play/' + f); src = src.replace(b, '')
        print('kids build: left out ' + f)
open(p, 'w').write(src)
PYEOF
fi

# stand-alone game app: the game itself becomes the start page, with its own name and icon
if [ -n "${SINGLE_GAME:-}" ]; then
  G="$OUT/assets/games"; tmp=$(mktemp -d)
  sed -e '/<a class="home"/d' -e 's|</head>|<style>#homeBtn,.arcadeOnly{display:none!important}</style></head>|' "$G/play/$SINGLE_GAME.html" > "$tmp/index.html"
  rm -rf "$G" && mkdir -p "$G" && mv "$tmp/index.html" "$G/index.html"
  python3 -c "import sys,re,html;f=sys.argv[1];n=html.escape(sys.argv[2],quote=False).replace(\"'\",\"\\\\'\");s=open(f).read();open(f,'w').write(re.sub(r'<string name=\"app_name\">[^<]*</string>',lambda m:'<string name=\"app_name\">'+n+'</string>',s))" "$OUT/res/values/strings.xml" "$GAME_NAME"
  python3 - "$OUT/res/drawable/icon.png" "$SINGLE_GAME" <<'PYEOF'
import sys, math
from PIL import Image, ImageDraw
S = 512; im = Image.new('RGBA', (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
if sys.argv[2] == 'christmas-bingo':
    # red bingo ball with a bow on a night-blue tile
    d.rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=(16, 32, 84))
    for i in range(40):
        x, y = (i * 137) % S, (i * 89 + 40) % S; d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(255, 255, 255, 180))
    c, R = S / 2, S * 0.36; cy = c + 24
    for k in range(30, 0, -1):
        t = k / 30; col = (int(120 + 110 * (1 - t)), int(8 + 40 * (1 - t) ** 3), int(22 + 40 * (1 - t) ** 3))
        d.ellipse((c - R * t - 10 * (1 - t), cy - R * t - 14 * (1 - t), c + R * t - 10 * (1 - t), cy + R * t - 14 * (1 - t)), fill=col)
    r2 = R * .62; d.ellipse((c - r2, cy - r2, c + r2, cy + r2), fill=(248, 250, 255))
    from PIL import ImageFont
    try: f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 150)
    except Exception: f = ImageFont.load_default()
    d.text((c, cy + 6), '25', font=f, fill=(177, 13, 34), anchor='mm')
    g = (46, 168, 79); bx, by = c, cy - R - 6
    d.polygon([(bx, by), (bx - 90, by - 55), (bx - 95, by + 30)], fill=g)
    d.polygon([(bx, by), (bx + 90, by - 55), (bx + 95, by + 30)], fill=g)
    d.ellipse((bx - 24, by - 24, bx + 24, by + 24), fill=(255, 213, 74))
    im.save(sys.argv[1]); sys.exit(0)
if sys.argv[2] == 'bin-day-hero':
    # green wheelie bin on a sunny street, hi-vis stripe
    d.rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=(82, 170, 235))
    d.ellipse((330, 40, 470, 180), fill=(255, 226, 110))
    d.rectangle((0, 400, S, S), fill=(78, 86, 98)); d.rectangle((0, 392, S, 412), fill=(200, 206, 212))
    m = Image.new('L', (S, S), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=255)
    d.polygon([(150, 170), (362, 170), (346, 420), (166, 420)], fill=(47, 154, 92))
    d.rectangle((150, 170, 362, 186), fill=(36, 120, 70))
    d.polygon([(132, 150), (380, 150), (372, 178), (140, 178)], fill=(30, 104, 60))
    d.rounded_rectangle((210, 128, 302, 154), 10, fill=(30, 104, 60))
    d.rectangle((158, 290, 354, 322), fill=(255, 138, 31)); d.rectangle((158, 300, 354, 310), fill=(245, 245, 245))
    for wx in (180, 332):
        d.ellipse((wx - 34, 398, wx + 34, 466), fill=(26, 26, 30)); d.ellipse((wx - 14, 418, wx + 14, 446), fill=(170, 176, 184))
    im.putalpha(Image.composite(im.getchannel('A'), Image.new('L', (S, S), 0), m))
    im.save(sys.argv[1]); sys.exit(0)
if sys.argv[2] == 'orrible-little-men':
    # sergeant major's peaked cap over three gold stripes on an olive tile
    d.rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=(79, 93, 47))
    for i in range(3):
        y = 300 + i * 52; d.line((150, y, 256, y + 62), fill=(241, 215, 122), width=30); d.line((256, y + 62, 362, y), fill=(241, 215, 122), width=30)
    d.ellipse((96, 190, 416, 262), fill=(29, 42, 29))
    d.rounded_rectangle((126, 70, 386, 222), 40, fill=(47, 59, 44))
    d.rectangle((122, 176, 390, 214), fill=(160, 29, 36))
    d.ellipse((226, 100, 286, 160), fill=(227, 198, 106))
    d.polygon([(110, 222), (402, 222), (360, 272), (152, 272)], fill=(17, 17, 17))
    im.save(sys.argv[1]); sys.exit(0)
if sys.argv[2] == 'tonys-retirement':
    # sledgehammer over a garden-green tile, with a yellow power-tool box
    d.rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=(63, 122, 74))
    d.rectangle((0, 380, S, S), fill=(176, 122, 70))
    for i in range(5): d.line((0, 392 + i * 24, S, 392 + i * 24), fill=(140, 92, 48), width=4)
    m = Image.new('L', (S, S), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=255)
    d.rounded_rectangle((60, 250, 230, 380), 10, fill=(242, 196, 24), outline=(26, 26, 26), width=8)
    d.rectangle((60, 330, 230, 380), fill=(26, 26, 26))
    d.line((300, 120, 420, 420), fill=(184, 135, 74), width=34)
    d.polygon([(220, 110), (360, 52), (392, 128), (252, 186)], fill=(74, 78, 86), outline=(34, 37, 42))
    im.putalpha(Image.composite(im.getchannel('A'), Image.new('L', (S, S), 0), m))
    im.save(sys.argv[1]); sys.exit(0)
if sys.argv[2] == 'fairview-fixers':
    # paint roller over a green Fairview tile with a yellow spirit level
    d.rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=(31, 111, 92))
    d.rounded_rectangle((70, 360, 442, 430), 22, fill=(255, 207, 63), outline=(43, 34, 32), width=8)
    d.rounded_rectangle((206, 374, 306, 416), 20, fill=(201, 242, 166), outline=(43, 34, 32), width=5)
    d.ellipse((240, 384, 272, 406), fill=(255, 255, 255))
    d.rounded_rectangle((110, 90, 402, 190), 40, fill=(142, 201, 196), outline=(43, 34, 32), width=10)
    d.line((256, 190, 256, 240), fill=(154, 163, 173), width=18); d.line((256, 240, 330, 240), fill=(154, 163, 173), width=18)
    d.line((330, 240, 330, 330), fill=(154, 163, 173), width=18)
    d.rounded_rectangle((308, 300, 352, 352), 10, fill=(43, 34, 32))
    for x, y, r in ((140, 250, 18), (176, 290, 10), (390, 260, 12)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=(142, 201, 196))
    im.save(sys.argv[1]); sys.exit(0)
if sys.argv[2] == 'happy-paws':
    # white paw print on a pink tile
    d.rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=(224, 90, 154))
    w = (255, 255, 255)
    d.ellipse((150, 250, 362, 430), fill=w)
    for x, y in ((118, 170), (196, 104), (296, 104), (374, 170)):
        d.ellipse((x - 46, y - 56, x + 46, y + 56), fill=w)
    im.save(sys.argv[1]); sys.exit(0)
d.rounded_rectangle((0, 0, S - 1, S - 1), 110, fill=(43, 29, 20))
c, R = S / 2, S * 0.40
d.ellipse((c - R * 1.1, c - R * 1.1, c + R * 1.1, c + R * 1.1), fill=(17, 17, 17))
for i in range(20):
    a0, a1 = -99 + i * 18, -81 + i * 18
    for r0, r1, cols in ((1, .95, ((198, 40, 40), (46, 125, 50))), (.95, .63, ((26, 26, 26), (243, 229, 196))),
                         (.63, .58, ((198, 40, 40), (46, 125, 50))), (.58, .1, ((26, 26, 26), (243, 229, 196)))):
        d.pieslice((c - R * r0, c - R * r0, c + R * r0, c + R * r0), a0, a1, fill=cols[i % 2])
d.ellipse((c - R * .1, c - R * .1, c + R * .1, c + R * .1), fill=(46, 125, 50))
d.ellipse((c - R * .04, c - R * .04, c + R * .04, c + R * .04), fill=(198, 40, 40))
# a dart stuck near the bull
tx, ty = c + 18, c - 14; ang = math.radians(35); L = 210
ex, ey = tx + math.sin(ang) * L, ty + math.cos(ang) * L
d.line((tx, ty, ex, ey), fill=(69, 90, 100), width=16)
fx, fy = tx + math.sin(ang) * L * .8, ty + math.cos(ang) * L * .8
px, py = math.cos(ang) * 46, -math.sin(ang) * 46
d.polygon([(fx, fy), (ex + px, ey + py), (ex, ey), (ex - px, ey - py)], fill=(229, 57, 53))
im.save(sys.argv[1])
PYEOF
  echo "single game app: $GAME_NAME ($PKG)"
fi

# optional: family faces for games that use them (Space Kitty ammo, Cake Castle heroes/bosses). APK only.
if [ -n "${FACES_DIR:-}" ]; then
  python3 - "$FACES_DIR" "$OUT/assets/games/play" <<'EOF'
import sys, glob, io, base64
from PIL import Image
faces_dir, play_dir = sys.argv[1], sys.argv[2]
order = ['daughter', 'dad', 'big-brother', 'brother']
files = sorted(glob.glob(faces_dir + '/icon-*.png'), key=lambda f: next((i for i, n in enumerate(order) if f.endswith('icon-%s.png' % n)), 99))
files = [f for f in files if not f.endswith('-128.png')]
data = []
for f in files:
    im = Image.open(f).convert('RGBA').resize((160, 160), Image.LANCZOS).crop((22, 22, 138, 138))
    bg = Image.new('RGB', im.size, (49, 27, 146)); bg.paste(im, (0, 0), im)
    b = io.BytesIO(); bg.save(b, 'JPEG', quality=85)
    data.append('data:image/jpeg;base64,' + base64.b64encode(b.getvalue()).decode())
for game in sorted(glob.glob(play_dir + '/*.html')):
    src = open(game).read()
    if 'const PRESET_FACES = [];' not in src:
        continue
    open(game, 'w').write(src.replace('const PRESET_FACES = [];', 'const PRESET_FACES = ' + str(data).replace("'", '"') + ';'))
    print('baked %d faces into %s' % (len(data), game.split('/')[-1]))
EOF
fi

# optional: family voice recordings for Christmas Bingo (1.mp3 … 90.mp3). APK only.
if [ -n "${VOICES_DIR:-}" ]; then
  python3 - "$VOICES_DIR" "$OUT/assets/games" <<'PYEOF'
import sys, glob, os, base64, json
vdir, gdir = sys.argv[1], sys.argv[2]
v = {}
for n in range(1, 91):
    f = os.path.join(vdir, '%d.mp3' % n)
    if os.path.exists(f): v[n] = 'data:audio/mpeg;base64,' + base64.b64encode(open(f, 'rb').read()).decode()
cf = os.path.join(vdir, 'calls.json')
calls = json.load(open(cf)) if os.path.exists(cf) else {}
for game in glob.glob(gdir + '/**/*.html', recursive=True):
    src = open(game).read()
    if 'const PRESET_VOICES = {};' in src:
        src = src.replace('const PRESET_VOICES = {};', 'const PRESET_VOICES = ' + json.dumps(v) + ';')
        src = src.replace('const PRESET_CALLS = {};', 'const PRESET_CALLS = ' + json.dumps(calls, ensure_ascii=False).replace('</', '<\\/') + ';')
        open(game, 'w').write(src)
        print('baked %d voices and %d calls into %s' % (len(v), len(calls), os.path.relpath(game, gdir)))
PYEOF
fi

# optional: character voices (name.mp3 files) for a game that has `const GAME_VOICES = {};`. APK only.
if [ -n "${GAME_VOICES_DIR:-}" ]; then
  python3 - "$GAME_VOICES_DIR" "$OUT/assets/games" <<'PYEOF'
import sys, glob, os, base64, json
vdir, gdir = sys.argv[1], sys.argv[2]
v = {os.path.basename(f)[:-4]: 'data:audio/mpeg;base64,' + base64.b64encode(open(f, 'rb').read()).decode() for f in sorted(glob.glob(vdir + '/*.mp3'))}
for game in glob.glob(gdir + '/**/*.html', recursive=True):
    src = open(game).read()
    if 'const GAME_VOICES = {};' in src:
        open(game, 'w').write(src.replace('const GAME_VOICES = {};', 'const GAME_VOICES = ' + json.dumps(v) + ';'))
        print('baked %d voices into %s' % (len(v), os.path.relpath(game, gdir)))
PYEOF
fi

# compile
aapt package -f -m -J "$OUT/gen" -M "$OUT/AndroidManifest.xml" -S "$OUT/res" -A "$OUT/assets" \
  -I "$ANDROID_JAR" -F "$OUT/unsigned.apk" -0 html -0 js -0 png
javac -nowarn -Xlint:-options -source 8 -target 8 -bootclasspath "$ANDROID_JAR" -d "$OUT/classes" \
  $(find src "$OUT/gen" -name '*.java')
dalvik-exchange --dex --output="$OUT/classes.dex" "$OUT/classes"
(cd "$OUT" && aapt add -f unsigned.apk classes.dex >/dev/null)
zipalign -f 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"

# sign
if [ ! -f "$KS" ]; then
  echo "Creating signing key $KS (keep it safe: updates need the same key)"
  keytool -genkeypair -keystore "$KS" -storepass arcade-kids -keypass arcade-kids -alias arcade \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=My Game Arcade" >/dev/null 2>&1
fi
apksigner sign --ks "$KS" --ks-pass pass:arcade-kids --key-pass pass:arcade-kids --ks-key-alias arcade \
  --out "$OUT/$APK_NAME.apk" "$OUT/aligned.apk"
apksigner verify "$OUT/$APK_NAME.apk"
echo "Built $(pwd)/$OUT/$APK_NAME.apk (version 1.$VERSION)"

# optional: Google Play app bundle from the same staged files
if [ -n "${AAB:-}" ]; then APK_NAME=$APK_NAME ARCADE_KEYSTORE=$KS ./build-aab.sh; fi
