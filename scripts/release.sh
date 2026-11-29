#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '\n\r' < "$ROOT/VERSION")"
BUILD_ARCH="${BUILD_ARCH:-$(uname -m)}"
SIGNING_IDENTITY="${SIGNING_IDENTITY:--}"
NOTARIZE="${NOTARIZE:-0}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'Invalid VERSION' >&2; exit 1; }
[[ "$BUILD_ARCH" == arm64 || "$BUILD_ARCH" == x86_64 ]] || { echo 'Unsupported BUILD_ARCH' >&2; exit 1; }
[[ "$NOTARIZE" == 0 || "$NOTARIZE" == 1 ]] || { echo 'NOTARIZE must be 0 or 1' >&2; exit 1; }
if [[ "$NOTARIZE" == 1 && ( "$SIGNING_IDENTITY" == - || -z "${NOTARY_PROFILE:-}" ) ]]; then
    echo 'Notarization requires SIGNING_IDENTITY and a NOTARY_PROFILE configured in your keychain.' >&2
    exit 1
fi
BUILD_ARCH="$BUILD_ARCH" SIGNING_IDENTITY="$SIGNING_IDENTITY" "$ROOT/build.sh"
python3 "$ROOT/Tests/test_bundle.py" "$ROOT/LocalFlow.app"
mkdir -p "$ROOT/dist"
STAGING="$(mktemp -d "$ROOT/dist/stage.XXXXXX")"
trap 'python3 -c '\''import shutil,sys; shutil.rmtree(sys.argv[1])'\'' "$STAGING"' EXIT
cp -R "$ROOT/LocalFlow.app" "$STAGING/LocalFlow.app"
cp "$ROOT/LICENSE" "$ROOT/THIRD_PARTY_NOTICES.txt" "$ROOT/Docs/ReleaseNotes.md" "$STAGING/"
SUFFIX=development
if [[ "$NOTARIZE" == 1 ]]; then SUFFIX=notarized; fi
ZIP="$ROOT/dist/LocalFlow-v$VERSION-$BUILD_ARCH-$SUFFIX.zip"
ditto -c -k --sequesterRsrc "$STAGING" "$ZIP"
if [[ "$NOTARIZE" == 1 ]]; then
    xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$STAGING/LocalFlow.app"
    xcrun stapler validate "$STAGING/LocalFlow.app"
    ditto -c -k --sequesterRsrc "$STAGING" "$ZIP"
fi
(cd "$ROOT/dist" && shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256")
echo "Packaged $ZIP"
