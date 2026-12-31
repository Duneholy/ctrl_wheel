# [![CtrlWheel — One shortcut, four ways to paste](assets/banner.svg)](#download)

<p align="center">
  <b>Tap to paste. Hold to choose a format or a recent copy.</b><br>
  CtrlWheel for macOS is written in <a href="https://github.com/anomalyco/blood">Blood</a> and uses native AppKit controls.<br>
  <b>1.72 MB</b> to download and <b>2.62 MB</b> installed, including both Apple Silicon and Intel.
</p>

<p align="center">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-555555?style=flat-square"></a>
  <a href="#download"><img alt="macOS, Windows and Linux" src="https://img.shields.io/badge/platforms-macOS%20%C2%B7%20Windows%20%C2%B7%20Linux-555555?style=flat-square"></a>
  <a href="https://blood-lang.org/"><img alt="macOS app written in Blood" src="https://img.shields.io/badge/macOS-Blood-c80035?style=flat-square"></a>
</p>

<p align="center"><b>English</b> · <a href="README.ru.md" lang="ru">Русский</a></p>

## Download

| Platform | CtrlWheel 1.4.0 | Download size |
| --- | --- | ---: |
| macOS 15+ · Apple Silicon and Intel | [Universal DMG](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/CtrlWheel-1.4.0.dmg) | 1.72 MB |
| Windows 10 and 11 · x64 | [CtrlWheel.exe](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/CtrlWheel.exe) | 75.86 MB |
| Linux · X11 | [Linux archive](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/CtrlWheel-1.4.0-linux.tar.gz) | 13.38 KB |

[Release notes](https://github.com/Duneholy/ctrl_wheel/releases/tag/v1.4.0) · [SHA-256 checksums](https://github.com/Duneholy/ctrl_wheel/releases/download/v1.4.0/SHA256SUMS.txt)

The Windows executable includes .NET. The Linux archive contains the app and launcher. The launcher installs Python packages separately.

## Try it

Copy a few lines of text. Hold **⌘V** on Mac or **Ctrl+V** on Windows and Linux for 300 ms. Move the pointer to **As a list** and release **V**. Each line becomes a bullet. A quick tap still pastes normally, and **Esc** cancels the wheel.

<p align="center">
  <img src="docs/screenshots/ctrlwheel_gif.gif" alt="Selecting a paste format with CtrlWheel" width="520" />
</p>

| Section | What gets pasted |
| --- | --- |
| Plain text | The copied text without fonts, colors or links. |
| As a list | One bullet per nonempty line. Existing list markers are removed first. |
| As a table | Columns from tabs, CSV or aligned text. The Mac and Windows apps also recognize Markdown tables. |
| Recent | One of the last ten distinct texts you copied, newest first. Point at a row and release V. |

On Mac you can also click a section while holding the keys. Click **Paste** in the center to keep the original formatting. On Windows and Linux, releasing V in the center cancels the paste.

Open the menu bar or tray icon to choose sections, color and opacity. On Mac and Windows, **Hold for** changes how long it takes to open the wheel.

## Installation

### macOS

1. Quit any running copy. Open the DMG and drag **CtrlWheel** to **Applications**. To keep a backup of an older version, run **Install CtrlWheel.command** instead.
2. Launch **CtrlWheel** from Applications. Look for three dots in the menu bar. The public build is ad hoc signed and has no Apple notarization.
3. In **System Settings → Privacy & Security**, enable **Accessibility** (called **Device management & data access** on some versions) and **Input Monitoring** for CtrlWheel. From the menu bar, choose **Permissions → Retry keyboard hook**.

If access stops working after an update, remove the old entries and add `/Applications/CtrlWheel.app` again. **Permissions → Launch at startup** opens Login Items.

### Windows

Save `CtrlWheel.exe` where you want to keep it and double-click it. The app runs in the system tray and enables **Start with Windows** on first launch. You can turn it off from the tray menu.

### Linux

Use an X11 session. Under XWayland, the shortcut only works where X11 can receive it. On Debian or Ubuntu, run these commands from the download directory.

```sh
sudo apt install python3 python3-tk python3-venv xclip
tar -xzf CtrlWheel-1.4.0-linux.tar.gz
cd CtrlWheel-1.4.0-linux
bash linux/run.sh
```

The launcher creates a virtual environment in `$XDG_CACHE_HOME/CtrlWheel/venv` or `~/.cache/CtrlWheel/venv`.

## Screenshots

These screenshots show the earlier Mac interface. Version 1.4 uses the native macOS color picker and slider.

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

**macOS** uses Blood for shortcut handling, text conversion, history, menu logic and wheel layout. The [Objective-C bridge](mac/) connects Blood to AppKit, Core Graphics and the pasteboard. Build on Apple Silicon with [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) and Xcode Command Line Tools with the macOS 26 SDK or newer.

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

**Windows** uses [C# and WPF](src/CtrlWheel/). With the .NET 10 SDK on Windows, run `dotnet publish src/CtrlWheel/CtrlWheel.csproj -c Release -o dist/windows`.

**Linux** uses [Python and Tk](linux/). Run `bash linux/run.sh` from the repository root with the dependencies listed above.

[MIT](LICENSE) © 2026 Yury Mikhno
