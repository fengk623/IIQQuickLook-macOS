<div align="center">

# IIQQuickLook

面向所有飞思（Phase One）`.IIQ` 格式图片的 macOS 访达缩略图与空格键 Quick Look 原生补丁。

[![macOS](https://img.shields.io/badge/macOS-14%2B%20(Sequoia%20%2F%20Tahoe)-000000?logo=apple&logoColor=white)](https://github.com/fengk623/IIQQuickLook-macOS)
[![Architecture](https://img.shields.io/badge/Apple%20Silicon-arm64-blue)](https://github.com/fengk623/IIQQuickLook-macOS)
[![Size](https://img.shields.io/badge/体积-~284%20KB-brightgreen)](https://github.com/fengk623/IIQQuickLook-macOS)
[![License](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

[English](README.md) | **简体中文** | [日本語](README.ja.md)

</div>

---

## 为什么要写这个补丁

在较新的 macOS（Sequoia 15 / Tahoe 26）上，哪怕电脑里装了正版 Capture One，访达里看飞思 `.IIQ` 依然全是空白图标，按空格也弹不出图。

拆开看了一下原因其实很简单：

1. Apple 从 macOS Sequoia 开始彻底砍掉了旧版 `.qlgenerator` 插件机制，只认沙盒化的 `.appex` 扩展。
2. 新版 Capture One（比如 16.9）安装包里已经不再自带任何 Quick Look 扩展。系统只能回退到 macOS 自带的 RAW 解码器，而苹果原生并不支持很多飞思数码后背（比如我自己在用的 IQ180）。

平时插上固态硬盘只是想快速扫一眼拍了什么，不想每次都开 Capture One 建会话或者导入目录，就顺手写了这个极简原生 `.appex` 扩展。整个 App 编译完只有 **284 KB**，不依赖任何第三方库。

## 实际效果

- **访达缩略图（`IIQThumbnailExtension.appex`）**
  - 直接读取 `.IIQ` 头部里机背已经渲染好的内嵌预览图：小图标（`≤ 180 px`）只读 72 KB 的 `IFD1`，大图标读 927 KB 的 `IFD0`，单张耗时约 0.5–5 毫秒。
  - 已适配 Retina 2× / 3× 屏幕，满幅显示无白边，横拍竖拍方向自动正确。
- **空格键高清预览（`IIQPreviewExtension.appex`）**
  - 机内 `IFD0` 只有 `644×480`，按空格打开又小又糊。所以空格预览这边直接做了 14-bit `IIQ-L` 真 RAW 解码，用 `mmap` 零拷贝 + 6 线程并行流式解出约 **500 万像素（`2566×1932`）**的高清图。
  - Apple Silicon 上单张约 **40–50 毫秒**出图，走系统原生图片查看器全屏高度展开（支持双指缩放、标注），自动套用机内白平衡（`0x0107`）与飞思色彩矩阵（`0x0226`），做了高光防发粉、双通道 CCD 中缝均衡、去光学黑边以及自动旋转（`0x0100`）。
- **不拖慢系统原生图片，也不动你的照片**
  - 扩展只声明了 `com.phaseone.raw-image`（`.iiq` / `.IIQ`），浏览 `.JPG` / `.PNG` / `.HEIC` 或其他相机 RAW 时系统完全不会调用它。
  - 全程严格只读解析，绝不修改或删除任何文件。

## 适用范围与实测技术参数

本补丁针对**所有 Phase One `.IIQ` 格式图片**（`.iiq` / `.IIQ`）：

- **所有 `.IIQ` 文件**均可正常显示访达缩略图与空格预览（通过通用 TIFF `IFD0` / `IFD1` / `SubIFD` 解析，同时支持未压缩 RGB 与内嵌 JPEG 预览）。
- 使用 **14-bit `IIQ-L`（`RawFormat == 3`，RGGB）** 的机型（如 IQ140/160/180、IQ250/260/280、IQ3 50/60/80/100 等）按空格时会自动启用内置流式 RAW 解码，直接展开约 500 万像素高清大图。
- 其他压缩变体（如 `IIQ-S`、IQ4 150MP 16-bit）会自动平滑回退到机内 `IFD0` 预览，不会白屏或报错。（`.eip` 打包文件暂未注册；Achromatic 黑白后背缩略图正常，RAW 解码目前按 RGGB 排列处理。）

### 实测验证（Phase One IQ180）与简要技术参数

| 项目 | 实测 / 参数 |
| --- | --- |
| 验证机型 | Phase One **IQ180**（8000 万像素 CCD，`10328×7760`，14-bit `IIQ-L`，单张约 75–90 MB） |
| 验证环境 | macOS 26.6.2 (Tahoe)，Apple Silicon (`arm64`)，已安装 Capture One 16.9 |
| 扩展架构 | macOS 原生沙盒 `.appex`（`QLThumbnailProvider` + 数据流 `QLPreviewProvider`） |
| 应用体积 | 约 284 KB，零第三方依赖 |
| 缩略图速度 | 约 0.5–5 ms（`≤ 180 px` 小图标只读 72 KB `IFD1`，大图标读 927 KB `IFD0`，适配 Retina 1×/2×/3×） |
| 空格高清预览 | 约 40–50 ms，输出 `2566×1932` / `1932×2566`（~500 万像素），`mmap` 零拷贝 + 6 线程 `pthread` 并行解码 |
| 安全性与开销 | 严格只读不修改原文件；仅注册 `com.phaseone.raw-image`，完全不影响 JPG/PNG/其他 RAW 的系统加载速度 |

## 安装方法

### 方式一：直接下载编译好的版本（推荐）

1. 去 [Releases](https://github.com/fengk623/IIQQuickLook-macOS/releases) 下载 `IIQQuickLook-macOS-arm64.zip` 并解压。
2. 把 `IIQQuickLook.app` 拖进 `/Applications/`（应用程序）文件夹。
3. 因为没有花钱买苹果开发者证书（本地自签名），在终端粘贴执行一次以下命令解除隔离并注册扩展：

```zsh
xattr -rd com.apple.quarantine /Applications/IIQQuickLook.app
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/IIQQuickLook.app
pluginkit -a /Applications/IIQQuickLook.app/Contents/PlugIns/IIQThumbnailExtension.appex
pluginkit -a /Applications/IIQQuickLook.app/Contents/PlugIns/IIQPreviewExtension.appex
pluginkit -e use -i com.local.IIQQuickLook.ThumbnailExtension
pluginkit -e use -i com.local.IIQQuickLook.PreviewExtension
killall -9 com.apple.quicklook.ThumbnailsAgent QuickLookUIService 2>/dev/null || true
```

4. 如果之前一直开着的访达窗口里还残留空白图标，按住 **`Option (⌥)`** 键右键程序坞里的「访达」→ 点 **「重新开启」** 即可刷新。
5. 也可以到 **系统设置 → 通用 → 登录项与扩展 → 快速查看（Quick Look）** 里确认两个扩展已勾选开启。

> 说明：上面的命令刻意**没有**执行 `qlmanage -r cache`，避免把你系统里原本缓存好的普通 JPG/PNG 缩略图全清掉。

### 方式二：自己从源码编译

装了 Xcode Command Line Tools 的机器直接跑：

```zsh
git clone https://github.com/fengk623/IIQQuickLook-macOS.git
cd IIQQuickLook-macOS
./scripts/build.sh
./scripts/install.sh
```

**硬盘空间紧张、不想装 19 GB Xcode 工具？**
仓库里自带了精简的 `MiniSDK/`（只包含用到的几个系统框架 `.tbd` 桩文件），直接下一个 ~50 MB 的 [Zig](https://ziglang.org/download/) 就能独立编译出原生二进制：

```zsh
ZIG=/你的路径/zig ./scripts/build.sh
./scripts/install.sh
```

## 卸载

运行 `./scripts/uninstall.sh`，或者直接把 `/Applications/IIQQuickLook.app` 拖进废纸篓就行。

## 实现简记

- `ObjC/IIQParser.c`：只读 TIFF IFD 预览提取器 + 自写的 `IIQ-L`（`RawFormat == 3`）行条带 DPCM 解码器。用 `mmap` 加 6 个 `pthread` 工作线程按 4 行步长抽取解出 `2566×1932` 图像，耗时 ~40 ms，内存占用远低于 Quick Look 沙盒限制。
- `ObjC/ThumbnailProvider.m`：`QLThumbnailProvider` 缩略图扩展，用 `CGContextGetClipBoundingBox` 自动适配 1×/2×/3× Retina 绘制区域。
- `ObjC/PreviewProvider.m`：基于数据回复的 `QLPreviewProvider <QLPreviewingController>` 预览扩展，通过系统 ImageIO 硬编成 `UTTypeJPEG` 交给 Quick Look 显示。
- `ObjC/HostApp.m`：承载 `.appex` 扩展所需的极简 Cocoa 宿主 App。

## License

[MIT](LICENSE)
