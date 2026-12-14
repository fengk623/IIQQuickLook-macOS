#!/bin/zsh
set -euo pipefail

REPO="fengk623/IIQQuickLook-macOS"
ASSET_NAME="IIQQuickLook-macOS-arm64.zip"
DOWNLOAD_URL="https://github.com/${REPO}/releases/latest/download/${ASSET_NAME}"
DEST_APP="/Applications/IIQQuickLook.app"

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Error: IIQQuickLook is for macOS only." >&2
    exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading latest IIQQuickLook release..."
curl -fSL "$DOWNLOAD_URL" -o "$TMP_DIR/$ASSET_NAME"

echo "Extracting..."
ditto -x -k "$TMP_DIR/$ASSET_NAME" "$TMP_DIR/extracted"

SRC_APP="$(find "$TMP_DIR/extracted" -maxdepth 2 -name "IIQQuickLook.app" -type d | head -n 1)"
if [[ -z "$SRC_APP" ]]; then
    echo "Error: IIQQuickLook.app not found inside archive." >&2
    exit 1
fi

echo "Installing to $DEST_APP..."
rm -rf "$DEST_APP"
cp -R "$SRC_APP" "$DEST_APP"
xattr -rd com.apple.quarantine "$DEST_APP" 2>/dev/null || true

echo "Registering Quick Look extensions..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST_APP"
pluginkit -a "$DEST_APP/Contents/PlugIns/IIQThumbnailExtension.appex"
pluginkit -a "$DEST_APP/Contents/PlugIns/IIQPreviewExtension.appex"
pluginkit -e use -i com.local.IIQQuickLook.ThumbnailExtension
pluginkit -e use -i com.local.IIQQuickLook.PreviewExtension

# Restart only Quick Look daemons (do NOT clear the system thumbnail cache)
killall -9 IIQThumbnailExtension 2>/dev/null || true
killall -9 IIQPreviewExtension 2>/dev/null || true
killall -9 com.apple.quicklook.ThumbnailsAgent 2>/dev/null || true
killall -9 QuickLookUIService 2>/dev/null || true

echo ""
echo "IIQQuickLook installed and enabled!"
pluginkit -m -v -i com.local.IIQQuickLook.ThumbnailExtension
pluginkit -m -v -i com.local.IIQQuickLook.PreviewExtension
echo ""
echo "Done. Open any .IIQ folder in Finder to test."
echo "If an already-open Finder window still shows blank icons, Option-right-click Finder in the Dock -> Relaunch."
