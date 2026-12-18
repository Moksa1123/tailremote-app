<a id="top"></a>

# Moksa Remote Guide

[English](#en) · [繁體中文](#zh-TW) · [日本語](#ja) · [한국어](#ko)

<a id="en"></a>

## English

### Why

TailRemote lets you control a computer from a browser. On a phone, though:

- The URL is long and hard to remember, and you have to find it again on every new device.
- When it fails you get a blank page, with no hint whether the computer is asleep, Tailscale is off, or the phone's DNS is the problem.
- The phone keyboard has no Ctrl, Alt, Esc or F1–F12, and typing in CJK input methods is awkward.

Moksa Remote handles all three: **remember computers → diagnose → comfortable remote control**.

### Features

**Connect and diagnose**
- 🖥 **Computer list**: every computer shows "can connect / can't connect / backup route" live; tap to connect.
- 🩺 **Step-by-step diagnosis**: Tailscale interface → system DNS → MagicDNS → TLS certificate → host status, in plain language, with what to fix.
- 🛟 **DNS rescue (Android)**: if the phone's DNS can't resolve the computer (Private DNS, another VPN), the app looks it up through MagicDNS itself and connects anyway, with no phone settings to change.
- 🔁 **Direct mode fallback**: also supports TailRemote's LAN/VPN direct mode (`http://100.x.x.x:7444`).

**Remote control**
- ⌨️ **Phone key bar**: Ctrl / Alt / Win (Ctrl / Opt / Cmd for Mac hosts), Esc, Tab, arrow pad, ⋯ more keys, ⌨ typing.
  - Tap a modifier once to apply it to the next key only; double-tap to lock it; long-press Ctrl / Win to open shortcuts.
- ✥ **Floating arrow pad**: hold to repeat; drag it anywhere or snap it to a corner.
- 🀄 **Typing row**: type with your phone's own input method (Chinese, Japanese, Korean…) and tap send; ↵ sends the text first, then presses Enter.
- ⚡ **Shortcut panel**: switches automatically for Windows or Mac hosts (Alt+Tab, Win+D, Task Manager, ⌘Tab, Spotlight, screenshots…).
- 🧰 **⋯ More keys**: F1–F12, Home / End / PgUp / PgDn, Del, Ins, PrtSc, Ctrl+Alt+Del (Windows hosts only; press and hold, to prevent accidents). For Mac hosts, Ins, PrtSc and the media keys are hidden because a Mac can't receive them.
- 🧩 **Custom macros**: save a sequence of keys, text and pauses and run it with one tap.
- 🔊 **Media keys**: volume, mute, play / pause.

- 🔓 **One-tap unlock (Android)**: save the computer's login password, then unlock its lock screen or screensaver with one tap (see below).

**Layouts**
- 📱 **Phone, portrait**: key bar at the bottom, remote screen as large as possible above it.
- 🔄 **Phone, landscape**: the key bar moves into the left black bar (clear of the notch and gesture area) and the remote screen keeps its full height; while typing, only the input row is shown.
- 📲 **Tablet**: full key bar with large buttons; on-screen keys hide automatically when a Bluetooth keyboard or keyboard case is attached.
- 💻 **macOS**: full screen (⌃⌘F), ⌘⇧K to toggle the key bar, and capturing the remote screen to Downloads.
- ♿ Targets WCAG 2.2 AA: touch targets of at least 48 dp, TalkBack and large text support, light/dark theme following the system.

**Privacy**
- 🔒 No tokens stored, no data collected, no servers of our own; connection history stays on the device.

### Requirements

| Item | Notes |
|---|---|
| Computer to control | TailRemote host installed and running (Windows / macOS / Linux) |
| Tailscale | Computer and phone signed in to the same tailnet, with MagicDNS enabled |
| Phone / Mac | Android 7.0 or later, or macOS |

### Install

**Android**: download the latest `.apk` from [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) and open it on your phone. You'll need to allow installing apps from unknown sources.

**macOS**: download the `-macos.zip` from [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) and unzip it (Apple silicon and Intel). It isn't notarized: the first time, open it, then go to System Settings › Privacy & Security and click "Open Anyway". One-tap unlock is Android-only for now.

**Build from source** (Flutter 3.50 or later):

```bash
cd app
flutter pub get
flutter test                 # unit tests
flutter build apk --release  # Android: build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS (on a Mac with Xcode)
```

### Getting started

1. On the computer you want to control, open TailRemote and copy the URL it shows, e.g. `https://my-pc.example-tailnet.ts.net:7443`.
   - You can also tap the computer in the phone's Tailscale app and copy `my-pc.example-tailnet.ts.net`. Moksa Remote adds `https://` and `:7443` for you.
   - Don't use `https://100.x.x.x`: the certificate only matches the full name.
2. Moksa Remote → 新增電腦 (Add computer) → paste → 加入 (Add).
3. If it says 可以連線 (can connect), tap 連線 (Connect). If not, open it to see the diagnosis.

### ⚠️ Tailscale settings on the phone (important)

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

### Using the remote screen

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

### One-tap unlock (Android)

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

### Command-line tools

Node.js 20 or later, no packages to install.

```bash
npm test                                         # tool unit tests
npm run doctor -- my-pc.example-tailnet.ts.net   # diagnose one host
npm run doctor -- --all --redact                 # diagnose all online machines, names and IPs hidden (safe to project)
npm run check-secrets                            # before commit/push: look for tokens and real host names
```

### Project layout

| Path | Contents |
|---|---|
| `app/` | Flutter app (Android + macOS) |
| `app/lib/src/hosts.dart` | URL parsing and validation |
| `app/lib/src/probe.dart`, `magicdns.dart`, `dns_rescue.dart` | Diagnosis and DNS rescue |
| `app/lib/src/ui/viewer_shell.dart` | Remote screen shell: portrait / landscape layouts, toolbar |
| `app/lib/src/ui/key_pill.dart`, `key_bar.dart` | Phone key bar, arrow pad, typing row; tablet key bar |
| `app/lib/src/remote_input.dart` | Shortcut definitions and the JS bridge that sends keys and text |
| `tools/` | `doctor.mjs` (diagnosis CLI), `check-secrets.mjs` (secret scan) |

<p align="right"><a href="#top">↑</a></p>

---

<a id="zh-TW"></a>

## 繁體中文

### 為什麼要用

TailRemote 用瀏覽器就能遠端操作電腦，但在手機上常遇到：

- 網址太長記不住，換手機又要重找。
- 連不上時只看到空白頁，不知道是電腦睡著、Tailscale 沒開，還是手機 DNS 的問題。
- 手機鍵盤沒有 Ctrl、Alt、Esc、F1–F12，中文輸入也不好用。

Moksa Remote 把這三件事做好：**記住電腦 → 診斷 → 好用的遠端操作**。

### 功能

**連線與診斷**
- 🖥 **電腦清單**：每台電腦即時顯示「可以連線／連不上／備用路線」，點一下就連。
- 🩺 **一步步診斷**：Tailscale 介面 → 系統 DNS → MagicDNS → TLS 憑證 → 主機狀態，用白話說明卡在哪、怎麼修。
- 🛟 **DNS 救援（Android）**：手機的 DNS 查不到電腦（私人 DNS、其他 VPN）時，App 自己用 MagicDNS 找到電腦再連，不用改手機設定。
- 🔁 **直連備案**：也支援 TailRemote 的 LAN／VPN 直連模式（`http://100.x.x.x:7444`）。

**遠端操作**
- ⌨️ **手機按鍵列**：Ctrl／Alt／Win（Mac 主機顯示 Ctrl／Opt／Cmd）、Esc、Tab、方向鍵、⋯ 更多鍵、⌨ 打字。
  - 修飾鍵點一下＝只套用到下一個鍵；快速點兩下＝鎖住；長按 Ctrl／Win 開快捷鍵。
- ✥ **浮動方向鍵**：按住會連續移動；可以拖曳，或選放在四個角。
- 🀄 **打字列**：用手機自己的輸入法打中文再按送出；按 ↵ 會先送出文字再按 Enter。
- ⚡ **快捷鍵面板**：依主機是 Windows 或 Mac 自動切換（Alt+Tab、Win+D、工作管理員、⌘Tab、Spotlight、截圖…）。
- 🧰 **⋯ 更多鍵**：F1–F12、Home／End／PgUp／PgDn、Del、Ins、PrtSc、Ctrl+Alt+Del（只在 Windows 主機出現，要長按，避免誤觸）。連到 Mac 主機時，Ins、PrtSc 和媒體鍵會自動隱藏（Mac 收不到這些鍵）。
- 🧩 **自訂巨集**：把一串按鍵、文字、等待存起來一鍵執行。
- 🔊 **媒體鍵**：音量、靜音、播放／暫停。

- 🔓 **一鍵解鎖（Android）**：存好電腦的登入密碼，遇到鎖定畫面或螢幕保護程式按一下就解開（見下方）。

**版面**
- 📱 **手機直式**：按鍵列在底部，遠端畫面在上面盡量放大。
- 🔄 **手機橫式**：按鍵列收進左側黑邊（會避開瀏海與手勢區），遠端畫面保持全高；打字時只留輸入列。
- 📲 **平板**：大按鈕的完整鍵盤列；接藍牙鍵盤或鍵盤套時自動收起螢幕上的按鍵。
- 💻 **macOS**：全螢幕（⌃⌘F）、⌘⇧K 開關鍵盤列、擷取遠端畫面存到「下載」。
- ♿ 以 WCAG 2.2 AA 為目標：觸控目標至少 48dp、支援 TalkBack 與放大字級、深淺色跟著系統。

**隱私**
- 🔒 不存 token、不收集資料、沒有自己的伺服器；連線紀錄只存在本機。

### 需要什麼

| 項目 | 說明 |
|---|---|
| 被控制的電腦 | 裝好 [TailRemote](https://tailremote.com) 主機（Windows／macOS／Linux），並開著 |
| Tailscale | 電腦和手機都登入同一個 tailnet，並啟用 MagicDNS |
| 手機／Mac | Android 7.0 以上，或 macOS |

### 安裝

**Android**：到 [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) 下載最新的 `.apk`，在手機上打開安裝。要允許「安裝不明來源的 App」。

**macOS**：到 [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) 下載 `-macos.zip` 解壓縮（Apple 晶片和 Intel 都能用）。沒有經過 Apple 公證，第一次打開後要到 系統設定 › 隱私權與安全性 按「強制打開」。一鍵解鎖目前只有 Android 版。

**自己編譯**（需要 Flutter 3.50 以上）：

```bash
cd app
flutter pub get
flutter test                 # 單元測試
flutter build apk --release  # Android：build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS（要在 Mac 上，需 Xcode）
```

### 開始使用

1. 在被控制的電腦打開 TailRemote，複製它顯示的網址，例如 `https://my-pc.example-tailnet.ts.net:7443`。
   - 也可以在手機的 Tailscale App 點那台電腦，複製 `my-pc.example-tailnet.ts.net`，App 會自動補上 `https://` 和 `:7443`。
   - 不要用 `https://100.x.x.x`：安全憑證只認完整名稱。
2. Moksa Remote →「新增電腦」→ 貼上 → 加入。
3. 顯示「可以連線」就按「連線」；連不上就點進去看診斷。

### ⚠️ 手機上的 Tailscale 設定（很重要）

連不上時，最常見的原因在手機，不在電腦：

| 檢查 | 怎麼做 |
|---|---|
| **應用程式分流（Split tunneling）** | Tailscale App → 設定 → Split tunneling。如果有開：確認 **Moksa Remote 沒有被排除**；若是「只有勾選的 App 走 Tailscale」，就把 Moksa Remote 勾起來。改完把 Moksa Remote 從最近使用的 App 滑掉再重開。 |
| **私人 DNS** | Android 設定 → 網路 → 私人 DNS，設成「自動」或「關閉」。指定 DNS 伺服器會讓系統查不到電腦名稱（Moksa Remote 會改走備用路線，但手機瀏覽器會打不開）。 |
| **其他 VPN** | 同時只能有一個 VPN。開著其他 VPN 時，Tailscale 會被擠掉。 |
| **Tailscale 有沒有連上** | Tailscale App 首頁要顯示 Connected。 |

**診斷畫面怎麼看**

| 診斷結果 | 意思 | 怎麼修 |
|---|---|---|
| 這台裝置的 Tailscale 沒連上 | 手機沒開 Tailscale | 打開 Tailscale App 並連線 |
| 找不到電腦名稱，但 Tailscale 找得到 | 手機 DNS 繞過了 MagicDNS | App 會自動走備用路線；要根治就關私人 DNS／其他 VPN |
| Tailscale 也找不到這台電腦 | Moksa Remote 的網路沒經過 Tailscale，或名稱打錯 | 先檢查上面的「應用程式分流」，再核對名稱 |
| 電腦沒有回應 | 電腦睡著、TailRemote 沒開，或 Tailscale Serve 沒啟用 | 叫醒電腦、打開 TailRemote |
| 憑證有問題 | 名稱不對或憑證還沒簽好 | 用 TailRemote 顯示的完整網址 |

### 連線畫面怎麼用

| 動作 | 手機 | 平板／Mac |
|---|---|---|
| 顯示／收起按鍵列 | 工具列的 ⌨ | 工具列的 ⌨；Mac 也可按 ⌘⇧K |
| 只按一次 Ctrl | 點一下 Ctrl，再按下一個鍵 | 同左 |
| 鎖住 Ctrl | 快速點兩下（再點一下解除） | 同左 |
| 打中文 | 按鍵列最右邊的 ⌨ → 打字 → 送出 | 按鍵列的「打字」 |
| 方向鍵 | ✥ 開浮動方向鍵，按住連續移動 | 鍵盤列的方向鍵 |
| 結束連線 | 工具列「結束連線」，或按返回鍵 | 同左 |

**滑鼠與觸控**由 TailRemote 檢視器本身處理（不是 Moksa Remote 的按鍵列）。預設是「觸控板模式」：

| 手勢 | 效果 |
|---|---|
| 單指拖曳 | 移動游標 |
| 點一下 | 在游標位置按左鍵 |
| 長按約 0.5 秒再拖 | 按住左鍵拖曳 |
| 雙指點一下 | 右鍵 |
| 雙指平行拖曳 | 沒放大時：捲動遠端畫面；放大後：移動畫面（Moksa Remote 加的，可在設定關掉） |
| 雙指張合 | 放大／縮小（只放大手機上的畫面） |
| 三指拖曳 | 放大後移動畫面（TailRemote 原本的做法，照樣能用） |
| 檢視器工具列的「Mouse」 | 顯示畫面上的滑鼠鍵（左鍵、滾輪、右鍵），並在觸控板模式與直接點擊模式（手指點哪，游標就在哪）之間切換 |

畫面上的滾輪：上下滑＝捲動；拖開後停住不放＝持續捲動；點一下＝中鍵。

Moksa Remote 在手機上把 TailRemote 的滑鼠鍵改成貼邊的長方形：直著拿放在下方、橫著拿放在右側黑邊，不擋畫面。到「設定 › 滑鼠與觸控」（連線中也可以從 ⋯ 進去）可以改回 TailRemote 原樣、把滑鼠鍵調大、把游標調大，或關掉放大後的雙指移動；改了馬上生效。

### 一鍵解鎖（Android）

電腦停在鎖定畫面或螢幕保護程式時，Moksa Remote 可以幫你輸入登入密碼。

1. 電腦清單 → 電腦右邊的 ⋯ →「登入密碼」→ 輸入密碼 →「儲存」，再用指紋、臉或手機密碼確認。
2. 連線時：⋯ →「解鎖電腦」→ 確認畫面是登入畫面 → 驗證 → 密碼會一個鍵一個鍵送出，最後按 Enter。

| 需要 | 說明 |
|---|---|
| Mac | 在 TailRemote 打開「Remote unlock」，並到 系統設定 › 一般 › 登入項目，允許 TailRemote 在背景執行 |
| Windows | TailRemote 的 Remote Unlock 要開著（預設打開）。重開機後也想連得上，在電腦上執行 `tailscale set --unattended`。可以設定先送 Ctrl+Alt+Del |
| 兩者 | Caps Lock 要關、鍵盤配置是美式。剛開機還沒人登入過（包括 FileVault 畫面）時不能用 |

- 只能用英文字母、數字和美式鍵盤上的符號。
- 密碼用手機安全硬體裡的金鑰加密，每次儲存或使用都要驗證指紋、臉或手機密碼。拿掉手機螢幕鎖，存的密碼就會失效。
- Moksa Remote 不參與手機備份，換手機後電腦清單和密碼都要重新設定。

### 電腦上的命令列工具

需要 Node.js 20 以上，不用安裝套件。

```bash
npm test                                         # 工具的單元測試
npm run doctor -- my-pc.example-tailnet.ts.net   # 診斷一台主機
npm run doctor -- --all --redact                 # 診斷所有在線機器，遮掉名稱和 IP（可投影）
npm run check-secrets                            # commit／push 前檢查有沒有 token、真實主機名稱
```

### 專案結構

| 路徑 | 內容 |
|---|---|
| `app/` | Flutter App（Android＋macOS） |
| `app/lib/src/hosts.dart` | 網址解析與驗證 |
| `app/lib/src/probe.dart`、`magicdns.dart`、`dns_rescue.dart` | 連線診斷與 DNS 救援 |
| `app/lib/src/ui/viewer_shell.dart` | 連線畫面外殼：直式／橫式版面、工具列 |
| `app/lib/src/ui/key_pill.dart`、`key_bar.dart` | 手機按鍵列、方向鍵、打字列；平板鍵盤列 |
| `app/lib/src/remote_input.dart` | 快捷鍵定義與送鍵／送文字的 JS 橋接 |
| `tools/` | `doctor.mjs`（診斷 CLI）、`check-secrets.mjs`（機密掃描） |

<p align="right"><a href="#top">↑</a></p>

---

<a id="ja"></a>

## 日本語

### なぜ Moksa Remote？

TailRemote はブラウザだけでパソコンを遠隔操作できますが、スマホでは次のような問題がよく起きます。

- URL が長くて覚えられず、スマホを替えるたびに探し直す。
- つながらないと真っ白な画面だけで、パソコンがスリープ中なのか、Tailscale がオフなのか、スマホの DNS の問題なのか分からない。
- スマホのキーボードには Ctrl、Alt、Esc、F1〜F12 がなく、日本語入力も使いにくい。

Moksa Remote はこの 3 つを解決します：**パソコンを覚える → 診断する → 快適に操作する**。

### 機能

**接続と診断**
- 🖥 **パソコン一覧**：各パソコンに「接続できる／接続できない／予備ルート」をリアルタイム表示。タップで接続。
- 🩺 **ステップごとの診断**：Tailscale インターフェース → システム DNS → MagicDNS → TLS 証明書 → ホストの状態。どこで止まっているか、どう直すかを分かりやすく説明します。
- 🛟 **DNS レスキュー（Android）**：スマホの DNS でパソコン名を引けない場合（プライベート DNS、他の VPN）、アプリが自分で MagicDNS に問い合わせて接続します。スマホの設定変更は不要です。
- 🔁 **直接接続の予備手段**：TailRemote の LAN／VPN 直接接続モード（`http://100.x.x.x:7444`）にも対応。

**リモート操作**
- ⌨️ **スマホ用キーバー**：Ctrl／Alt／Win（Mac ホストでは Ctrl／Opt／Cmd）、Esc、Tab、方向キー、⋯ その他のキー、⌨ 文字入力。
  - 修飾キーは 1 回タップで次のキーにだけ適用、すばやく 2 回タップでロック、Ctrl／Win の長押しでショートカットを開きます。
- ✥ **フローティング方向キー**：押し続けると連続入力。ドラッグで移動、または四隅に配置。
- 🀄 **入力欄**：スマホのいつもの入力方式（日本語・中国語・韓国語など）で入力して送信。↵ を押すと文字を送ってから Enter を押します。
- ⚡ **ショートカットパネル**：ホストが Windows か Mac かで自動切り替え（Alt+Tab、Win+D、タスクマネージャー、⌘Tab、Spotlight、スクリーンショットなど）。
- 🧰 **⋯ その他のキー**：F1〜F12、Home／End／PgUp／PgDn、Del、Ins、PrtSc、Ctrl+Alt+Del（Windows ホストのみ表示、誤操作防止のため長押し）。Mac ホストでは、Mac が受け取れない Ins、PrtSc、メディアキーは自動で隠れます。
- 🧩 **カスタムマクロ**：キー・文字・待ち時間の組み合わせを保存し、ワンタップで実行。
- 🔊 **メディアキー**：音量、ミュート、再生／一時停止。

- 🔓 **ワンタップ解除（Android）**：パソコンのログインパスワードを保存しておけば、ロック画面やスクリーンセーバーをワンタップで解除できます（下記参照）。

**レイアウト**
- 📱 **スマホ縦向き**：キーバーは下部、リモート画面はその上にできるだけ大きく表示。
- 🔄 **スマホ横向き**：キーバーは左の黒帯へ（ノッチやジェスチャー領域を避けます）、リモート画面は高さいっぱい。入力中は入力欄だけを表示。
- 📲 **タブレット**：大きなボタンのフルキーバー。Bluetooth キーボードやキーボードケースをつなぐと画面上のキーは自動で隠れます。
- 💻 **macOS**：フルスクリーン（⌃⌘F）、⌘⇧K でキーバーの表示切り替え、リモート画面を「ダウンロード」に保存。
- ♿ WCAG 2.2 AA を目標：タッチ領域は 48dp 以上、TalkBack と大きな文字に対応、ライト／ダークはシステムに追従。

**プライバシー**
- 🔒 トークンを保存せず、データを収集せず、独自のサーバーもありません。接続履歴は端末内にだけ保存されます。

### 必要なもの

| 項目 | 説明 |
|---|---|
| 操作するパソコン | [TailRemote](https://tailremote.com) ホストをインストールして起動しておく（Windows／macOS／Linux） |
| Tailscale | パソコンとスマホが同じ tailnet にログインし、MagicDNS が有効 |
| スマホ／Mac | Android 7.0 以降、または macOS |

### インストール

**Android**：[Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) から最新の `.apk` をダウンロードし、スマホで開いてインストールします。「提供元不明のアプリ」を許可する必要があります。

**macOS**：[Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) から `-macos.zip` をダウンロードして展開します（Apple シリコン・Intel 両対応）。Apple の公証を受けていないため、初回は一度開いてから システム設定 › プライバシーとセキュリティ で「このまま開く」を押してください。ワンタップ解除は現在 Android 版のみです。

**ソースからビルド**（Flutter 3.50 以降）：

```bash
cd app
flutter pub get
flutter test                 # 単体テスト
flutter build apk --release  # Android：build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS（Xcode のある Mac で）
```

### 使い始める

1. 操作したいパソコンで TailRemote を開き、表示される URL（例：`https://my-pc.example-tailnet.ts.net:7443`）をコピーします。
   - スマホの Tailscale アプリでパソコンをタップし、`my-pc.example-tailnet.ts.net` をコピーしても構いません。`https://` と `:7443` は自動で補われます。
   - `https://100.x.x.x` は使わないでください。証明書は完全な名前にしか一致しません。
2. Moksa Remote →「新增電腦」（パソコンを追加）→ 貼り付け →「加入」（追加）。
3. 「可以連線」（接続できる）と表示されたら「連線」（接続）をタップ。つながらない場合は開いて診断を確認します。

### ⚠️ スマホの Tailscale 設定（重要）

つながらない原因の多くは、パソコンではなくスマホ側にあります。

| 確認項目 | 方法 |
|---|---|
| **スプリットトンネリング（Split tunneling）** | Tailscale アプリ → 設定 → Split tunneling。オンの場合、**Moksa Remote が除外されていないこと**を確認。「選んだアプリだけ Tailscale を使う」設定なら Moksa Remote を追加。変更後、Moksa Remote を最近使ったアプリから閉じて開き直します。 |
| **プライベート DNS** | Android の設定 → ネットワーク → プライベート DNS を「自動」または「オフ」に。DNS サーバーを指定するとパソコン名を引けなくなります（Moksa Remote は予備ルートでつなぎますが、スマホのブラウザでは開けません）。 |
| **他の VPN** | VPN は同時に 1 つしか使えません。他の VPN をオンにすると Tailscale が外れます。 |
| **Tailscale は接続中？** | Tailscale アプリに Connected と表示されていること。 |

**診断結果の見方**

| 診断結果 | 意味 | 対処 |
|---|---|---|
| この端末の Tailscale がつながっていない | スマホの Tailscale がオフ | Tailscale アプリを開いて接続 |
| パソコン名が見つからないが、Tailscale では見つかる | スマホの DNS が MagicDNS を経由していない | アプリが自動で予備ルートを使用。根本的にはプライベート DNS／他の VPN をオフに |
| Tailscale でも見つからない | Moksa Remote の通信が Tailscale を通っていない、または名前の誤り | 上のスプリットトンネリングを確認し、名前も確認 |
| パソコンが応答しない | スリープ中、TailRemote が起動していない、または Tailscale Serve が無効 | パソコンを起こし、TailRemote を開く |
| 証明書の問題 | 名前の誤り、または証明書がまだ発行されていない | TailRemote が表示する完全な URL を使う |

### 接続画面の使い方

| 操作 | スマホ | タブレット／Mac |
|---|---|---|
| キーバーの表示／非表示 | ツールバーの ⌨ | ツールバーの ⌨、Mac では ⌘⇧K |
| Ctrl を 1 回だけ押す | Ctrl をタップしてから次のキー | 同じ |
| Ctrl をロック | すばやく 2 回タップ（もう一度タップで解除） | 同じ |
| 日本語を入力 | キーバー右端の ⌨ → 入力 → 送信 | キーバーの「打字」（入力） |
| 方向キー | ✥ でフローティング方向キーを開き、押し続けで連続入力 | キーバーの方向キー |
| 接続を終了 | ツールバーの「結束連線」（接続を終了）、または戻る | 同じ |

**マウスとタッチ操作**は Moksa Remote のキーバーではなく、TailRemote のビューアー自体が処理します。標準は「トラックパッドモード」です：

| ジェスチャー | 動作 |
|---|---|
| 1 本指でドラッグ | ポインターを移動 |
| タップ | ポインターの位置で左クリック |
| 約 0.5 秒長押ししてからドラッグ | 左ボタンを押したままドラッグ |
| 2 本指でタップ | 右クリック |
| 2 本指で平行にドラッグ | 拡大していないとき：リモート画面をスクロール。拡大中：表示位置を移動（Moksa Remote の追加機能、設定でオフにできます） |
| ピンチ | 拡大／縮小（スマホ側の表示だけ） |
| 3 本指でドラッグ | 拡大中に表示位置を移動（TailRemote 本来の操作、そのまま使えます） |
| ビューアーのツールバーの「Mouse」 | 画面上のマウスボタン（左、ホイール、右）を表示し、トラックパッドモードと直接タッチモード（指で触れた位置にポインターが移動）を切り替え |

画面上のホイール：上下にスライドでスクロール、引き離して止めたままにすると連続スクロール、タップで中クリック。

スマホでは、Moksa Remote が TailRemote のマウスボタンを画面の端に沿った長方形にします：縦向きは下、横向きは右側の黒い余白に置くので、画面を隠しません。「設定 › 滑鼠與觸控」（マウスとタッチ。接続中は ⋯ からも開けます）で、TailRemote 本来のボタンに戻す、ボタンやポインターを大きくする、拡大中の 2 本指移動をオフにする、ができます。変更はすぐ反映されます。

### ワンタップ解除（Android）

パソコンがロック画面やスクリーンセーバーのとき、Moksa Remote がログインパスワードを代わりに入力します。

1. パソコン一覧 → パソコンの右の ⋯ →「登入密碼」（ログインパスワード）→ パスワードを入力 →「儲存」（保存）→ 指紋・顔・スマホの PIN で確認。
2. 接続中：⋯ →「解鎖電腦」（パソコンのロック解除）→ ログイン画面であることを確認 → 認証 → パスワードが 1 キーずつ送られ、最後に Enter が押されます。

| 必要なもの | 説明 |
|---|---|
| Mac | TailRemote で「Remote unlock」をオンにし、システム設定 › 一般 › ログイン項目 で TailRemote のバックグラウンド実行を許可 |
| Windows | TailRemote の Remote Unlock をオン（既定でオン）。再起動後も接続したい場合はパソコンで `tailscale set --unattended` を実行。先に Ctrl+Alt+Del を送る設定もあります |
| 共通 | Caps Lock はオフ、キーボード配列は US。再起動後まだ誰もログインしていない状態（FileVault 画面を含む）では使えません |

- 英字・数字・US キーボードの記号のみ使えます。
- パスワードはスマホのセキュアハードウェア内の鍵で暗号化され、保存・使用のたびに指紋・顔・PIN の認証が必要です。スマホの画面ロックを外すと、保存したパスワードは無効になります。
- Moksa Remote はスマホのバックアップ対象外です。機種変更後はパソコン一覧とパスワードを設定し直してください。

### コマンドラインツール

Node.js 20 以降。パッケージのインストールは不要です。

```bash
npm test                                         # ツールの単体テスト
npm run doctor -- my-pc.example-tailnet.ts.net   # 1 台のホストを診断
npm run doctor -- --all --redact                 # オンラインの全マシンを診断（名前と IP を伏せるので投影可）
npm run check-secrets                            # commit／push 前にトークンや実在のホスト名がないか確認
```

### プロジェクト構成

| パス | 内容 |
|---|---|
| `app/` | Flutter アプリ（Android＋macOS） |
| `app/lib/src/hosts.dart` | URL の解析と検証 |
| `app/lib/src/probe.dart`、`magicdns.dart`、`dns_rescue.dart` | 接続診断と DNS レスキュー |
| `app/lib/src/ui/viewer_shell.dart` | 接続画面の外枠：縦／横レイアウト、ツールバー |
| `app/lib/src/ui/key_pill.dart`、`key_bar.dart` | スマホ用キーバー、方向キー、入力欄、タブレット用キーバー |
| `app/lib/src/remote_input.dart` | ショートカット定義と、キー／文字を送る JS ブリッジ |
| `tools/` | `doctor.mjs`（診断 CLI）、`check-secrets.mjs`（機密情報スキャン） |

<p align="right"><a href="#top">↑</a></p>

---

<a id="ko"></a>

## 한국어

### 왜 Moksa Remote인가요?

TailRemote는 브라우저만으로 컴퓨터를 원격 제어할 수 있지만, 휴대폰에서는 이런 문제가 자주 생깁니다.

- 주소가 길어서 외우기 어렵고, 휴대폰을 바꿀 때마다 다시 찾아야 합니다.
- 연결이 안 되면 빈 화면만 나와서, 컴퓨터가 절전 중인지, Tailscale이 꺼졌는지, 휴대폰 DNS 문제인지 알 수 없습니다.
- 휴대폰 키보드에는 Ctrl, Alt, Esc, F1–F12가 없고, 한글 입력도 불편합니다.

Moksa Remote는 이 세 가지를 해결합니다: **컴퓨터 기억 → 진단 → 편한 원격 조작**.

### 기능

**연결과 진단**
- 🖥 **컴퓨터 목록**: 컴퓨터마다 "연결 가능 / 연결 불가 / 예비 경로"를 실시간으로 표시하고, 탭하면 연결됩니다.
- 🩺 **단계별 진단**: Tailscale 인터페이스 → 시스템 DNS → MagicDNS → TLS 인증서 → 호스트 상태. 어디서 막혔는지, 어떻게 고치는지 쉬운 말로 알려 줍니다.
- 🛟 **DNS 구조 (Android)**: 휴대폰 DNS가 컴퓨터 이름을 찾지 못할 때(비공개 DNS, 다른 VPN) 앱이 직접 MagicDNS에 물어서 연결합니다. 휴대폰 설정을 바꿀 필요가 없습니다.
- 🔁 **직접 연결 대안**: TailRemote의 LAN/VPN 직접 연결 모드(`http://100.x.x.x:7444`)도 지원합니다.

**원격 조작**
- ⌨️ **휴대폰 키 바**: Ctrl / Alt / Win(Mac 호스트는 Ctrl / Opt / Cmd), Esc, Tab, 방향키, ⋯ 더 많은 키, ⌨ 입력.
  - 보조 키를 한 번 탭하면 다음 키 하나에만 적용되고, 빠르게 두 번 탭하면 고정됩니다. Ctrl / Win을 길게 누르면 단축키가 열립니다.
- ✥ **떠 있는 방향키**: 누르고 있으면 계속 입력됩니다. 끌어서 옮기거나 네 모서리 중 하나에 둘 수 있습니다.
- 🀄 **입력 줄**: 휴대폰의 기본 입력기(한글, 중국어, 일본어 등)로 입력한 뒤 보냅니다. ↵를 누르면 글자를 먼저 보내고 Enter를 누릅니다.
- ⚡ **단축키 패널**: 호스트가 Windows인지 Mac인지에 따라 자동 전환(Alt+Tab, Win+D, 작업 관리자, ⌘Tab, Spotlight, 스크린샷 등).
- 🧰 **⋯ 더 많은 키**: F1–F12, Home / End / PgUp / PgDn, Del, Ins, PrtSc, Ctrl+Alt+Del(Windows 호스트에서만 표시, 실수 방지를 위해 길게 누르기). Mac 호스트에서는 Mac이 받을 수 없는 Ins, PrtSc, 미디어 키가 자동으로 숨겨집니다.
- 🧩 **사용자 매크로**: 키, 텍스트, 대기 시간을 묶어 저장하고 한 번에 실행합니다.
- 🔊 **미디어 키**: 볼륨, 음소거, 재생 / 일시 정지.

- 🔓 **원탭 잠금 해제(Android)**: 컴퓨터 로그인 비밀번호를 저장해 두면 잠금 화면이나 화면 보호기를 한 번에 풀 수 있습니다(아래 참고).

**레이아웃**
- 📱 **휴대폰 세로**: 키 바는 아래에, 원격 화면은 그 위에 최대한 크게 표시합니다.
- 🔄 **휴대폰 가로**: 키 바가 왼쪽 검은 여백으로 들어가고(노치와 제스처 영역은 피함), 원격 화면은 전체 높이를 유지합니다. 입력 중에는 입력 줄만 표시합니다.
- 📲 **태블릿**: 큰 버튼의 전체 키 바. 블루투스 키보드나 키보드 케이스를 연결하면 화면 키가 자동으로 숨겨집니다.
- 💻 **macOS**: 전체 화면(⌃⌘F), ⌘⇧K로 키 바 표시 전환, 원격 화면을 '다운로드'에 저장.
- ♿ WCAG 2.2 AA를 목표로 합니다: 터치 영역 48dp 이상, TalkBack과 큰 글꼴 지원, 라이트/다크 테마는 시스템을 따릅니다.

**개인정보**
- 🔒 토큰을 저장하지 않고, 데이터를 수집하지 않으며, 자체 서버도 없습니다. 연결 기록은 기기에만 저장됩니다.

### 준비물

| 항목 | 설명 |
|---|---|
| 제어할 컴퓨터 | [TailRemote](https://tailremote.com) 호스트 설치 후 실행(Windows / macOS / Linux) |
| Tailscale | 컴퓨터와 휴대폰이 같은 tailnet에 로그인되어 있고 MagicDNS가 켜져 있어야 함 |
| 휴대폰 / Mac | Android 7.0 이상 또는 macOS |

### 설치

**Android**: [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest)에서 최신 `.apk`를 내려받아 휴대폰에서 열어 설치하세요. '출처를 알 수 없는 앱 설치'를 허용해야 합니다.

**macOS**: [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest)에서 `-macos.zip`을 내려받아 압축을 푸세요(Apple 실리콘·Intel 모두 지원). Apple 공증을 받지 않았으므로 처음에는 한 번 연 뒤 시스템 설정 › 개인정보 보호 및 보안에서 '그래도 열기'를 누르세요. 원탭 잠금 해제는 현재 Android 버전만 지원합니다.

**소스에서 빌드** (Flutter 3.50 이상):

```bash
cd app
flutter pub get
flutter test                 # 단위 테스트
flutter build apk --release  # Android: build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS (Xcode가 있는 Mac에서)
```

### 시작하기

1. 제어할 컴퓨터에서 TailRemote를 열고 표시되는 주소(예: `https://my-pc.example-tailnet.ts.net:7443`)를 복사합니다.
   - 휴대폰의 Tailscale 앱에서 컴퓨터를 탭하고 `my-pc.example-tailnet.ts.net`을 복사해도 됩니다. `https://`와 `:7443`은 자동으로 붙습니다.
   - `https://100.x.x.x`는 쓰지 마세요. 인증서는 전체 이름에만 맞습니다.
2. Moksa Remote → '新增電腦'(컴퓨터 추가) → 붙여넣기 → '加入'(추가).
3. '可以連線'(연결 가능)이 보이면 '連線'(연결)을 탭합니다. 연결이 안 되면 들어가서 진단을 확인합니다.

### ⚠️ 휴대폰의 Tailscale 설정 (중요)

연결이 안 될 때 원인은 대부분 컴퓨터가 아니라 휴대폰에 있습니다.

| 확인 | 방법 |
|---|---|
| **스플릿 터널링(Split tunneling)** | Tailscale 앱 → 설정 → Split tunneling. 켜져 있다면 **Moksa Remote가 제외되어 있지 않은지** 확인하세요. '선택한 앱만 Tailscale 사용'이라면 Moksa Remote를 추가하세요. 바꾼 뒤에는 최근 앱에서 Moksa Remote를 닫고 다시 엽니다. |
| **비공개 DNS** | Android 설정 → 네트워크 → 비공개 DNS를 '자동' 또는 '사용 안 함'으로. DNS 서버를 지정하면 컴퓨터 이름을 찾지 못합니다(Moksa Remote는 예비 경로로 연결하지만 휴대폰 브라우저에서는 열리지 않습니다). |
| **다른 VPN** | VPN은 한 번에 하나만 쓸 수 있습니다. 다른 VPN을 켜면 Tailscale이 꺼집니다. |
| **Tailscale 연결 여부** | Tailscale 앱에 Connected가 표시되어야 합니다. |

**진단 결과 읽는 법**

| 진단 결과 | 의미 | 해결 |
|---|---|---|
| 이 기기의 Tailscale이 연결되지 않음 | 휴대폰의 Tailscale이 꺼져 있음 | Tailscale 앱을 열고 연결 |
| 컴퓨터 이름을 못 찾지만 Tailscale은 찾음 | 휴대폰 DNS가 MagicDNS를 거치지 않음 | 앱이 자동으로 예비 경로를 사용. 근본 해결은 비공개 DNS / 다른 VPN 끄기 |
| Tailscale도 컴퓨터를 못 찾음 | Moksa Remote의 통신이 Tailscale을 거치지 않거나 이름이 틀림 | 위의 스플릿 터널링을 확인한 뒤 이름 확인 |
| 컴퓨터가 응답하지 않음 | 절전 중, TailRemote 미실행, 또는 Tailscale Serve 비활성 | 컴퓨터를 깨우고 TailRemote 실행 |
| 인증서 문제 | 이름이 틀렸거나 인증서가 아직 발급되지 않음 | TailRemote가 보여 주는 전체 주소 사용 |

### 연결 화면 사용법

| 동작 | 휴대폰 | 태블릿 / Mac |
|---|---|---|
| 키 바 표시 / 숨기기 | 툴바의 ⌨ | 툴바의 ⌨, Mac에서는 ⌘⇧K |
| Ctrl 한 번만 누르기 | Ctrl을 탭한 뒤 다음 키 | 동일 |
| Ctrl 고정 | 빠르게 두 번 탭(다시 탭하면 해제) | 동일 |
| 한글 입력 | 키 바 오른쪽 끝의 ⌨ → 입력 → 보내기 | 키 바의 '打字'(입력) |
| 방향키 | ✥로 떠 있는 방향키를 열고, 누르고 있으면 계속 입력 | 키 바의 방향키 |
| 연결 종료 | 툴바의 '結束連線'(연결 종료) 또는 뒤로 가기 | 동일 |

**마우스와 터치 조작**은 Moksa Remote의 키 바가 아니라 TailRemote 뷰어가 직접 처리합니다. 기본값은 '트랙패드 모드'입니다:

| 제스처 | 동작 |
|---|---|
| 한 손가락 드래그 | 포인터 이동 |
| 탭 | 포인터 위치에서 왼쪽 클릭 |
| 약 0.5초 길게 누른 뒤 드래그 | 왼쪽 버튼을 누른 채 드래그 |
| 두 손가락 탭 | 오른쪽 클릭 |
| 두 손가락 평행 드래그 | 확대하지 않았을 때: 원격 화면 스크롤. 확대했을 때: 화면 이동(Moksa Remote가 추가한 기능, 설정에서 끌 수 있음) |
| 핀치 | 확대 / 축소(휴대폰 화면에서만) |
| 세 손가락 드래그 | 확대한 상태에서 화면 이동(TailRemote 원래 동작, 그대로 사용 가능) |
| 뷰어 툴바의 'Mouse' | 화면 마우스 버튼(왼쪽, 휠, 오른쪽)을 표시하고, 트랙패드 모드와 직접 터치 모드(손가락이 닿은 곳으로 포인터 이동)를 전환 |

화면 휠: 위아래로 밀면 스크롤, 멀리 끌어서 멈춰 두면 계속 스크롤, 탭하면 가운데 클릭.

휴대폰에서는 Moksa Remote가 TailRemote의 마우스 버튼을 가장자리에 붙은 직사각형으로 바꿉니다. 세로로 들면 아래쪽, 가로로 들면 오른쪽 검은 여백에 두어 화면을 가리지 않습니다. '설정 › 滑鼠與觸控'(마우스와 터치, 연결 중에는 ⋯에서도 열림)에서 TailRemote 원래 버튼으로 되돌리기, 버튼이나 포인터 크게 하기, 확대 중 두 손가락 이동 끄기를 할 수 있고, 바꾸면 바로 적용됩니다.

### 원탭 잠금 해제 (Android)

컴퓨터가 잠금 화면이나 화면 보호기 상태일 때 Moksa Remote가 로그인 비밀번호를 대신 입력합니다.

1. 컴퓨터 목록 → 컴퓨터 오른쪽 ⋯ → '登入密碼'(로그인 비밀번호) → 비밀번호 입력 → '儲存'(저장) → 지문·얼굴·휴대폰 PIN으로 확인.
2. 연결 중: ⋯ → '解鎖電腦'(컴퓨터 잠금 해제) → 로그인 화면인지 확인 → 인증 → 비밀번호가 한 키씩 전송되고 마지막에 Enter를 누릅니다.

| 필요 조건 | 설명 |
|---|---|
| Mac | TailRemote에서 'Remote unlock'을 켜고, 시스템 설정 › 일반 › 로그인 항목에서 TailRemote의 백그라운드 실행을 허용 |
| Windows | TailRemote의 Remote Unlock 켜기(기본값). 재시작 후에도 연결하려면 컴퓨터에서 `tailscale set --unattended` 실행. Ctrl+Alt+Del을 먼저 보내는 설정도 있습니다 |
| 공통 | Caps Lock 끄기, 키보드 배열은 US. 재시작 후 아직 아무도 로그인하지 않은 상태(FileVault 화면 포함)에서는 쓸 수 없습니다 |

- 영문자, 숫자, US 키보드 기호만 쓸 수 있습니다.
- 비밀번호는 휴대폰 보안 하드웨어의 키로 암호화되며, 저장하거나 쓸 때마다 지문·얼굴·PIN 인증이 필요합니다. 휴대폰 화면 잠금을 해제하면 저장한 비밀번호는 무효가 됩니다.
- Moksa Remote는 휴대폰 백업에서 제외됩니다. 휴대폰을 바꾸면 컴퓨터 목록과 비밀번호를 다시 설정해야 합니다.

### 명령줄 도구

Node.js 20 이상, 설치할 패키지는 없습니다.

```bash
npm test                                         # 도구 단위 테스트
npm run doctor -- my-pc.example-tailnet.ts.net   # 호스트 한 대 진단
npm run doctor -- --all --redact                 # 온라인 상태인 모든 기기 진단, 이름과 IP 가림(화면 공유 가능)
npm run check-secrets                            # commit/push 전에 토큰이나 실제 호스트 이름이 있는지 확인
```

### 프로젝트 구조

| 경로 | 내용 |
|---|---|
| `app/` | Flutter 앱(Android + macOS) |
| `app/lib/src/hosts.dart` | 주소 해석과 검증 |
| `app/lib/src/probe.dart`, `magicdns.dart`, `dns_rescue.dart` | 연결 진단과 DNS 구조 |
| `app/lib/src/ui/viewer_shell.dart` | 연결 화면 틀: 세로 / 가로 레이아웃, 툴바 |
| `app/lib/src/ui/key_pill.dart`, `key_bar.dart` | 휴대폰 키 바, 방향키, 입력 줄, 태블릿 키 바 |
| `app/lib/src/remote_input.dart` | 단축키 정의와 키 / 텍스트를 보내는 JS 브리지 |
| `tools/` | `doctor.mjs`(진단 CLI), `check-secrets.mjs`(민감 정보 검사) |

<p align="right"><a href="#top">↑</a></p>
