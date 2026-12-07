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
#   ARCADE_KEYSTORE=/path     -> signing key (default: android/arcade.keystore, git-ignored).
#                                Keep the same key so updates install over the old app.
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$(cd .. && pwd)
ANDROID_JAR=/usr/lib/android-sdk/platforms/android-23/android.jar
KS=${ARCADE_KEYSTORE:-$PWD/arcade.keystore}
OUT=build
rm -rf "$OUT" && mkdir -p "$OUT"/{assets,res,classes,gen}

# version number follows the arcade version, so every new game is an upgrade
VERSION=$(grep -o 'ARCADE_VERSION = [0-9]*' "$ROOT/games/list.js" | grep -o '[0-9]*$')
APP_BUILD=1   # bump when only the app wrapper changes (no new games)
CODE=$((VERSION * 100 + APP_BUILD))
sed -e "s/android:versionCode=\"[0-9]*\"/android:versionCode=\"$CODE\"/" \
    -e "s/android:versionName=\"[^\"]*\"/android:versionName=\"1.$VERSION\"/" AndroidManifest.xml > "$OUT/AndroidManifest.xml"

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
  --out "$OUT/MyGameArcade.apk" "$OUT/aligned.apk"
apksigner verify "$OUT/MyGameArcade.apk"
echo "Built $(pwd)/$OUT/MyGameArcade.apk (version 1.$VERSION)"
