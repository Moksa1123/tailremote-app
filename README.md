# RemoGate 遙控門

**TailRemote 的非官方原生 App（Android／macOS）**：記住家裡每台電腦的網址，一步步診斷為什麼連不上，然後在 App 裡直接操作遠端桌面，並補上手機打不出來的鍵、快捷鍵、中文輸入、直式／橫式與平板版面。

> 本專案與 [TailRemote](https://tailremote.com)（Lewis Orton）及 Tailscale Inc. 無關聯。被控制的電腦要先裝好 TailRemote 主機與 Tailscale。

## 功能

- 🖥 **App 內遠端桌面**：直接顯示 TailRemote 主機的畫面（不用另開瀏覽器，也不受瀏覽器「安全 DNS」影響）。
- ⌨️ **鍵盤列**：Ctrl／Alt／Shift／Win（Mac 主機顯示 ⌃⌥⇧⌘，點一下用一次、長按鎖住）、Esc、Tab、方向鍵、Home／End、PgUp／PgDn、Del、F1–F12。
- 🀄 **文字輸入**：用手機或 Mac 自己的輸入法打中文再送出；可把裝置剪貼簿直接打進遠端。
- ⚡ **快捷鍵面板**：依主機是 Windows 或 Mac 自動切換——Alt+Tab、Win+D、Ctrl+Alt+Del、工作管理員、⌘Tab、Spotlight、截圖、鎖定…
- 🔊 **媒體鍵**：音量＋／−、靜音、播放／暫停。
- 🧩 **自訂巨集**：把一串按鍵、文字、等待存起來一鍵執行（例如 `Win+R` → `text: notepad` → `Enter`）。
- 🔄 **直式／橫式**：自動、鎖直式、鎖橫式。
- 🖼 **macOS**：全螢幕（⌃⌘F）、擷取遠端畫面存到「下載」。
- 🕘 **連線紀錄**：只存在本機，主機卡片顯示上次連線時間。
- 📱 **平板與寬視窗**：側邊導覽、多欄卡片、大按鈕鍵盤列；實體鍵盤（藍牙鍵盤、鍵盤套）直接可用。
- 🩺 **診斷**：Tailscale 介面 → 系統 DNS → MagicDNS → TLS 憑證 → 主機狀態，一步步告訴你卡在哪；能分辨「主機正常、是這台裝置的 DNS 問題」。
- 🛟 **DNS 救援模式（Android）**：手機 DNS 查不到主機（私人 DNS、其他 VPN 搶走 DNS）時，App 自動用 MagicDNS 找到主機再連，不用改手機設定。
- 🔁 **直連備案**：手機查不到名稱時改用 `http://100.x.x.x:7444`（主機的 LAN／VPN 直連模式）。
- 🎤 **工作坊**：上台前檢查清單、每台主機的 QR code。
- 🔒 不存 token、不收集資料、沒有自己的伺服器。

## 安裝與執行

### Android

從 [Releases](https://github.com/Moksa1123/tailremote-app/releases) 下載 `RemoGate-*.apk` 安裝（要允許「安裝不明來源的 App」）。目前是測試版簽章。

### macOS

從 Releases 下載 `RemoGate-macos.zip`，解壓後把 `RemoGate.app` 拖到「應用程式」。目前沒有 Apple 公證，第一次開啟要在 Finder 按右鍵 →「打開」。

### 自己編譯

需要 Flutter 3.50 以上。

```bash
cd app
flutter pub get
flutter test                 # 單元測試
flutter build apk --release  # Android：build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS（要在 Mac 上，需 Xcode）
```

## 使用方式

1. 在被控制的電腦打開 TailRemote，複製它顯示的網址（像 `https://my-pc.example-tailnet.ts.net:7443`）。
2. RemoGate →「新增電腦」→ 貼上。不要用 `https://100.x.x.x`，憑證只認完整名稱。
3. 綠燈（或黃燈「DNS 救援模式」）就按「連線」；紅燈按「診斷」。
4. 遠端畫面左下角：⋯ 選單（鍵盤列、快捷鍵、直式／橫式、重新整理）、⌨️ 開關鍵盤列。Mac 上 ⌘⇧K 也能開關鍵盤列。

## 電腦上的命令列工具

需要 Node.js 20 以上，不用安裝套件。

```bash
npm test                                         # 工具的單元測試
npm run doctor -- my-pc.example-tailnet.ts.net   # 診斷一台主機
npm run doctor -- --all --redact                 # 診斷所有在線機器，遮掉名稱和 IP（可投影）
npm run check-secrets                            # commit／push 前檢查有沒有 token、真實主機名稱
```

## 專案結構

| 路徑 | 內容 |
|---|---|
| `app/` | Flutter App（Android＋macOS） |
| `app/lib/src/hosts.dart` | 網址解析與驗證 |
| `app/lib/src/probe.dart`、`magicdns.dart` | 連線診斷 |
| `app/lib/src/viewer_page.dart` | 遠端桌面（WebView）與鍵盤列、快捷鍵、直式／橫式 |
| `app/lib/src/remote_input.dart` | 快捷鍵定義與送鍵／送文字的 JS 橋接 |
| `tools/` | `doctor.mjs`（診斷 CLI）、`check-secrets.mjs`（機密掃描） |
| `docs/設計.md` | 設計文件：協定研究、框架比較、WebView vs 自己實作、架構、安全性、授權 |

## 授權

[GNU AGPL-3.0](LICENSE)（AGPL-3.0-only）。散布修改版時要用相同授權並提供原始碼。第三方元件見 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)。

App 圖示使用的 moksa 標誌（`app/assets/icon/` 與各平台圖示檔）是商標，不在 AGPL 授權範圍內；散布修改版請換成你自己的圖示。

---

## English

**RemoGate** is an unofficial native companion app (Android & macOS, built with Flutter) for [TailRemote](https://tailremote.com), the open-source browser remote desktop over Tailscale. It stores your hosts' full MagicDNS URLs, runs step-by-step diagnostics (Tailscale interface → system DNS → direct MagicDNS query → TLS with SNI → host status) that can tell "host is fine, this device's DNS bypasses MagicDNS" apart from other failures, and opens the host's own viewer inside an in-app WebView. On top of the viewer it adds native controls: a key bar with sticky/lockable modifiers, arrows, F1–F12, an IME-friendly text box (Chinese input), OS-aware shortcut panels (Alt+Tab, Ctrl+Alt+Del, ⌘Tab, Spotlight…), orientation lock, and tablet/wide-window layouts. It supports TailRemote's LAN/VPN direct mode as a DNS-free fallback, never stores tokens, and has no servers of its own. Not affiliated with TailRemote or Tailscale Inc. Licensed under AGPL-3.0-only.
