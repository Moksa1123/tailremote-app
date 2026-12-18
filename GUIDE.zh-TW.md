# Moksa Remote 使用說明

[English](GUIDE.en.md) · **繁體中文** · [日本語](GUIDE.ja.md) · [한국어](GUIDE.ko.md)

## 功能

**連線與診斷**
- **電腦清單**：每台電腦即時顯示「可以連線／連不上／備用路線」，點一下就連。
- **一步步診斷**：Tailscale 介面 → 系統 DNS → MagicDNS → TLS 憑證 → 主機狀態，用白話說明卡在哪、怎麼修。
- **DNS 救援（Android）**：手機的 DNS 查不到電腦（私人 DNS、其他 VPN）時，App 自己用 MagicDNS 找到電腦再連，不用改手機設定。
- **直連備案**：也支援 TailRemote 的 LAN／VPN 直連模式（`http://100.x.x.x:7444`）。

**遠端操作**
- **手機按鍵列**：Ctrl／Alt／Win（Mac 主機顯示 Ctrl／Opt／Cmd）、Esc、Tab、方向鍵、⋯ 更多鍵、⌨ 打字。
  - 修飾鍵點一下＝只套用到下一個鍵；快速點兩下＝鎖住；長按 Ctrl／Win 開快捷鍵。
- **浮動方向鍵**：按住會連續移動；可以拖曳，或選放在四個角。
- **打字列**：用手機自己的輸入法打中文再按送出；按 ↵ 會先送出文字再按 Enter。
- **快捷鍵面板**：依主機是 Windows 或 Mac 自動切換（Alt+Tab、Win+D、工作管理員、⌘Tab、Spotlight、截圖…）。
- **⋯ 更多鍵**：F1–F12、Home／End／PgUp／PgDn、Del、Ins、PrtSc、Ctrl+Alt+Del（只在 Windows 主機出現，要長按，避免誤觸）。連到 Mac 主機時，Ins、PrtSc 和媒體鍵會自動隱藏（Mac 收不到這些鍵）。
- **自訂巨集**：把一串按鍵、文字、等待存起來一鍵執行。
- **媒體鍵**：音量、靜音、播放／暫停。

- **一鍵解鎖（Android）**：存好電腦的登入密碼，遇到鎖定畫面或螢幕保護程式按一下就解開（見下方）。

**版面**
- **手機直式**：按鍵列在底部，遠端畫面在上面盡量放大。
- **手機橫式**：按鍵列收進左側黑邊（會避開瀏海與手勢區），遠端畫面保持全高；打字時只留輸入列。
- **平板**：大按鈕的完整鍵盤列；接藍牙鍵盤或鍵盤套時自動收起螢幕上的按鍵。
- **macOS**：全螢幕（⌃⌘F）、⌘⇧K 開關鍵盤列、擷取遠端畫面存到「下載」。
- 以 WCAG 2.2 AA 為目標：觸控目標至少 48dp、支援 TalkBack 與放大字級、深淺色跟著系統。

**隱私**
- 不存 token、不收集資料、沒有自己的伺服器；連線紀錄只存在本機。

## 需要什麼

| 項目 | 說明 |
|---|---|
| 被控制的電腦 | 裝好 [TailRemote](https://tailremote.com) 主機（Windows／macOS／Linux），並開著 |
| Tailscale | 電腦和手機都登入同一個 tailnet，並啟用 MagicDNS |
| 手機／Mac | Android 7.0 以上，或 macOS |

## 安裝

**Android**：到 [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) 下載最新的 `.apk`，在手機上打開安裝。要允許「安裝不明來源的 App」。

**macOS**：到 [Releases](https://github.com/Moksa1123/tailremote-app/releases/latest) 下載 `-macos.zip` 解壓縮（Apple 晶片和 Intel 都能用）。沒有經過 Apple 公證，第一次打開後要到 系統設定 › 隱私權與安全性 按「強制打開」。一鍵解鎖目前只有 Android 版。

## 開始使用

1. 在被控制的電腦打開 TailRemote，複製它顯示的網址，例如 `https://my-pc.example-tailnet.ts.net:7443`。
   - 也可以在手機的 Tailscale App 點那台電腦，複製 `my-pc.example-tailnet.ts.net`，App 會自動補上 `https://` 和 `:7443`。
   - 不要用 `https://100.x.x.x`：安全憑證只認完整名稱。
2. Moksa Remote →「新增電腦」→ 貼上 → 加入。
3. 顯示「可以連線」就按「連線」；連不上就點進去看診斷。

## 連線畫面怎麼用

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

## 一鍵解鎖（Android）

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

## 手機上的 Tailscale 設定（很重要）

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

## 開發者

**自己編譯**（需要 Flutter 3.50 以上）：

```bash
cd app
flutter pub get
flutter test                 # 單元測試
flutter build apk --release  # Android：build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS（要在 Mac 上，需 Xcode）
```

需要 Node.js 20 以上，不用安裝套件。

```bash
npm test                                         # 工具的單元測試
npm run doctor -- my-pc.example-tailnet.ts.net   # 診斷一台主機
npm run doctor -- --all --redact                 # 診斷所有在線機器，遮掉名稱和 IP（可投影）
npm run check-secrets                            # commit／push 前檢查有沒有 token、真實主機名稱
```
