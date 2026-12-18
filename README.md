<p align="center"><img src="app/assets/icon/macos.png" width="96" alt=""></p>

<h1 align="center">Moksa Remote</h1>

<p align="center">An unofficial phone app for <a href="https://tailremote.com">TailRemote</a>: remember your computers, see why one won't connect, and control it comfortably from your phone.</p>

<p align="center"><a href="https://github.com/Moksa1123/tailremote-app/releases/latest"><b>Download</b></a> (Android · macOS) · <a href="GUIDE.md">Guide</a> (<a href="GUIDE.md#en">English</a> · <a href="GUIDE.md#zh-TW">繁體中文</a> · <a href="GUIDE.md#ja">日本語</a> · <a href="GUIDE.md#ko">한국어</a>)</p>

<p align="center">
  <img src="images/computers.webp" width="200" alt="Computer list: each computer shows whether it can connect">
  <img src="images/diagnosis.webp" width="200" alt="Diagnosis: step-by-step view of where the connection fails">
  <img src="images/viewer-portrait.webp" width="200" alt="Portrait: key bar at the bottom">
</p>

## What it does

- **Computer list**: every computer shows live whether it can connect; tap to connect.
- **Diagnosis**: when it fails, tells you why (Tailscale off, phone DNS, computer asleep…) and what to fix.
- **Phone key bar**: Ctrl, Alt, Win / Cmd, Esc, arrows, F-keys, shortcuts and typing with your own input method.
- **Mouse and touch**: on-screen mouse buttons, adjustable pointer size, two-finger panning when zoomed in.
- **One-tap unlock**: save a computer's login password and unlock its lock screen with one tap (Android).

The app's interface is in Traditional Chinese for now.

## Get started

1. Install the TailRemote host and Tailscale on the computer, and Tailscale on your phone.
2. Install Moksa Remote from [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) (Android APK, or the macOS zip).
3. Add the computer's address, e.g. `my-pc.example-tailnet.ts.net`, and tap connect.

Setup details, troubleshooting and building from source: see the [Guide](GUIDE.md).

## License

[AGPL-3.0-only](LICENSE). Third-party components: [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md). The moksa logo used as the app icon is a trademark and not covered by the AGPL.

Not affiliated with TailRemote ([GitHub](https://github.com/LewisOrton/tailremote), Lewis Orton) or Tailscale Inc.
