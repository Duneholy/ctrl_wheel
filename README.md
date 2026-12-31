# [![CtrlWheel — One shortcut, four ways to paste](assets/banner.svg)](#download)

<p align="center">
  <b>Tap to paste. Hold to choose a format or a recent copy.</b><br>
  CtrlWheel is written in <a href="https://github.com/anomalyco/blood">Blood</a> for macOS, Windows and Linux.<br>
  Get the universal Mac app in a <b>1.76 MB</b> DMG, a single <b>1.32 MB</b> Windows executable or a <b>0.59 MB</b> Linux archive.
</p>

<p align="center">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-555555?style=flat-square"></a>
  <a href="#download"><img alt="macOS, Windows and Linux" src="https://img.shields.io/badge/platforms-macOS%20%C2%B7%20Windows%20%C2%B7%20Linux-555555?style=flat-square"></a>
  <a href="https://blood-lang.org/"><img alt="Written in Blood" src="https://img.shields.io/badge/written_in-Blood-c80035?style=flat-square"></a>
</p>

<p align="center"><b>English</b> · <a href="README.ru.md" lang="ru">Русский</a></p>

## Download

| Platform | CtrlWheel 1.5.0 | Download size |
| --- | --- | ---: |
| macOS 15+ · Apple Silicon and Intel | [Universal DMG](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.5.0/CtrlWheel-1.5.0.dmg) | 1.76 MB |
| Windows 10 and 11 · x64 | [CtrlWheel.exe](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.5.0/CtrlWheel.exe) | 1.32 MB |
| Linux · x64 · X11 | [Linux archive](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.5.0/CtrlWheel-1.5.0-linux.tar.gz) | 0.59 MB |

[Release notes](https://github.com/Duneholy/ctrl_wheel/releases/tag/v1.5.0) · [SHA-256 checksums](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.5.0/SHA256SUMS.txt)

All three builds run natively. Windows no longer bundles .NET, and the Linux app uses system GTK 3 and X11 libraries without Python.

## Try it

Copy a few lines of text. Hold **⌘V** on Mac or **Ctrl+V** on Windows and Linux for 300 ms. Move the pointer to **As a list** and release **V**. Each line becomes a bullet. A quick tap still pastes normally, and **Esc** cancels the wheel.

<p align="center">
  <img src="docs/screenshots/ctrlwheel_gif.gif" alt="Selecting a paste format with CtrlWheel" width="520" />
</p>

| Section | What gets pasted |
| --- | --- |
| Plain text | The copied text without fonts, colors or links. |
| As a list | One bullet per nonempty line. Existing list markers are removed first. |
| As a table | A table from tab-separated text, CSV, Markdown or aligned columns. |
| Recent | One of the last ten distinct texts you copied, newest first. Point at a row and release V. |

On Mac and Windows you can also click a section while holding the keys. On Mac, the center **Paste** button keeps the original formatting. On Windows and Linux, releasing V in the center cancels the paste.

Open the menu bar or tray icon to choose sections and colors. **Hold for** sets the delay. On Mac, **Wheel opacity** sets the background opacity of both the buttons and the preview. Each preview opens below the wheel whenever it fits.

## Installation

### macOS

1. Quit any running copy. Open the DMG and drag **CtrlWheel** to **Applications**. To keep a backup of an older version, run **Install CtrlWheel.command** instead.
2. Launch **CtrlWheel** from Applications. Look for three dots in the menu bar. The public build is ad hoc signed and has no Apple notarization.
3. In **System Settings → Privacy & Security**, enable **Accessibility** (called **Device management & data access** on some versions) and **Input Monitoring** for CtrlWheel. From the menu bar, choose **Permissions → Retry keyboard hook**.

If access stops working after an update, remove the old entries and add `/Applications/CtrlWheel.app` again. **Permissions → Launch at startup** opens Login Items.

### Windows

Save `CtrlWheel.exe` where you want to keep it and double-click it. The app runs in the system tray and enables **Start with Windows** on first launch. You can turn it off from the tray menu.

If Windows reports a missing `VCRUNTIME140.dll`, install the [Microsoft Visual C++ Redistributable (x64)](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist?view=msvc-170).

### Linux

Use an X11 session. Under XWayland the shortcut only works in X11 applications. The tray menu needs a panel with XEmbed support. On Ubuntu 24.04, run these commands from the download directory.

```sh
sudo apt install libgtk-3-0t64 libxtst6
tar -xzf CtrlWheel-1.5.0-linux.tar.gz
cd CtrlWheel-1.5.0-linux
./CtrlWheel
```

Keep `ctrlwheel.png` next to the executable. If the binary is incompatible with your distribution, build from source below.

## Screenshots

These screenshots show the earlier Mac interface. The current version uses the native macOS color picker and slider.

<p align="center">
  <img src="docs/screenshots/macos-wheel.png" alt="CtrlWheel on macOS with As a list selected and its paste preview open" width="329" />
</p>

<p align="center">
  <img src="docs/screenshots/macos-recent.png" alt="CtrlWheel on macOS with recent copies open, newest first" width="471" />
</p>

<p align="center">
  <img src="docs/screenshots/macos-color.png" alt="Choosing a section color" width="360" />
  <img src="docs/screenshots/macos-transparency.png" alt="Adjusting the opacity of the wheel" width="360" />
</p>

## Privacy and settings

CtrlWheel processes clipboard contents locally. Recent copies stay in memory and disappear when you quit. The Mac app skips clipboard items marked as concealed or transient. After a formatted paste, it restores the prior clipboard contents unless you have already copied something else.

| Platform | Settings |
| --- | --- |
| macOS | `~/Library/Application Support/CtrlWheel/settings.json` |
| Windows | `%APPDATA%\CtrlWheel\settings.json` |
| Linux | `~/.config/CtrlWheel/settings.json` |

## Build from source

[Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) builds all three apps from [the same entry point](main.blood). The shared code handles gestures, text conversion, history, settings, menus and preview placement. The platform adapters connect it to [AppKit](mac/), [Win32](windows/) and [GTK 3 with X11](linux/).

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
dist/CtrlWheel-1.5.0-linux/CtrlWheel --smoke-test
```

[MIT](LICENSE) © 2026 Yury Mikhno
