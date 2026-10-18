#!/usr/bin/env bash
# Build and sign the APK manually
# Usage: ./build-sign.sh

set -e

ANDROID_SDK="C:/Users/LeRuby/AppData/Local/Android/Sdk"
D8_JAR="$ANDROID_SDK/build-tools/28.0.3/lib/d8.jar"
APKSIGNER_JAR="$ANDROID_SDK/build-tools/28.0.3/lib/apksigner.jar"
ZIPALIGN="$ANDROID_SDK/build-tools/37.0.0/zipalign.exe"
ANDROID_JAR="$ANDROID_SDK/platforms/android-34/android.jar"
KEYSTORE="$HOME/.android/debug.keystore"
KS_PASS="android"
KEY_ALIAS="androiddebugkey"
KEY_PASS="android"

OUT_DIR="C:/Temp"
RESOURCES_AP="target/auto-tapping-android-1.0.0-SNAPSHOT.ap_"
UNSIGNED="target/autotap-unsigned.apk"
ALIGNED="$OUT_DIR/autotap-aligned.apk"
SIGNED="$OUT_DIR/autotap-signed.apk"

echo "==> Building (compile + resources)..."
mvn package -q -Dandroid.sdk.path="$ANDROID_SDK"

echo "==> Converting classes to DEX..."
java -cp "$ANDROID_SDK/build-tools/28.0.3/lib/dx.jar" com.android.dx.command.Main \
  --dex \
  --output=target/classes.dex \
  target/classes/

echo "==> Packaging APK (resources + dex)..."
cp "$RESOURCES_AP" "$UNSIGNED"
python -c "
import zipfile, shutil
shutil.copy('$RESOURCES_AP', '$UNSIGNED')
with zipfile.ZipFile('$UNSIGNED', 'a') as z:
    z.write('target/classes.dex', 'classes.dex')
"

echo "==> Aligning..."
"$ZIPALIGN" -f 4 "$UNSIGNED" "$ALIGNED"

echo "==> Signing..."
java -jar "$APKSIGNER_JAR" sign \
  --ks "$KEYSTORE" \
  --ks-pass "pass:$KS_PASS" \
  --ks-key-alias "$KEY_ALIAS" \
  --key-pass "pass:$KEY_PASS" \
  --out "$SIGNED" \
  "$ALIGNED"

echo "==> Verifying..."
java -jar "$APKSIGNER_JAR" verify --verbose "$SIGNED" 2>&1 | head -5

echo ""
echo "Done! APK: $SIGNED"
ls -lh "$SIGNED"
