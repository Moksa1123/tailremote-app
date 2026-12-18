# Moksa Remote user guide

**English** · [繁體中文](GUIDE.zh-TW.md) · [日本語](GUIDE.ja.md) · [한국어](GUIDE.ko.md)

## Features

**Connect and diagnose**
- **Computer list**: every computer shows "can connect / can't connect / backup route" live; tap to connect.
- **Step-by-step diagnosis**: Tailscale interface → system DNS → MagicDNS → TLS certificate → host status, in plain language, with what to fix.
- **DNS rescue (Android)**: if the phone's DNS can't resolve the computer (Private DNS, another VPN), the app looks it up through MagicDNS itself and connects anyway, with no phone settings to change.
- **Direct mode fallback**: also supports TailRemote's LAN/VPN direct mode (`http://100.x.x.x:7444`).

**Remote control**
- **Phone key bar**: Ctrl / Alt / Win (Ctrl / Opt / Cmd for Mac hosts), Esc, Tab, arrow pad, ⋯ more keys, ⌨ typing.
  - Tap a modifier once to apply it to the next key only; double-tap to lock it; long-press Ctrl / Win to open shortcuts.
- **Floating arrow pad**: hold to repeat; drag it anywhere or snap it to a corner.
- **Typing row**: type with your phone's own input method (Chinese, Japanese, Korean…) and tap send; ↵ sends the text first, then presses Enter.
- **Shortcut panel**: switches automatically for Windows or Mac hosts (Alt+Tab, Win+D, Task Manager, ⌘Tab, Spotlight, screenshots…).
- **⋯ More keys**: F1–F12, Home / End / PgUp / PgDn, Del, Ins, PrtSc, Ctrl+Alt+Del (Windows hosts only; press and hold, to prevent accidents). For Mac hosts, Ins, PrtSc and the media keys are hidden because a Mac can't receive them.
- **Custom macros**: save a sequence of keys, text and pauses and run it with one tap.
- **Media keys**: volume, mute, play / pause.

- **One-tap unlock (Android)**: save the computer's login password, then unlock its lock screen or screensaver with one tap (see below).

**Layouts**
- **Phone, portrait**: key bar at the bottom, remote screen as large as possible above it.
- **Phone, landscape**: the key bar moves into the left black bar (clear of the notch and gesture area) and the remote screen keeps its full height; while typing, only the input row is shown.
- **Tablet**: full key bar with large buttons; on-screen keys hide automatically when a Bluetooth keyboard or keyboard case is attached.
- **macOS**: full screen (⌃⌘F), ⌘⇧K to toggle the key bar, and capturing the remote screen to Downloads.
- Targets WCAG 2.2 AA: touch targets of at least 48 dp, TalkBack and large text support, light/dark theme following the system.

**Privacy**
- No tokens stored, no data collected, no servers of our own; connection history stays on the device.

## Requirements

| Item | Notes |
|---|---|
| Computer to control | TailRemote host installed and running (Windows / macOS / Linux) |
| Tailscale | Computer and phone signed in to the same tailnet, with MagicDNS enabled |
| Phone / Mac | Android 7.0 or later, or macOS |

## Install

**Android**: download the latest `.apk` from [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) and open it on your phone. You'll need to allow installing apps from unknown sources.

**macOS**: download the `-macos.zip` from [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) and unzip it (Apple silicon and Intel). It isn't notarized: the first time, open it, then go to System Settings › Privacy & Security and click "Open Anyway". One-tap unlock is Android-only for now.

## Getting started

1. On the computer you want to control, open TailRemote and copy the URL it shows, e.g. `https://my-pc.example-tailnet.ts.net:7443`.
   - You can also tap the computer in the phone's Tailscale app and copy `my-pc.example-tailnet.ts.net`. Moksa Remote adds `https://` and `:7443` for you.
   - Don't use `https://100.x.x.x`: the certificate only matches the full name.
2. Moksa Remote → 新增電腦 (Add computer) → paste → 加入 (Add).
3. If it says 可以連線 (can connect), tap 連線 (Connect). If not, open it to see the diagnosis.

## Using the remote screen

| Action | Phone | Tablet / Mac |
|---|---|---|
| Show / hide the key bar | ⌨ on the toolbar | ⌨ on the toolbar; ⌘⇧K on a Mac |
| Press Ctrl once | Tap Ctrl, then the next key | Same |
| Lock Ctrl | Double-tap (tap again to unlock) | Same |
| Type Chinese / Japanese / Korean | ⌨ at the right end of the key bar → type → send | 打字 (Type) on the key bar |
| Arrow keys | ✥ opens the floating pad; hold to repeat | Arrow keys on the key bar |
| Disconnect | 結束連線 (Disconnect) on the toolbar, or Back | Same |

**Mouse and touch** are handled by the TailRemote viewer itself, not by Moksa Remote's key bar. The default is trackpad mode:

| Gesture | Result |
|---|---|
| Drag one finger | Move the pointer |
| Tap | Left-click at the pointer |
| Hold ~0.5 s, then drag | Drag with the left button held |
| Two-finger tap | Right-click |
| Two-finger drag | Not zoomed: scroll the remote screen. Zoomed in: pan around (added by Moksa Remote; can be turned off) |
| Pinch | Zoom in / out (on the phone only) |
| Three-finger drag | Pan around while zoomed in (TailRemote's own gesture, still works) |
| "Mouse" on the viewer toolbar | Shows on-screen mouse buttons (left, wheel, right) and switches between trackpad mode and direct mode (the pointer goes where your finger touches) |

On-screen wheel: slide up / down to scroll; drag away and hold still to keep scrolling; tap for a middle-click.

On phones, Moksa Remote turns TailRemote's mouse buttons into a rectangle along the edge: at the bottom in portrait, in the right-hand black bar in landscape, so it stays off the picture. In 設定 › 滑鼠與觸控 (Settings › Mouse & touch; also under ⋯ while connected) you can switch back to TailRemote's original buttons, make the buttons or the pointer bigger, or turn off two-finger panning. Changes apply right away.

## One-tap unlock (Android)

When the computer shows its lock screen or screensaver, Moksa Remote can type your login password for you.

1. Computer list → ⋯ next to the computer → 登入密碼 (Login password) → enter the password → 儲存 (Save), then confirm with your fingerprint, face or phone PIN.
2. While connected: ⋯ → 解鎖電腦 (Unlock computer) → confirm the screen shows the login prompt → verify → the password is typed key by key, followed by Enter.

| Needed | Notes |
|---|---|
| Mac | Turn on Remote unlock in TailRemote, and allow TailRemote to run in the background (System Settings › General › Login Items) |
| Windows | TailRemote's Remote Unlock on (default). To reach the computer after a restart, run `tailscale set --unattended` on it. Optionally send Ctrl+Alt+Del first (setting on the same page) |
| Both | Caps Lock off, US keyboard layout. Doesn't work before the first login after a restart (including the FileVault screen) |

- Letters, digits and US-keyboard symbols only.
- The password is encrypted with a key in the phone's secure hardware; saving or using it always asks for your fingerprint, face or PIN. Removing the phone's screen lock invalidates it.
- Moksa Remote is excluded from phone backups, so on a new phone you'll need to add your computers and passwords again.

## Tailscale settings on the phone (important)

When a connection fails, the cause is usually on the phone, not the computer:

| Check | What to do |
|---|---|
| **Split tunneling** | Tailscale app → Settings → Split tunneling. If it's on, make sure **Moksa Remote is not excluded**; if only selected apps use Tailscale, add Moksa Remote. Then swipe Moksa Remote away from recent apps and reopen it. |
| **Private DNS** | Android Settings → Network → Private DNS: set it to Automatic or Off. A custom DNS server stops the system from finding the computer's name (Moksa Remote falls back to its backup route, but your phone's browser won't load the page). |
| **Other VPNs** | Only one VPN can run at a time; another VPN will push Tailscale off. |
| **Is Tailscale connected?** | The Tailscale app should show Connected. |

**Reading the diagnosis**

| Result | Meaning | Fix |
|---|---|---|
| This device's Tailscale is not connected | Tailscale is off on the phone | Open the Tailscale app and connect |
| Name not found, but Tailscale finds the computer | The phone's DNS bypasses MagicDNS | The app uses the backup route automatically; to fix it for good, turn off Private DNS / other VPNs |
| Tailscale can't find the computer either | Moksa Remote's traffic isn't going through Tailscale, or the name is wrong | Check split tunneling (above), then the name |
| The computer doesn't respond | Computer asleep, TailRemote not running, or Tailscale Serve not enabled | Wake the computer, open TailRemote |
| Certificate problem | Wrong name, or the certificate isn't issued yet | Use the full URL TailRemote shows |

## For developers

**Build from source** (Flutter 3.50 or later):

```bash
cd app
flutter pub get
flutter test                 # unit tests
flutter build apk --release  # Android: build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS (on a Mac with Xcode)
```

Node.js 20 or later, no packages to install.

```bash
npm test                                         # tool unit tests
npm run doctor -- my-pc.example-tailnet.ts.net   # diagnose one host
npm run doctor -- --all --redact                 # diagnose all online machines, names and IPs hidden (safe to project)
npm run check-secrets                            # before commit/push: look for tokens and real host names
```
