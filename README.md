<div align="center">

# IIQQuickLook

Native macOS Quick Look & Finder thumbnail patch for all Phase One `.IIQ` RAW files.

[![macOS](https://img.shields.io/badge/macOS-14%2B%20(Sequoia%20%2F%20Tahoe)-000000?logo=apple&logoColor=white)](https://github.com/fengk623/IIQQuickLook-macOS)
[![Architecture](https://img.shields.io/badge/Apple%20Silicon-arm64-blue)](https://github.com/fengk623/IIQQuickLook-macOS)
[![Size](https://img.shields.io/badge/App%20Size-~284%20KB-brightgreen)](https://github.com/fengk623/IIQQuickLook-macOS)
[![License](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

**English** | [简体中文](README.zh-CN.md) | [日本語](README.ja.md)

</div>

---

## Why I built this

Even with Capture One installed on modern macOS (Sequoia 15 / Tahoe 26), Finder still shows blank generic icons for Phase One `.IIQ` files and pressing Spacebar does nothing useful.

Two things happened:

1. Apple completely dropped legacy `.qlgenerator` Quick Look plugins starting in macOS Sequoia — only sandboxed `.appex` extensions work now.
2. Recent versions of Capture One (e.g. 16.9) no longer bundle any Quick Look plugin or `.appex` extension at all. Finder falls back to Apple's built-in RAW decoder, which doesn't handle many Phase One digital backs (like IQ180).

I didn't want to import every folder into Capture One or Adobe Bridge just to see what's on an SSD, so I wrote a small native macOS `.appex` pair (~284 KB total, zero third-party dependencies) that handles `.IIQ` directly in Finder.

## What it does

- **Finder thumbnails (`IIQThumbnailExtension.appex`)**
  - Reads the camera-rendered preview already embedded inside the `.IIQ` TIFF header (`IFD1` 72 KB for small icons `<= 180 px`, `IFD0` 927 KB for larger icons).
  - Takes ~0.5–5 ms per file, properly fills Retina 2x/3x canvases, and preserves portrait/landscape orientation.
- **Spacebar Quick Look (`IIQPreviewExtension.appex`)**
  - Instead of blowing up the tiny `644×480` LCD thumbnail, it streams and decodes the actual 14-bit `IIQ-L` Bayer RAW data using `mmap` + 6-thread parallel decoding into a ~5 MP (`~2566×1932`) preview.
  - Takes ~40–50 ms on Apple Silicon, opens full-height in macOS's native image Quick Look viewer (with pinch-to-zoom and Markup), applies camera white balance (`0x0107`) + Phase One color matrix (`0x0226`), clips highlights cleanly without magenta cast, equalizes the dual-tap CCD center seam, and auto-rotates via tag `0x0100`.
- **Zero impact on everything else**
  - Only registers `com.phaseone.raw-image` (`.iiq` / `.IIQ`). macOS never invokes it for `.JPG`, `.PNG`, `.HEIC`, `.ARW`, `.CR3`, etc., and it never modifies or touches your photo files (strictly read-only).

## Target Scope & Verified Specs

This patch is designed for **all Phase One `.IIQ` files** (`.iiq` / `.IIQ`):

- **All `.IIQ` files** get Finder thumbnails and Spacebar previews via generic TIFF `IFD0` / `IFD1` / `SubIFD` parsing (both uncompressed RGB and embedded JPEG previews).
- **14-bit `IIQ-L` (`RawFormat == 3`, RGGB)** files (such as IQ140/160/180, IQ250/260/280, IQ3 50/60/80/100) additionally trigger the built-in streaming RAW decoder on Spacebar for a crisp ~5 MP full-screen preview.
- Other `.IIQ` compression modes (`IIQ-S`, 16-bit IQ4 150MP) automatically fall back to the embedded `IFD0` preview instead of failing. (`.eip` packages are not registered yet; Achromatic backs work for thumbnails, while RAW decode assumes RGGB.)

### Verified on Phase One IQ180

| Item | Measured / Spec |
| --- | --- |
| Test camera back | Phase One **IQ180** (80 MP CCD, `10328×7760`, 14-bit `IIQ-L`, ~75–90 MB/file) |
| Verified OS & arch | macOS 26.6.2 (Tahoe), Apple Silicon (`arm64`), Capture One 16.9 installed |
| Extension architecture | Native macOS `.appex` (`QLThumbnailProvider` + data-based `QLPreviewProvider`) |
| App bundle size | ~284 KB total, zero third-party dependencies |
| Thumbnail speed | ~0.5–5 ms (`IFD1` 72 KB for `≤ 180 px` icons, `IFD0` 927 KB for large icons, Retina 1x/2x/3x) |
| Spacebar HD preview | ~40–50 ms, `2566×1932` / `1932×2566` (~5 MP), `mmap` zero-copy + 6-thread `pthread` DPCM decode |
| File safety & overhead | Strictly read-only; registers only `com.phaseone.raw-image`, zero effect on JPG/PNG/other RAWs |

## Installation

### Option 1: Prebuilt release (fastest)

1. Download `IIQQuickLook-macOS-arm64.zip` from [Releases](https://github.com/fengk623/IIQQuickLook-macOS/releases) and unzip it.
2. Move `IIQQuickLook.app` into `/Applications/`.
3. Because the app is ad-hoc signed (no paid Apple Developer certificate), clear the quarantine attribute and register both extensions once in Terminal:

```zsh
xattr -rd com.apple.quarantine /Applications/IIQQuickLook.app
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/IIQQuickLook.app
pluginkit -a /Applications/IIQQuickLook.app/Contents/PlugIns/IIQThumbnailExtension.appex
pluginkit -a /Applications/IIQQuickLook.app/Contents/PlugIns/IIQPreviewExtension.appex
pluginkit -e use -i com.local.IIQQuickLook.ThumbnailExtension
pluginkit -e use -i com.local.IIQQuickLook.PreviewExtension
killall -9 com.apple.quicklook.ThumbnailsAgent QuickLookUIService 2>/dev/null || true
```

4. If an already-open Finder window still shows blank icons, **Option-right-click** Finder in the Dock and click **Relaunch**.
5. You can also double-check the toggles under **System Settings → General → Login Items & Extensions → Quick Look**.

> Note: The commands above deliberately do **not** run `qlmanage -r cache`, so your existing Finder thumbnail cache for normal JPEGs/PNGs won't be wiped.

### Option 2: Build from source

Works with standard Xcode Command Line Tools (`clang`):

```zsh
git clone https://github.com/fengk623/IIQQuickLook-macOS.git
cd IIQQuickLook-macOS
./scripts/build.sh
./scripts/install.sh
```

**Low disk space / no Xcode?**
`MiniSDK/` includes minimal `.tbd` stubs for the system frameworks we link, so you can build with just a ~50 MB [Zig](https://ziglang.org/download/) binary without installing the ~19 GB Xcode Command Line Tools:

```zsh
ZIG=/path/to/zig ./scripts/build.sh
./scripts/install.sh
```

## Uninstall

Either run `./scripts/uninstall.sh`, or simply drag `/Applications/IIQQuickLook.app` to the Trash.

## How it works (short notes)

- `ObjC/IIQParser.c` — Read-only TIFF IFD walker for embedded previews + a standalone `IIQ-L` (`RawFormat == 3`) row-strip DPCM decoder. Uses `mmap` and 6 `pthread` workers to decode every 4th row pair (`10328×7760` → `2566×1932`) in ~40 ms while keeping memory well below Quick Look's sandbox Jetsam limit.
- `ObjC/ThumbnailProvider.m` — `QLThumbnailProvider` subclass (`com.apple.quicklook.thumbnail`) using `CGContextGetClipBoundingBox` so 1x/2x/3x Retina thumbnails always fill the canvas edge-to-edge.
- `ObjC/PreviewProvider.m` — Data-based `QLPreviewProvider <QLPreviewingController>` (`com.apple.quicklook.preview`) returning hardware-encoded `UTTypeJPEG` via ImageIO.
- `ObjC/HostApp.m` — Minimal Cocoa host bundle required by macOS to house `.appex` extensions.

## License

[MIT](LICENSE)
