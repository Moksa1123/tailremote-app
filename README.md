<p align="center"><img src="app/assets/icon/macos.png" width="96" alt=""></p>

<h1 align="center">RemoGate</h1>

<p align="center">An unofficial native app for TailRemote (Android / macOS)<br>Remembers your computers, tells you why one won't connect, and makes the remote desktop comfortable on a phone.</p>

<p align="center"><b>English</b> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a></p>

> Not affiliated with [TailRemote](https://tailremote.com) ([GitHub](https://github.com/LewisOrton/tailremote), Lewis Orton) or Tailscale Inc. The computer you control needs the TailRemote host and Tailscale installed.
>
> The app's interface is currently in Traditional Chinese only. The screenshots below show it.

<p align="center">
  <img src="docs/images/computers.webp" width="200" alt="Computer list: each computer shows whether it can connect">
  <img src="docs/images/diagnosis.webp" width="200" alt="Diagnosis: step-by-step view of where the connection fails">
  <img src="docs/images/viewer-portrait.webp" width="200" alt="Portrait: key bar at the bottom and a floating arrow pad">
</p>
<p align="center"><img src="docs/images/viewer-landscape.webp" width="620" alt="Landscape: the key bar moves into the left black bar so the remote screen keeps its full height"></p>
<p align="center"><sub>Screenshots use example data; the remote screen is a placeholder.</sub></p>

## Why

TailRemote lets you control a computer from a browser. On a phone, though:

- The URL is long and hard to remember, and you have to find it again on every new device.
- When it fails you get a blank page, with no hint whether the computer is asleep, Tailscale is off, or the phone's DNS is the problem.
- The phone keyboard has no Ctrl, Alt, Esc or F1–F12, and typing in CJK input methods is awkward.

RemoGate handles all three: **remember computers → diagnose → comfortable remote control**.

## Features

**Connect and diagnose**
- 🖥 **Computer list**: every computer shows "can connect / can't connect / backup route" live; tap to connect.
- 🩺 **Step-by-step diagnosis**: Tailscale interface → system DNS → MagicDNS → TLS certificate → host status, in plain language, with what to fix.
- 🛟 **DNS rescue (Android)**: if the phone's DNS can't resolve the computer (Private DNS, another VPN), the app looks it up through MagicDNS itself and connects anyway, with no phone settings to change.
- 🔁 **Direct mode fallback**: also supports TailRemote's LAN/VPN direct mode (`http://100.x.x.x:7444`).

**Remote control**
- ⌨️ **Phone key bar**: Ctrl / Alt / Win (⌃ ⌥ ⌘ for Mac hosts), Esc, Tab, arrow pad, ⋯ more keys, ⌨ typing.
  - Tap a modifier once to apply it to the next key only; double-tap to lock it; long-press Ctrl / Win to open shortcuts.
- ✥ **Floating arrow pad**: hold to repeat; drag it anywhere or snap it to a corner.
- 🀄 **Typing row**: type with your phone's own input method (Chinese, Japanese, Korean…) and send; optionally press Enter after sending.
- ⚡ **Shortcut panel**: switches automatically for Windows or Mac hosts (Alt+Tab, Win+D, Task Manager, ⌘Tab, Spotlight, screenshots…).
- 🧰 **⋯ More keys**: F1–F12, Home / End / PgUp / PgDn, Del, Ins, PrtSc, Ctrl+Alt+Del (Windows hosts only; press and hold, to prevent accidents). For Mac hosts, Ins, PrtSc and the media keys are hidden because a Mac can't receive them.
- 🧩 **Custom macros**: save a sequence of keys, text and pauses and run it with one tap.
- 🔊 **Media keys**: volume, mute, play / pause.

**Layouts**
- 📱 **Phone, portrait**: key bar at the bottom, remote screen as large as possible above it.
- 🔄 **Phone, landscape**: the key bar moves into the left black bar (clear of the notch and gesture area) and the remote screen keeps its full height; while typing, only the input row is shown.
- 📲 **Tablet**: full key bar with large buttons; on-screen keys hide automatically when a Bluetooth keyboard or keyboard case is attached.
- 💻 **macOS**: full screen (⌃⌘F), ⌘⇧K to toggle the key bar, and capturing the remote screen to Downloads.
- ♿ Targets WCAG 2.2 AA: touch targets of at least 48 dp, TalkBack and large text support, light/dark theme following the system.

**Privacy**
- 🔒 No tokens stored, no data collected, no servers of our own; connection history stays on the device.

## Requirements

| Item | Notes |
|---|---|
| Computer to control | TailRemote host installed and running (Windows / macOS / Linux) |
| Tailscale | Computer and phone signed in to the same tailnet, with MagicDNS enabled |
| Phone / Mac | Android 7.0 or later, or macOS |

## Install

**Android**: builds will be published on [Releases](https://github.com/Moksa1123/tailremote-app/releases). For now, build it yourself (below). You'll need to allow installing apps from unknown sources.

**macOS**: Releases are coming too. The app isn't notarized yet; the first time, right-click it in Finder and choose Open.

**Build from source** (Flutter 3.50 or later):

```bash
cd app
flutter pub get
flutter test                 # unit tests
flutter build apk --release  # Android: build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS (on a Mac with Xcode)
```

## Getting started

1. On the computer you want to control, open TailRemote and copy the URL it shows, e.g. `https://my-pc.example-tailnet.ts.net:7443`.
   - You can also tap the computer in the phone's Tailscale app and copy `my-pc.example-tailnet.ts.net`. RemoGate adds `https://` and `:7443` for you.
   - Don't use `https://100.x.x.x`: the certificate only matches the full name.
2. RemoGate → 新增電腦 (Add computer) → paste → 加入 (Add).
3. If it says 可以連線 (can connect), tap 連線 (Connect). If not, open it to see the diagnosis.

## ⚠️ Tailscale settings on the phone (important)

When a connection fails, the cause is usually on the phone, not the computer:

| Check | What to do |
|---|---|
| **Split tunneling** | Tailscale app → Settings → Split tunneling. If it's on, make sure **RemoGate is not excluded**; if only selected apps use Tailscale, add RemoGate. Then swipe RemoGate away from recent apps and reopen it. |
| **Private DNS** | Android Settings → Network → Private DNS: set it to Automatic or Off. A custom DNS server stops the system from finding the computer's name (RemoGate falls back to its backup route, but your phone's browser won't load the page). |
| **Other VPNs** | Only one VPN can run at a time; another VPN will push Tailscale off. |
| **Is Tailscale connected?** | The Tailscale app should show Connected. |

**Reading the diagnosis**

| Result | Meaning | Fix |
|---|---|---|
| This device's Tailscale is not connected | Tailscale is off on the phone | Open the Tailscale app and connect |
| Name not found, but Tailscale finds the computer | The phone's DNS bypasses MagicDNS | The app uses the backup route automatically; to fix it for good, turn off Private DNS / other VPNs |
| Tailscale can't find the computer either | RemoGate's traffic isn't going through Tailscale, or the name is wrong | Check split tunneling (above), then the name |
| The computer doesn't respond | Computer asleep, TailRemote not running, or Tailscale Serve not enabled | Wake the computer, open TailRemote |
| Certificate problem | Wrong name, or the certificate isn't issued yet | Use the full URL TailRemote shows |

## Using the remote screen

| Action | Phone | Tablet / Mac |
|---|---|---|
| Show / hide the key bar | ⌨ on the toolbar | ⌨ on the toolbar; ⌘⇧K on a Mac |
| Press Ctrl once | Tap Ctrl, then the next key | Same |
| Lock Ctrl | Double-tap (tap again to unlock) | Same |
| Type Chinese / Japanese / Korean | ⌨ at the right end of the key bar → type → send | 打字 (Type) on the key bar |
| Arrow keys | ✥ opens the floating pad; hold to repeat | Arrow keys on the key bar |
| Disconnect | 結束連線 (Disconnect) on the toolbar, or Back | Same |

**Mouse and touch** are handled by the TailRemote viewer itself, not by RemoGate's key bar. The default is trackpad mode:

| Gesture | Result |
|---|---|
| Drag one finger | Move the pointer |
| Tap | Left-click at the pointer |
| Hold ~0.5 s, then drag | Drag with the left button held |
| Two-finger tap | Right-click |
| Two-finger drag | Not zoomed: scroll the remote screen. Zoomed in: pan around (added by RemoGate; can be turned off) |
| Pinch | Zoom in / out (on the phone only) |
| Three-finger drag | Pan around while zoomed in (TailRemote's own gesture, still works) |
| "Mouse" on the viewer toolbar | Shows on-screen mouse buttons (left, wheel, right) and switches between trackpad mode and direct mode (the pointer goes where your finger touches) |

On-screen wheel: slide up / down to scroll; drag away and hold still to keep scrolling; tap for a middle-click.

On phones, RemoGate turns TailRemote's mouse buttons into a rectangle along the edge: at the bottom in portrait, in the right-hand black bar in landscape, so it stays off the picture. In 設定 › 滑鼠與觸控 (Settings › Mouse & touch; also under ⋯ while connected) you can switch back to TailRemote's original buttons, make the buttons or the pointer bigger, or turn off two-finger panning. Changes apply right away.

## Command-line tools

Node.js 20 or later, no packages to install.

```bash
npm test                                         # tool unit tests
npm run doctor -- my-pc.example-tailnet.ts.net   # diagnose one host
npm run doctor -- --all --redact                 # diagnose all online machines, names and IPs hidden (safe to project)
npm run check-secrets                            # before commit/push: look for tokens and real host names
```

## Project layout

| Path | Contents |
|---|---|
| `app/` | Flutter app (Android + macOS) |
| `app/lib/src/hosts.dart` | URL parsing and validation |
| `app/lib/src/probe.dart`, `magicdns.dart`, `dns_rescue.dart` | Diagnosis and DNS rescue |
| `app/lib/src/ui/viewer_shell.dart` | Remote screen shell: portrait / landscape layouts, toolbar |
| `app/lib/src/ui/key_pill.dart`, `key_bar.dart` | Phone key bar, arrow pad, typing row; tablet key bar |
| `app/lib/src/remote_input.dart` | Shortcut definitions and the JS bridge that sends keys and text |
| `tools/` | `doctor.mjs` (diagnosis CLI), `check-secrets.mjs` (secret scan) |
| `docs/設計.md` | Design notes (Chinese): protocol research, framework comparison, architecture, security, licensing |

## License

[GNU AGPL-3.0](LICENSE) (AGPL-3.0-only). If you distribute a modified version, it must use the same license and include the source. Third-party components: [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

The moksa logo used for the app icon (`app/assets/icon/` and the platform icon files) is a trademark and is not covered by the AGPL; please replace it with your own icon when distributing a modified version.
