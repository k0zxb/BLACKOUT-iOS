#!/bin/bash
# Packages the unsigned Release build as out/ipa/BLACKOUT.ipa for sideloading tools, which re-sign it.
set -euo pipefail
app=out/dd/Build/Products/Release-iphoneos/Blackout.app
id=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$app/Info.plist")

# An ad hoc signature carries the App Group entitlement, so the tool knows to request it. Extension first, then the app.
sign() {
  sed "s/\$(BLACKOUT_BUNDLE_ID)/$id/" "Config/$2.entitlements" > "out/$2.entitlements"
  codesign --force --sign - --entitlements "out/$2.entitlements" "$1"
}
sign "$app/PlugIns/BlackoutWidget.appex" BlackoutWidget
sign "$app" Blackout
codesign --verify --deep --strict "$app"
codesign -d --entitlements - "$app" 2>/dev/null | grep -q "group.$id"

rm -rf out/Payload out/ipa
mkdir -p out/Payload out/ipa
cp -R "$app" out/Payload/
(cd out && zip -qry ipa/BLACKOUT.ipa Payload)
ls -lh out/ipa
