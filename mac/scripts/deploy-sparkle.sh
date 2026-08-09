#!/usr/bin/env bash
# Build, notarize, Sparkle-sign, and publish GraffitiMac to GitHub Releases.
# Requires: Xcode, Developer ID, notarytool credentials, gh, Sparkle tools.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
MAC_DIR="$ROOT/mac"
PROJ="$MAC_DIR/GraffitiMac/GraffitiMac.xcodeproj"
SCHEME="GraffitiMac"
APPCAST="$MAC_DIR/appcast.xml"
REPO="ttscoff/graffitimoe"
SPARKLE_ACCOUNT="${SPARKLE_ACCOUNT:-moe.graffiti.mac}"

usage() {
  cat <<'EOF'
Usage: deploy-sparkle.sh [version] [notes]

  version  Marketing version (default: bump patch from MARKETING_VERSION)
  notes    GitHub release body (default: "GraffitiMac release vX.Y.Z")

Env:
  DEVELOPER_ID_APP          codesign identity (auto-detected if unset)
  DEVELOPMENT_TEAM          Apple Team ID (optional)
  NOTARY_PROFILE            notarytool keychain profile (default: graffiti-notary)
  SPARKLE_BIN               Sparkle tools directory (.../Sparkle/bin)
  SPARKLE_ACCOUNT           Keychain account for EdDSA (default: moe.graffiti.mac)
  SPARKLE_PRIVATE_KEY_FILE  optional private key file (from generate_keys -x)
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

CURRENT="$(grep -E 'MARKETING_VERSION = ' "$PROJ/project.pbxproj" | head -1 | sed -E 's/.*= ([0-9.]+);/\1/')"
BUILD="$(grep -E 'CURRENT_PROJECT_VERSION = ' "$PROJ/project.pbxproj" | head -1 | sed -E 's/.*= ([0-9]+);/\1/')"
if [[ ! "$CURRENT" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Could not parse MARKETING_VERSION (got: $CURRENT)" >&2
  exit 1
fi
if [[ ! "$BUILD" =~ ^[0-9]+$ ]]; then
  echo "Could not parse CURRENT_PROJECT_VERSION (got: $BUILD)" >&2
  exit 1
fi

VERSION="${1:-}"
NOTES="${2:-}"
if [[ -z "$VERSION" ]]; then
  IFS=. read -r MA MI PA <<<"$CURRENT"
  VERSION="$MA.$MI.$((PA + 1))"
fi
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Invalid version: $VERSION" >&2
  exit 1
fi
NEW_BUILD=$((BUILD + 1))
TAG="mac-v$VERSION"
if [[ -z "$NOTES" ]]; then
  NOTES="GraffitiMac $VERSION"
fi

find_sparkle_bin() {
  if [[ -n "${SPARKLE_BIN:-}" && -x "${SPARKLE_BIN}/generate_appcast" ]]; then
    echo "$SPARKLE_BIN"
    return
  fi
  local found
  found="$(find "$HOME/Library/Developer/Xcode/DerivedData" -path '*/artifacts/sparkle/Sparkle/bin/generate_appcast' 2>/dev/null | head -1 || true)"
  if [[ -n "$found" ]]; then
    dirname "$found"
    return
  fi
  echo "Sparkle tools not found. Set SPARKLE_BIN to .../Sparkle/bin (from SPM artifacts)." >&2
  exit 1
}

SPARKLE_BIN="$(find_sparkle_bin)"
echo "Using Sparkle tools: $SPARKLE_BIN"
echo "Releasing GraffitiMac $CURRENT ($BUILD) -> $VERSION ($NEW_BUILD) tag $TAG"

sed -i.bak -E "s/MARKETING_VERSION = $CURRENT;/MARKETING_VERSION = $VERSION;/g" "$PROJ/project.pbxproj"
sed -i.bak -E "s/CURRENT_PROJECT_VERSION = $BUILD;/CURRENT_PROJECT_VERSION = $NEW_BUILD;/g" "$PROJ/project.pbxproj"
rm -f "$PROJ/project.pbxproj.bak"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$MAC_DIR/GraffitiMac/Resources/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $NEW_BUILD" "$MAC_DIR/GraffitiMac/Resources/Info.plist"

IDENTITY="${DEVELOPER_ID_APP:-}"
if [[ -z "$IDENTITY" ]]; then
  IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1 || true)"
fi
if [[ -z "$IDENTITY" ]]; then
  echo "Set DEVELOPER_ID_APP to your Developer ID Application identity." >&2
  exit 1
fi
echo "Codesigning with: $IDENTITY"

ARCHIVE_DIR="$(mktemp -d)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$ARCHIVE_DIR" "$STAGE"' EXIT

ARCHIVE_PATH="$ARCHIVE_DIR/GraffitiMac.xcarchive"
xcodebuild archive \
  -project "$PROJ" \
  -scheme "$SCHEME" \
  -configuration Release \
  -archivePath "$ARCHIVE_PATH" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$IDENTITY" \
  DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-}" \
  OTHER_CODE_SIGN_FLAGS="--timestamp"

APP_SRC="$ARCHIVE_PATH/Products/Applications/GraffitiMac.app"
if [[ ! -d "$APP_SRC" ]]; then
  echo "Archive did not produce GraffitiMac.app" >&2
  exit 1
fi

codesign --force --deep --options runtime --timestamp --sign "$IDENTITY" "$APP_SRC"

NOTARY_PROFILE="${NOTARY_PROFILE:-graffiti-notary}"
ZIP_FOR_NOTARY="$STAGE/GraffitiMac-notarize.zip"
ditto -c -k --keepParent "$APP_SRC" "$ZIP_FOR_NOTARY"
xcrun notarytool submit "$ZIP_FOR_NOTARY" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP_SRC"

ASSET_ZIP="$STAGE/GraffitiMac.zip"
VERSIONED_ZIP="$STAGE/GraffitiMac-$VERSION.zip"
ditto -c -k --keepParent "$APP_SRC" "$ASSET_ZIP"
cp "$ASSET_ZIP" "$VERSIONED_ZIP"

UPDATES_DIR="$STAGE/updates"
mkdir -p "$UPDATES_DIR"
cp "$ASSET_ZIP" "$UPDATES_DIR/GraffitiMac.zip"

DOWNLOAD_PREFIX="https://github.com/$REPO/releases/download/$TAG/"
if [[ -n "${SPARKLE_PRIVATE_KEY_FILE:-}" ]]; then
  "$SPARKLE_BIN/generate_appcast" \
    --ed-key-file "$SPARKLE_PRIVATE_KEY_FILE" \
    --download-url-prefix "$DOWNLOAD_PREFIX" \
    "$UPDATES_DIR"
else
  KEY_TMP="$STAGE/sparkle-ed25519.txt"
  "$SPARKLE_BIN/generate_keys" --account "$SPARKLE_ACCOUNT" -x "$KEY_TMP"
  "$SPARKLE_BIN/generate_appcast" \
    --ed-key-file "$KEY_TMP" \
    --download-url-prefix "$DOWNLOAD_PREFIX" \
    "$UPDATES_DIR"
  rm -f "$KEY_TMP"
fi

if [[ -f "$UPDATES_DIR/appcast.xml" ]]; then
  cp "$UPDATES_DIR/appcast.xml" "$APPCAST"
else
  echo "generate_appcast did not write appcast.xml" >&2
  exit 1
fi

cd "$ROOT"
git add "$APPCAST" \
  "$MAC_DIR/GraffitiMac/Resources/Info.plist" \
  "$PROJ/project.pbxproj"
if ! git diff --cached --quiet; then
  git commit -m "$(cat <<EOF
Release GraffitiMac $VERSION.

@changed **GraffitiMac** version to $VERSION (build $NEW_BUILD)
EOF
)"
fi

git push origin HEAD

if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
  gh release delete "$TAG" --repo "$REPO" --yes || true
  sleep 1
fi

gh release create "$TAG" \
  --repo "$REPO" \
  --title "GraffitiMac $VERSION" \
  --notes "$NOTES" \
  "$ASSET_ZIP" \
  "$VERSIONED_ZIP" \
  "$APPCAST"

echo
echo "Done: $TAG"
echo "  download: https://github.com/$REPO/releases/latest/download/GraffitiMac.zip"
echo "  appcast:  https://github.com/$REPO/releases/latest/download/appcast.xml"
