#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

TFL_VERSION=2.17.0

TF_COMMIT=$(pod spec cat TensorFlowLiteSwift --version="$TFL_VERSION" | jq -r '.source.commit')
[[ "$TF_COMMIT" =~ ^[0-9a-f]{40}$ ]] || { echo "bad TF_COMMIT: '$TF_COMMIT'"; exit 1; }
echo "Pinned commit: $TF_COMMIT"

API="https://api.github.com/repos/tensorflow/tensorflow/contents/tensorflow/lite/swift"
rm -rf Sources/TensorFlowLite && mkdir -p Sources/TensorFlowLite
curl -fsSL "$API/Sources?ref=$TF_COMMIT" \
  | jq -r '.[] | select(.name | endswith(".swift")) | .download_url' \
  | while read -r u; do
      echo "  $(basename "$u")"
      curl -fsSL "$u" -o "Sources/TensorFlowLite/$(basename "$u")"
    done

RAW="https://raw.githubusercontent.com/tensorflow/tensorflow/$TF_COMMIT"
curl -fsSL "$RAW/tensorflow/lite/swift/PrivacyInfo.xcprivacy" -o Sources/TensorFlowLite/PrivacyInfo.xcprivacy
curl -fsSL "$RAW/LICENSE" -o LICENSE

echo "Swift sources: $(ls Sources/TensorFlowLite/*.swift | wc -l | tr -d ' ') files @ $TF_COMMIT"

WORK=/tmp/tflitec

URL=$(pod spec cat TensorFlowLiteC --version="$TFL_VERSION" | jq -r '.source.http')
echo "Downloading $URL"
rm -rf "$WORK" Frameworks && mkdir -p "$WORK" Frameworks
curl -fL "$URL" -o "$WORK/tflitec.tar.gz"
tar -xzf "$WORK/tflitec.tar.gz" -C "$WORK"

echo "--- extracted layout ---"
find "$WORK" -maxdepth 4 -type d \( -name '*.xcframework' -o -name '*.framework' \) \
  | sed "s|$WORK/||"
echo "-----------------------"

XCFWS=$(find "$WORK" -maxdepth 4 -type d -name '*.xcframework')

if [ -z "$XCFWS" ]; then
  echo "Error: No .xcframework directories found in extracted archive."
  exit 1
fi

while IFS= read -r f; do
  echo "Copying $(basename "$f")"
  cp -R "$f" Frameworks/
done <<< "$XCFWS"

# Fix missing/corrupt Info.plist files
add_missing_plists() {
  echo "Fixing framework slices..."
  for xcf in Frameworks/*.xcframework; do
    [ -d "$xcf" ] || continue
    name=$(basename "$xcf" .xcframework)
    for slice in "$xcf"/*/; do
      fw="$slice$name.framework"
      [ -d "$fw" ] || continue

      # Check if Info.plist is missing or invalid XML/plist
      if ! plutil -s "$fw/Info.plist" 2>/dev/null; then
        case "$slice" in
          *simulator*) plat=iPhoneSimulator ;;
          *) plat=iPhoneOS ;;
        esac

        printf '<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>%s</string>
  <key>CFBundleIdentifier</key><string>org.tensorflow.%s</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>%s</string>
  <key>CFBundlePackageType</key><string>FMWK</string>
  <key>CFBundleShortVersionString</key><string>%s</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>MinimumOSVersion</key><string>15.0</string>
  <key>CFBundleSupportedPlatforms</key><array><string>%s</string></array>
</dict>
</plist>
' "$name" "$name" "$name" "$TFL_VERSION" "$plat" > "$fw/Info.plist"

        plutil -lint "$fw/Info.plist"
      else
        echo "  Existing valid Info.plist retained: $fw/Info.plist"
      fi
    done
  done
}

add_missing_plists

echo "--- result ---"
ls -1 Frameworks
