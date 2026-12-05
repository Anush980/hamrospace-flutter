#!/bin/sh
# Run from the project root (the folder with pubspec.yaml):  sh tools/apply_branding.sh
# Installs the HamroSpace icon, launch screen and app name into android/.
set -e
RES=android/app/src/main/res
MANIFEST=android/app/src/main/AndroidManifest.xml

[ -d android ] || { echo "No android/ folder. Run: flutter create --platforms android ."; exit 1; }

# remove Flutter's default icons (png or webp) so ours are used
find "$RES" -name 'ic_launcher*' -delete 2>/dev/null || true
cp -R android_branding/res/. "$RES"/

# notification icon for future push notifications
mkdir -p "$RES/drawable"
cp assets/branding/notification-icon-96.png "$RES/drawable/ic_notification.png"

# app name + icon references
sed -i 's/android:label="[^"]*"/android:label="HamroSpace"/' "$MANIFEST"
sed -i 's/android:icon="[^"]*"/android:icon="@mipmap\/ic_launcher"/' "$MANIFEST"
grep -q 'android:roundIcon' "$MANIFEST" || \
  sed -i 's/android:icon="@mipmap\/ic_launcher"/android:icon="@mipmap\/ic_launcher" android:roundIcon="@mipmap\/ic_launcher_round"/' "$MANIFEST"

echo "Branding applied. Uninstall the old app from the phone, then: flutter clean && flutter run"
