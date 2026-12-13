#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC_APP="${1:-$ROOT_DIR/build/IIQQuickLook.app}"
DEST_APP="/Applications/IIQQuickLook.app"

if [[ ! -d "$SRC_APP" ]]; then
    echo "App bundle not found at $SRC_APP. Run ./scripts/build.sh first." >&2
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

# Restart only our extensions and ThumbnailsAgent (do NOT clear the system thumbnail cache)
killall -9 IIQThumbnailExtension 2>/dev/null || true
killall -9 IIQPreviewExtension 2>/dev/null || true
killall -9 com.apple.quicklook.ThumbnailsAgent 2>/dev/null || true
killall -9 QuickLookUIService 2>/dev/null || true

echo ""
echo "Installed and enabled:"
pluginkit -m -v -i com.local.IIQQuickLook.ThumbnailExtension
pluginkit -m -v -i com.local.IIQQuickLook.PreviewExtension
echo ""
echo "If an already-open Finder window still shows old blank icons, Option-right-click Finder in the Dock -> Relaunch."
