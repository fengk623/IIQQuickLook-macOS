#!/bin/zsh
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SRC_APP="$HERE/IIQQuickLook.app"
DEST_APP="/Applications/IIQQuickLook.app"

if [[ ! -d "$SRC_APP" ]]; then
    echo "Error: IIQQuickLook.app not found next to Install.command."
    exit 1
fi

echo "Installing IIQQuickLook to $DEST_APP..."
rm -rf "$DEST_APP"
cp -R "$SRC_APP" "$DEST_APP"
xattr -rd com.apple.quarantine "$DEST_APP" 2>/dev/null || true

echo "Registering Quick Look extensions..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST_APP"
pluginkit -a "$DEST_APP/Contents/PlugIns/IIQThumbnailExtension.appex"
pluginkit -a "$DEST_APP/Contents/PlugIns/IIQPreviewExtension.appex"
pluginkit -e use -i com.local.IIQQuickLook.ThumbnailExtension
pluginkit -e use -i com.local.IIQQuickLook.PreviewExtension

killall -9 IIQThumbnailExtension 2>/dev/null || true
killall -9 IIQPreviewExtension 2>/dev/null || true
killall -9 com.apple.quicklook.ThumbnailsAgent 2>/dev/null || true
killall -9 QuickLookUIService 2>/dev/null || true

echo ""
echo "Done! IIQQuickLook is installed and active."
echo "If an already-open Finder window still shows old blank icons, press Enter to relaunch Finder (or close this window)."
read -r _
killall Finder 2>/dev/null || true
