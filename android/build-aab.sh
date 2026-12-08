#!/usr/bin/env bash
# Makes a Google Play Android App Bundle (.aab) from the files android/build.sh just staged in build/.
# Normally run for you by:   SINGLE_GAME=dart-face AAB=1 ARCADE_KEYSTORE=/path/arcade.keystore android/build.sh
#
# No Gradle and no bundletool needed: aapt2 (Ubuntu package "aapt", which ships /usr/bin/aapt2) builds the
# protobuf-format manifest/resources that bundles use, and this script lays out the bundle zip itself:
#   BundleConfig.pb  base/manifest/AndroidManifest.xml  base/resources.pb  base/res/...  base/assets/...  base/dex/classes.dex
# It is signed with jarsigner using the same keystore as the APK (for Play this is the *upload key*).
#
# Check:  android/build-aab.sh --check build/<Name>.aab   rebuilds a universal APK from the bundle with
#         aapt2 convert and prints package / versionCode / targetSdk / whether assets/games/index.html is inside.
#         If you have Google's bundletool, also run:  java -jar bundletool.jar validate --bundle=build/<Name>.aab
set -euo pipefail
cd "$(dirname "$0")"
ANDROID_JAR=/usr/lib/android-sdk/platforms/android-23/android.jar
KS=${ARCADE_KEYSTORE:-$PWD/arcade.keystore}
OUT=build
# Version written into BundleConfig.pb. Play uses it to pick bundletool behaviour; keep it a real release.
BUNDLETOOL_VERSION=1.17.2

check() {
  local aab=$1 t; t=$(mktemp -d)
  python3 -I - "$aab" "$t/proto.apk" "$t/classes.dex" <<'PYEOF'
import sys, zipfile
aab, out, dex = sys.argv[1:4]
z = zipfile.ZipFile(aab); names = z.namelist()
need = ['BundleConfig.pb', 'base/manifest/AndroidManifest.xml', 'base/resources.pb', 'base/dex/classes.dex',
        'base/assets/games/index.html']
miss = [n for n in need if n not in names]
if miss: sys.exit('bundle is missing: ' + ', '.join(miss))
bad = [n for n in names if not (n.startswith(('base/', 'META-INF/')) or n == 'BundleConfig.pb')]
if bad: sys.exit('unexpected entries: ' + ', '.join(bad))
# a proto-format APK = the base module without the folder prefix (manifest at the root, dex left out)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as o:
    for n in names:
        if not n.startswith('base/') or n.endswith('/'): continue
        r = n[5:]
        if r.startswith('dex/'): open(dex, 'wb').write(z.read(n)); continue
        if r.startswith('manifest/'): r = 'AndroidManifest.xml'
        o.writestr(r, z.read(n))
print('layout ok: %d entries' % len(names))
PYEOF
  aapt2 convert --output-format binary -o "$t/universal.apk" "$t/proto.apk"
  (cd "$t" && zip -q universal.apk classes.dex)
  aapt dump badging "$t/universal.apk" | grep -E "^package:|^sdkVersion|^targetSdkVersion|^application-label:"
  unzip -l "$t/universal.apk" | grep -q ' assets/games/index.html$' && echo "assets/games/index.html: present"
  jarsigner -verify "$aab" 2>&1 | grep -v '^Picked up' | head -3
  rm -rf "$t"
}
if [ "${1:-}" = "--check" ]; then check "$2"; exit; fi

NAME=${APK_NAME:?run via android/build.sh with AAB=1 (needs the staged build/ folder)}
B="$OUT/aab"; rm -rf "$B" && mkdir -p "$B"

# 1. resources -> protobuf format (manifest, resources.pb, res/) + assets
aapt2 compile --dir "$OUT/res" -o "$B/res.zip"
aapt2 link --proto-format -o "$B/base-proto.apk" -I "$ANDROID_JAR" \
  --manifest "$OUT/AndroidManifest.xml" -A "$OUT/assets" "$B/res.zip"

# 2. lay out the bundle zip
python3 -I - "$B/base-proto.apk" "$OUT/classes.dex" "$B/unsigned.aab" "$BUNDLETOOL_VERSION" <<'PYEOF'
import sys, zipfile
src, dex, out, btv = sys.argv[1:5]
def ld(b):  # protobuf length-delimited field helper (varint length)
    n = len(b); v = b''
    while True:
        x = n & 0x7f; n >>= 7
        v += bytes([x | (0x80 if n else 0)])
        if not n: return v + b
# BundleConfig { bundletool (1) { version (2): btv } }
config = b'\x0a' + ld(b'\x12' + ld(btv.encode()))
s = zipfile.ZipFile(src)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('BundleConfig.pb', config)
    for n in sorted(s.namelist()):
        if n.endswith('/'): continue
        dst = 'base/manifest/AndroidManifest.xml' if n == 'AndroidManifest.xml' else 'base/' + n
        z.writestr(dst, s.read(n))
    z.write(dex, 'base/dex/classes.dex')
PYEOF

# 3. sign with the upload key (jarsigner, as Play expects for bundles)
if [ ! -f "$KS" ]; then echo "No keystore at $KS (set ARCADE_KEYSTORE)"; exit 1; fi
jarsigner -keystore "$KS" -storepass arcade-kids -keypass arcade-kids -sigalg SHA256withRSA -digestalg SHA-256 \
  -signedjar "$OUT/$NAME.aab" "$B/unsigned.aab" arcade >/dev/null
check "$OUT/$NAME.aab"
echo "Built $(pwd)/$OUT/$NAME.aab"
