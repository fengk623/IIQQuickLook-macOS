<div align="center">

# IIQQuickLook

すべての Phase One `.IIQ` 画像を対象にした、macOS Finder サムネイル・スペースキー（Quick Look）対応ネイティブパッチです。

[![macOS](https://img.shields.io/badge/macOS-14%2B%20(Sequoia%20%2F%20Tahoe)-000000?logo=apple&logoColor=white)](https://github.com/fengk623/IIQQuickLook-macOS)
[![Architecture](https://img.shields.io/badge/Apple%20Silicon-arm64-blue)](https://github.com/fengk623/IIQQuickLook-macOS)
[![Size](https://img.shields.io/badge/アプリサイズ-~284%20KB-brightgreen)](https://github.com/fengk623/IIQQuickLook-macOS)
[![License](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

[English](README.md) | [简体中文](README.zh-CN.md) | **日本語**

</div>

---

## 作った理由

macOS Sequoia (15) や Tahoe (26) 環境では、Capture One をインストールしていても Finder 上の `.IIQ` ファイルが白いアイコンのままになり、スペースキーを押しても画像が表示されないことがあります。

調べてみたところ原因はシンプルでした。

1. macOS Sequoia 以降、従来の `.qlgenerator` 形式の Quick Look プラグインが完全に廃止され、サンドボックス対応の `.appex` 拡張しか動かなくなりました。
2. 最近の Capture One（16.9 など）のアプリバンドル内には Quick Look 拡張が一切同梱されていません。その結果 macOS 標準の RAW デコーダにフォールバックしますが、IQ180 などのデジタルバックは非対応のため表示できなくなります。

外付け SSD の中身をちょっと確認したいだけで毎回 Capture One や Bridge を立ち上げるのが面倒だったので、Finder からそのまま見られる小さなネイティブ `.appex` パッチを書きました。アプリ全体で約 **284 KB**、外部ライブラリ依存なしです。

## できること

- **Finder サムネイル（`IIQThumbnailExtension.appex`）**
  - `.IIQ` の TIFF ヘッダに埋め込まれているカメラ生成プレビューを読み出します（小さいアイコン `≤ 180 px` なら 72 KB の `IFD1`、大きいアイコンは 927 KB の `IFD0` を選択）。
  - 1 枚あたり約 0.5〜5 ms で描画され、Retina 2x / 3x 表示や縦位置・横位置の向きにも対応しています。
- **スペースキー高精細プレビュー（`IIQPreviewExtension.appex`）**
  - 埋め込みの `644×480` だけだとスペースキーで開いたときに小さくてボケてしまうため、14-bit `IIQ-L` の Bayer RAW データを直接 `mmap` ＋ 6 スレッド並列でデコードし、約 **500 万画素（`2566×1932`）**の画像を生成します。
  - Apple Silicon 環境で 1 枚あたり約 **40〜50 ms**。通常の JPEG と同じく macOS 標準の Quick Look 画像ビューアで大きく開き、ピンチズームやマークアップも使えます。カメラのホワイトバランス（`0x0107`）、Phase One カラーマトリクス（`0x0226`）、ハイライトのマゼンタ転び防止、デュアルタップ CCD 中央継ぎ目の補正、自動回転（`0x0100`）まで行っています。
- **他の画像形式や写真データに影響なし**
  - 登録している UTI は `com.phaseone.raw-image`（`.iiq` / `.IIQ`）のみです。`.JPG` / `.PNG` / `.HEIC` や他社 RAW の読み込みには一切介入しません。
  - ファイルは完全に読み取り専用で開くため、元データを書き換えることはありません。

## 対象範囲と実機検証・技術仕様

このパッチは **すべての Phase One `.IIQ` 形式の画像**（`.iiq` / `.IIQ`）を対象としています。

- **すべての `.IIQ` ファイル**に対し、汎用 TIFF `IFD0` / `IFD1` / `SubIFD` パーサ（非圧縮 RGB・埋め込み JPEG 両対応）で Finder サムネイルとプレビューを表示します。
- **14-bit `IIQ-L`（`RawFormat == 3`、RGGB）** 形式（IQ140/160/180、IQ250/260/280、IQ3 50/60/80/100 など）では、スペースキー押下時に内蔵のストリーミング RAW デコーダが動作し、約 500 万画素の高精細プレビューを展開します。
- その他の圧縮形式（`IIQ-S`、IQ4 150MP の 16-bit など）はエラーにせず自動的に埋め込み `IFD0` プレビューへフォールバックします。（`.eip` は現時点で未登録、Achromatic バックはサムネイル表示可・RAW デコードは RGGB 前提です。）

### 実機検証（Phase One IQ180）と主な技術仕様

| 項目 | 実測値 / 仕様 |
| --- | --- |
| 動作確認バック | Phase One **IQ180**（8000 万画素 CCD、`10328×7760`、14-bit `IIQ-L`、約 75〜90 MB/枚） |
| 検証環境 | macOS 26.6.2 (Tahoe) / Apple Silicon (`arm64`) / Capture One 16.9 導入済み |
| 拡張アーキテクチャ | macOS ネイティブ `.appex`（`QLThumbnailProvider` + データ応答 `QLPreviewProvider`） |
| アプリサイズ | 約 284 KB（外部ライブラリ依存なし） |
| サムネイル生成速度 | 約 0.5〜5 ms（`≤ 180 px` は 72 KB の `IFD1`、大サイズは 927 KB の `IFD0`、Retina 1x/2x/3x 対応） |
| スペースキー高精細表示 | 約 40〜50 ms、`2566×1932` / `1932×2566`（約 5MP）、`mmap` ゼロコピー + 6 スレッド `pthread` 並列デコード |
| 安全性・負荷 | 完全読み取り専用、`com.phaseone.raw-image` のみ登録（JPG/PNG/他社 RAW の読み込み速度には影響なし） |

## インストール方法

### 方法 1：ビルド済みバイナリを使う（簡単）

1. [Releases](https://github.com/fengk623/IIQQuickLook-macOS/releases) から `IIQQuickLook-macOS-arm64.zip` をダウンロードして解凍します。
2. `IIQQuickLook.app` を `/Applications/` フォルダへ移動します。
3. アドホック署名（Developer ID なし）のため、初回のみターミナルで以下を実行して検疫属性を外し、拡張機能を登録します。

```zsh
xattr -rd com.apple.quarantine /Applications/IIQQuickLook.app
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/IIQQuickLook.app
pluginkit -a /Applications/IIQQuickLook.app/Contents/PlugIns/IIQThumbnailExtension.appex
pluginkit -a /Applications/IIQQuickLook.app/Contents/PlugIns/IIQPreviewExtension.appex
pluginkit -e use -i com.local.IIQQuickLook.ThumbnailExtension
pluginkit -e use -i com.local.IIQQuickLook.PreviewExtension
killall -9 com.apple.quicklook.ThumbnailsAgent QuickLookUIService 2>/dev/null || true
```

4. すでに開いていた Finder ウィンドウに古い白アイコンが残っている場合は、Dock の Finder を **Option + 右クリック →「再度開く」** で更新されます。
5. 念のため **システム設定 → 一般 → ログイン項目と拡張機能 → クイックルック** で 2 つの拡張がオンになっていることも確認できます。

> 既存の JPEG / PNG サムネイルキャッシュを消さないよう、上記手順では意図的に `qlmanage -r cache` を実行していません。

### 方法 2：ソースからビルドする

Xcode Command Line Tools（`clang`）が入っている場合：

```zsh
git clone https://github.com/fengk623/IIQQuickLook-macOS.git
cd IIQQuickLook-macOS
./scripts/build.sh
./scripts/install.sh
```

**空き容量が少なく 19 GB の Xcode を入れたくない場合：**
必要なシステムフレームワークの最小 `.tbd` スタブを `MiniSDK/` に同梱しているため、約 50 MB の [Zig](https://ziglang.org/download/) バイナリだけでもそのままビルドできます。

```zsh
ZIG=/path/to/zig ./scripts/build.sh
./scripts/install.sh
```

## アンインストール

`./scripts/uninstall.sh` を実行するか、`/Applications/IIQQuickLook.app` をゴミ箱に入れるだけで完全に削除できます。

## 技術メモ

- `ObjC/IIQParser.c`：読み取り専用の TIFF IFD パーサと、`IIQ-L`（`RawFormat == 3`）ストリップ DPCM デコーダ。`mmap` と 6 本の `pthread` を使い 4 行ごとにサンプリングして `2566×1932` を約 40 ms で生成するため、Quick Look 拡張のメモリ上限にも余裕を持って収まります。
- `ObjC/ThumbnailProvider.m`：`QLThumbnailProvider` 実装。`CGContextGetClipBoundingBox` で 1x / 2x / 3x Retina スケールを自動吸収しています。
- `ObjC/PreviewProvider.m`：データベースの `QLPreviewProvider <QLPreviewingController>` 実装。ImageIO で `UTTypeJPEG` を返して OS 標準のプレビュー UI に渡します。
- `ObjC/HostApp.m`：`.appex` を格納するための最小構成の Cocoa ホストアプリです。

## ライセンス

[MIT](LICENSE)
