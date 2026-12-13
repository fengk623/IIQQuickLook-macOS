#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SDK_DIR="$ROOT_DIR/MiniSDK"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/IIQQuickLook.app"
THUMB_BUNDLE="$APP_BUNDLE/Contents/PlugIns/IIQThumbnailExtension.appex"
PREVIEW_BUNDLE="$APP_BUNDLE/Contents/PlugIns/IIQPreviewExtension.appex"

# Pick compiler:
#   1. ZIG env var or `zig` in PATH -> uses bundled MiniSDK (no Xcode needed)
#   2. Xcode / Command Line Tools `clang` -> uses system macOS SDK
COMPILER_MODE=""
if [[ -n "${ZIG:-}" && -x "${ZIG}" ]]; then
    COMPILER_MODE="zig"
elif command -v zig >/dev/null 2>&1; then
    ZIG="$(command -v zig)"
    COMPILER_MODE="zig"
elif xcrun --show-sdk-path >/dev/null 2>&1; then
    COMPILER_MODE="clang"
else
    echo "Error: neither 'zig' nor Xcode Command Line Tools was found." >&2
    echo "Install Xcode CLT (xcode-select --install) or pass ZIG=/path/to/zig." >&2
    exit 1
fi

ARCH="${ARCH:-$(uname -m)}"
if [[ "$COMPILER_MODE" == "zig" ]]; then
    if [[ "$ARCH" == "arm64" ]]; then
        ZIG_TARGET="aarch64-macos.14.0"
    else
        ZIG_TARGET="x86_64-macos.14.0"
    fi
    CC=("$ZIG" cc -target "$ZIG_TARGET" -O2 -fobjc-arc -fblocks -Wl,-S -F "$SDK_DIR/Frameworks" -L "$SDK_DIR/usr/lib")
    echo "Building with Zig ($("$ZIG" version)) for $ZIG_TARGET..."
else
    SYS_SDK="$(xcrun --show-sdk-path)"
    CC=(clang -arch "$ARCH" -mmacosx-version-min=14.0 -isysroot "$SYS_SDK" -O2 -fobjc-arc -fblocks -Wl,-S)
    echo "Building with clang ($SYS_SDK) for $ARCH..."
fi

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$THUMB_BUNDLE/Contents/MacOS"
mkdir -p "$PREVIEW_BUNDLE/Contents/MacOS"

cp "$ROOT_DIR/Config/AppInfo.plist" "$APP_BUNDLE/Contents/Info.plist"
cp "$ROOT_DIR/Config/ThumbnailInfo.plist" "$THUMB_BUNDLE/Contents/Info.plist"
cp "$ROOT_DIR/Config/PreviewInfo.plist" "$PREVIEW_BUNDLE/Contents/Info.plist"

echo "[1/3] Compiling Host App..."
"${CC[@]}" \
    -x objective-c \
    -framework Foundation \
    -framework CoreFoundation \
    -framework AppKit \
    -lobjc \
    "$ROOT_DIR/ObjC/HostApp.m" \
    -o "$APP_BUNDLE/Contents/MacOS/IIQQuickLook"

echo "[2/3] Compiling Thumbnail Extension..."
"${CC[@]}" \
    -framework Foundation \
    -framework CoreFoundation \
    -framework CoreGraphics \
    -framework ImageIO \
    -framework QuickLookThumbnailing \
    -lobjc \
    -Wl,-e,_NSExtensionMain \
    "$ROOT_DIR/ObjC/IIQParser.c" \
    "$ROOT_DIR/ObjC/ThumbnailProvider.m" \
    -o "$THUMB_BUNDLE/Contents/MacOS/IIQThumbnailExtension"

echo "[3/3] Compiling Preview Extension..."
"${CC[@]}" \
    -framework Foundation \
    -framework CoreFoundation \
    -framework CoreGraphics \
    -framework ImageIO \
    -framework QuickLookUI \
    -framework UniformTypeIdentifiers \
    -lobjc \
    -Wl,-e,_NSExtensionMain \
    "$ROOT_DIR/ObjC/IIQParser.c" \
    "$ROOT_DIR/ObjC/PreviewProvider.m" \
    -o "$PREVIEW_BUNDLE/Contents/MacOS/IIQPreviewExtension"

echo "Signing bundles (ad-hoc, inside-out)..."
/usr/bin/codesign --force --sign - --entitlements "$ROOT_DIR/Config/Entitlements.plist" "$THUMB_BUNDLE"
/usr/bin/codesign --force --sign - --entitlements "$ROOT_DIR/Config/Entitlements.plist" "$PREVIEW_BUNDLE"
/usr/bin/codesign --force --sign - --entitlements "$ROOT_DIR/Config/Entitlements.plist" "$APP_BUNDLE"

/usr/bin/codesign --verify --deep --strict "$APP_BUNDLE"
echo "Done: $APP_BUNDLE ($(du -sh "$APP_BUNDLE" | awk '{print $1}'))"
