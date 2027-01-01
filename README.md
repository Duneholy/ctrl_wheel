# [![CtrlWheel — One shortcut, four ways to paste](assets/banner.svg)](#download)

<p align="center">
  <b>Tap to paste. Hold to choose a format or a recent copy.</b><br>
  CtrlWheel is written in <a href="https://github.com/anomalyco/blood">Blood</a> for macOS, Windows and Linux.<br>
  Each download is <b>under 2 MB</b>, including the universal Mac build.
</p>

<p align="center">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-555555?style=flat-square"></a>
  <a href="#download"><img alt="macOS, Windows and Linux" src="https://img.shields.io/badge/platforms-macOS%20%C2%B7%20Windows%20%C2%B7%20Linux-555555?style=flat-square"></a>
  <a href="https://blood-lang.org/"><img alt="Written in Blood" src="https://img.shields.io/badge/written_in-Blood-c80035?style=flat-square"></a>
</p>

<p align="center"><b>English</b> · <a href="README.ru.md" lang="ru">Русский</a></p>

<p align="center">
  <img src="docs/screenshots/ctrlwheel.gif" alt="CtrlWheel in MDHero on macOS. Hold ⌘V to paste CSV as a table, turn three lines into a bulleted list, then paste a note from clipboard history." width="100%" />
</p>

## Download

| Platform | CtrlWheel 1.6.1 | Download size |
| --- | --- | ---: |
| macOS 15+ · Apple Silicon and Intel | [Universal DMG](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/CtrlWheel-1.6.1.dmg) | ≈1.8 MB |
| Windows 10 and 11 · x64 | [CtrlWheel.exe](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/CtrlWheel.exe) | ≈1.3 MB |
| Linux · x64 · X11 | [Linux archive](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/CtrlWheel-1.6.1-linux.tar.gz) | ≈0.6 MB |

[Release notes](https://github.com/Duneholy/ctrl_wheel/releases/tag/v1.6.1) · [SHA-256 checksums](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.6.1/SHA256SUMS.txt)

Version 1.6.1 speeds up previews and table conversion for large clipboard entries. CSV can include line breaks inside quoted fields.

## Try it

Copy a few lines of text. Hold **⌘V** on Mac or **Ctrl+V** on Windows and Linux for 300 ms. Move the pointer to **As a list** and release **V**. Each line becomes a bullet. A quick tap still pastes normally, and **Esc** cancels the wheel.

| Section | What gets pasted |
| --- | --- |
| Plain text | The copied text without fonts, colors or links. |
| As a list | One bullet per nonempty line. Existing list markers are removed first. |
| As a table | A table from tab-separated text, CSV, Markdown or aligned columns. |
| Recent | One of the last ten distinct texts you copied, newest first. Point at a row and release V. |

On Mac and Windows you can also click a section while holding the keys. On Mac, the center **Paste** button keeps the original formatting. On Windows and Linux, releasing V in the center cancels the paste.

Open the menu bar or tray icon to choose sections and colors. **Hold for** sets the delay. On Mac, **Wheel opacity** adjusts the glass and the selected outline together. The preview opens below the wheel whenever it fits.

## Installation

### macOS

1. Quit any running copy. Open the DMG and drag **CtrlWheel** to **Applications**. To keep a backup of an older version, run **Install CtrlWheel.command** instead.
2. Launch **CtrlWheel** from Applications. Look for three dots in the menu bar. The public build is ad hoc signed and has no Apple notarization. If macOS blocks the first launch, see [Apple’s guide to opening downloaded apps](https://support.apple.com/en-us/102445).
3. Click **Continue** and enable CtrlWheel under **Accessibility** (called **Device management & data access** on some Macs). Allow **Input Monitoring** if prompted. The shortcut starts automatically once access is granted. Look for **Keyboard hook: on** in the menu. Relaunch the app if macOS asks.
4. Choose **Match Active Window** to match the page or app you’re using. macOS will ask for Screen Recording access. **Use System Theme** keeps all paste features available without this permission.
5. If macOS asks for clipboard access, allow it so CtrlWheel can format text and keep recent copies.

To resume setup, choose **Permissions → Set up permissions…**. You can change the theme preference under **Match active window…**. If the shortcut stops working after an update, re-add `/Applications/CtrlWheel.app` in the relevant privacy settings and choose **Retry keyboard hook**. **Launch at startup** opens Login Items.

### Windows

Save `CtrlWheel.exe` where you want to keep it and double-click it. The app runs in the system tray and enables **Start with Windows** on first launch. You can turn it off from the tray menu.

If Windows reports a missing `VCRUNTIME140.dll`, install the [Microsoft Visual C++ Redistributable (x64)](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist?view=msvc-170).

### Linux

Use an X11 session. Under XWayland the shortcut only works in X11 applications. The tray menu needs a panel with XEmbed support. On Ubuntu 24.04, run these commands from the download directory.

```sh
sudo apt install libgtk-3-0t64 libxtst6
tar -xzf CtrlWheel-1.6.1-linux.tar.gz
cd CtrlWheel-1.6.1-linux
./CtrlWheel
```

Keep `ctrlwheel.png` next to the executable. If the binary is incompatible with your distribution, build from source below.

## Screenshots

On Mac, the buttons, center label and preview share one theme. A dark page can open a dark wheel even in a light browser. The desktop follows macOS. The examples use fictional data.

<p align="center">
  <img src="docs/screenshots/macos-table.png" alt="Light wheel previewing a table from CSV" width="47%" />
  <img src="docs/screenshots/macos-recent.png" alt="Dark wheel with the second recent copy selected" width="47%" />
</p>

## Privacy and settings

CtrlWheel processes clipboard contents locally. Recent copies stay in memory and disappear when you quit. The Mac app skips clipboard items marked as concealed or transient. After a formatted paste, it restores the prior clipboard contents unless you have already copied something else.

With **Match Active Window** enabled, opening the wheel requests a single 48 × 32 image of the foreground window from macOS. CtrlWheel counts light and dark pixels locally and discards the image. It never writes the image to disk or sends it anywhere. If the window is unavailable, the wheel uses the system theme.

| Platform | Settings |
| --- | --- |
| macOS | `~/Library/Application Support/CtrlWheel/settings.json` |
| Windows | `%APPDATA%\CtrlWheel\settings.json` |
| Linux | `~/.config/CtrlWheel/settings.json` |

## Build from source

[Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) builds all three apps from [the same entry point](main.blood). Blood handles gestures, text conversion, history, settings, menus and [wheel layout](wheel.blood). It also [checks clipboard revisions](clipboard.blood) on macOS and Windows and [composites Windows overlay pixels](raster.blood). The adapters connect the core to [AppKit](mac/), [Win32](windows/) and [GTK 3 with X11](linux/), where clipboard ownership comes from GTK events.

Run `blood --frozen bench` after fetching dependencies to measure preview generation, CSV conversion and Windows rich text formatting. The [benchmarks](bench.blood) use synthetic inputs of 5,000 lines and never read your clipboard.

### macOS build

Use Apple Silicon and Xcode Command Line Tools with the macOS 26 SDK or newer.

```sh
blood pkg fetch
blood --frozen test --engine native
blood --frozen check
blood --frozen lint
mac/build.sh
dist/CtrlWheel.app/Contents/MacOS/CtrlWheel --smoke-test
mac/dmg.sh
```

The smoke test uses a private pasteboard in a graphical session. Use `mac/build.sh --dev` for a host-only build. Set `CODESIGN_IDENTITY` to an existing identity for a stable local signature.

### Windows build

Use an x64 Visual Studio developer shell with the Windows SDK and LLVM on PATH.

```powershell
blood pkg fetch
blood --frozen test --engine native
blood --frozen check
blood --frozen lint
blood --frozen build --release -o CtrlWheel.exe
Start-Process .\CtrlWheel.exe -ArgumentList '--smoke-test' -Wait -PassThru
```

### Linux build

The script compiles the GTK adapter, runs the Blood tests and packs the application into `dist/`.

```sh
sudo apt install build-essential clang pkg-config libgtk-3-dev libxtst-dev
blood pkg fetch
linux/build.sh
dist/CtrlWheel-1.6.1-linux/CtrlWheel --smoke-test
```

[MIT](LICENSE) © 2027 Yury Mikhno
