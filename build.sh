#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
MOD="$ROOT/module"
OUT="$ROOT/out"
TOOLS="$ROOT/tools"
APK_OUT="$ROOT/PAS-v1.0.apk"

# Locate Android SDK
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/opt/android-sdk}}"
if [ ! -d "$SDK" ]; then
  echo "Error: Android SDK not found. Set ANDROID_HOME or ANDROID_SDK_ROOT." >&2
  exit 1
fi

BT="$(find "$SDK/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
ANDROID_JAR="$(find "$SDK/platforms" -mindepth 2 -maxdepth 2 -name android.jar | sort -V | tail -n 1)"

if [ -z "$BT" ] || [ ! -f "$ANDROID_JAR" ]; then
  echo "Error: Could not find build-tools or android.jar inside $SDK" >&2
  exit 1
fi

mkdir -p "$TOOLS"

# Download compileOnly dependencies if missing
API_102_JAR="$TOOLS/api-102.jar"
if [ ! -f "$API_102_JAR" ]; then
  echo "Fetching libxposed API 102..."
  (curl -fsSL "https://repo.maven.apache.org/maven2/io/github/libxposed/api/102.0.0/api-102.0.0.aar" -o "$TOOLS/api-102.aar" \
    || curl -fsSL "https://maven.aliyun.com/repository/central/io/github/libxposed/api/102.0.0/api-102.0.0.aar" -o "$TOOLS/api-102.aar")
  python3 -c "import zipfile; z=zipfile.ZipFile('$TOOLS/api-102.aar'); open('$API_102_JAR','wb').write(z.read('classes.jar'))"
fi

XPOSED_82_JAR="$TOOLS/xposed-api-82.jar"
if [ ! -f "$XPOSED_82_JAR" ]; then
  echo "Fetching legacy Xposed API 82..."
  (curl -fsSL "https://api.xposed.info/de/robv/android/xposed/api/82/api-82.jar" -o "$XPOSED_82_JAR" \
    || curl -fsSL "https://repo.maven.apache.org/maven2/de/robv/android/xposed/api/82/api-82.jar" -o "$XPOSED_82_JAR" \
    || curl -fsSL "https://maven.aliyun.com/repository/central/de/robv/android/xposed/api/82/api-82.jar" -o "$XPOSED_82_JAR")
fi

# Keystore configuration (override via env vars for release builds)
KS="${KEYSTORE_PATH:-$TOOLS/pas-debug.jks}"
KS_PASS="${KEYSTORE_PASS:-android}"
KEY_PASS="${KEY_PASS:-android}"
KEY_ALIAS="${KEY_ALIAS:-pas}"

rm -rf "$OUT"
mkdir -p "$OUT/gen" "$OUT/obj" "$OUT/dex" "$OUT/apk"

echo "1) Compiling resources..."
"$BT/aapt2" compile --dir "$MOD/res" -o "$OUT/compiled_res.zip"

echo "2) Linking resources + manifest (minSdk 21)..."
"$BT/aapt2" link \
  -o "$OUT/apk/base.apk" \
  -I "$ANDROID_JAR" \
  --manifest "$MOD/AndroidManifest.xml" \
  -R "$OUT/compiled_res.zip" \
  --auto-add-overlay \
  --java "$OUT/gen" \
  --min-sdk-version 21 \
  --target-sdk-version 36

echo "3) Compiling Java sources (API 102 + Legacy API 82 compileOnly)..."
javac -source 8 -target 8 -encoding UTF-8 -Xlint:-options \
  -cp "$API_102_JAR:$XPOSED_82_JAR:$ANDROID_JAR" \
  -d "$OUT/obj" \
  $(find "$MOD/src" "$OUT/gen" -name '*.java' | sort)

echo "4) Dexing with D8 (compileOnly jars excluded)..."
"$BT/d8" \
  --min-api 21 \
  --lib "$ANDROID_JAR" \
  --classpath "$API_102_JAR" \
  --classpath "$XPOSED_82_JAR" \
  --output "$OUT/dex" \
  $(find "$OUT/obj" -name '*.class' | sort)

echo "5) Packing APK + META-INF/xposed + assets/xposed_init..."
python3 - "$OUT" "$MOD" <<'PY'
import sys, zipfile, os
out, mod = sys.argv[1], sys.argv[2]
src = os.path.join(out, 'apk', 'base.apk')
dst = os.path.join(out, 'unsigned.apk')
with zipfile.ZipFile(src) as zin, zipfile.ZipFile(dst, 'w') as zout:
    for item in zin.infolist():
        data = zin.read(item.filename)
        zout.writestr(item, data)
    zout.write(os.path.join(out, 'dex', 'classes.dex'), 'classes.dex',
               compress_type=zipfile.ZIP_DEFLATED)
    meta = os.path.join(mod, 'meta-inf', 'META-INF', 'xposed')
    for name in ('java_init.list', 'module.prop', 'scope.list'):
        zout.write(os.path.join(meta, name), 'META-INF/xposed/' + name,
                   compress_type=zipfile.ZIP_DEFLATED)
    legacy = os.path.join(mod, 'assets', 'xposed_init')
    zout.write(legacy, 'assets/xposed_init', compress_type=zipfile.ZIP_DEFLATED)
PY

echo "6) Aligning APK..."
"$BT/zipalign" -f -p 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"

echo "7) Signing APK (v1 + v2 + v3)..."
if [ ! -f "$KS" ]; then
  keytool -genkeypair -v -keystore "$KS" \
    -alias "$KEY_ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass "$KS_PASS" -keypass "$KEY_PASS" \
    -dname "CN=PAS, OU=MezieneDZ, O=PAS, L=DZ, S=DZ, C=DZ" >/dev/null 2>&1
fi

"$BT/apksigner" sign \
  --ks "$KS" \
  --ks-pass "pass:$KS_PASS" \
  --key-pass "pass:$KEY_PASS" \
  --ks-key-alias "$KEY_ALIAS" \
  --min-sdk-version 21 \
  --v1-signing-enabled true \
  --v2-signing-enabled true \
  --v3-signing-enabled true \
  --v4-signing-enabled false \
  --out "$APK_OUT" \
  "$OUT/aligned.apk"

ls -lh "$APK_OUT"
echo "BUILD OK"
