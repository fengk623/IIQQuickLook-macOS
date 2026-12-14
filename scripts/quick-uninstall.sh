#!/bin/zsh
set -euo pipefail

DEST_APP="/Applications/IIQQuickLook.app"

if [[ -d "$DEST_APP" ]]; then
    pluginkit -r "$DEST_APP/Contents/PlugIns/IIQThumbnailExtension.appex" 2>/dev/null || true
    pluginkit -r "$DEST_APP/Contents/PlugIns/IIQPreviewExtension.appex" 2>/dev/null || true
    rm -rf "$DEST_APP"
fi

killall -9 IIQThumbnailExtension 2>/dev/null || true
killall -9 IIQPreviewExtension 2>/dev/null || true
killall -9 com.apple.quicklook.ThumbnailsAgent 2>/dev/null || true
killall -9 QuickLookUIService 2>/dev/null || true

echo "IIQQuickLook has been completely uninstalled."
