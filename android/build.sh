#!/bin/bash
# Build pocket-tools.apk without Gradle.
# Requires: JDK 17 and Android SDK with platforms;android-34 + build-tools;34.0.0
# Usage: ANDROID_SDK_ROOT=/path/to/sdk ./build.sh [output.apk]
set -euo pipefail
cd "$(dirname "$0")"

SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
BT="$SDK/build-tools/34.0.0"
ANDROID_JAR="$SDK/platforms/android-34/android.jar"
OUT="${1:-$PWD/pocket-tools.apk}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Web app comes from the repo root index.html (single source of truth).
mkdir -p "$WORK/assets"
cp ../index.html "$WORK/assets/index.html"

# 1. Compile resources and link the APK skeleton (manifest + assets).
"$BT/aapt2" compile --dir app/src/main/res -o "$WORK/res.zip"
"$BT/aapt2" link \
  -o "$WORK/unsigned.apk" \
  -I "$ANDROID_JAR" \
  --manifest app/src/main/AndroidManifest.xml \
  -A "$WORK/assets" \
  --min-sdk-version 24 \
  --target-sdk-version 34 \
  --version-code 1 \
  --version-name 1.0 \
  "$WORK/res.zip"

# 2. Compile Java and convert to dex.
mkdir -p "$WORK/classes" "$WORK/dex"
javac -encoding UTF-8 -source 8 -target 8 -bootclasspath "$ANDROID_JAR" \
  -d "$WORK/classes" \
  app/src/main/java/com/xtx/pockettools/MainActivity.java
"$BT/d8" --lib "$ANDROID_JAR" --min-api 24 \
  --output "$WORK/dex" \
  "$WORK/classes/com/xtx/pockettools/"*.class

# 3. Add classes.dex, align, sign with a debug key.
(cd "$WORK/dex" && zip -q "$WORK/unsigned.apk" classes.dex)
"$BT/zipalign" -f 4 "$WORK/unsigned.apk" "$WORK/aligned.apk"

KEYSTORE="${DEBUG_KEYSTORE:-$HOME/.android/debug.keystore}"
if [ ! -f "$KEYSTORE" ]; then
  mkdir -p "$(dirname "$KEYSTORE")"
  keytool -genkeypair -v -keystore "$KEYSTORE" -storepass android \
    -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 \
    -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
fi
"$BT/apksigner" sign --ks "$KEYSTORE" --ks-pass pass:android \
  --key-pass pass:android --out "$OUT" "$WORK/aligned.apk"
"$BT/apksigner" verify --verbose "$OUT"
echo "Built: $OUT"
