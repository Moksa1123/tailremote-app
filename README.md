# RemoGate 遙控門（暫定名）

**TailRemote 的非官方連線小幫手**：記住每台電腦的 MagicDNS 完整網址、檢查現在連不連得到、連不上時依你的裝置告訴你要改哪個設定，再打開 TailRemote 主機自己的遠端桌面網頁。附一個在電腦上跑的連線診斷工具，和工作坊用的 QR 卡。

> 本專案與 [TailRemote](https://tailremote.com)（Lewis Orton）及 Tailscale Inc. 無關聯。TailRemote 是 AGPL-3.0 的開源遠端桌面；本專案沒有使用它的程式碼。

## 能做什麼

- 📋 **主機清單**：存在你自己的瀏覽器，不上傳、不需要帳號、不存 token。
- 🚦 **一鍵檢查**：綠燈＝DNS、憑證、Tailscale 路由都通。
- 🩺 **連不上？**：依手機／電腦、瀏覽器自動排好檢查順序（私人 DNS、安全 DNS、iCloud 私密轉送、ACL…）。
- 🔁 **直連備案**：手機查不到名稱時，改連 `http://100.x.x.x:7444`（TailRemote 的 LAN / VPN 直連模式）。
- 🎤 **工作坊**：上台前檢查清單、大 QR code、一次列印所有主機的 QR 卡。
- 🛠 **doctor 診斷工具**：在電腦上逐步檢查 tailnet、DNS、TLS、主機狀態，`--redact` 可遮掉名稱和 IP 再分享。

## 快速開始

需要 Node.js 20 以上（不用安裝任何套件）。

```bash
npm start            # 開 http://127.0.0.1:8765/ （只有本機能開）
npm test             # 單元測試
npm run doctor -- my-pc.example-tailnet.ts.net      # 診斷一台主機
npm run doctor -- --all --redact                    # 診斷 tailnet 裡所有在線機器，遮掉名稱
npm run check-secrets                               # commit 前檢查有沒有 token、真實主機名稱
```

手機要用的話，把 `app/` 放到任何 HTTPS 靜態網站（例如 GitHub Pages），用手機打開後「加到主畫面」。

### 新增主機

在被控制的電腦打開 TailRemote，複製它顯示的網址（像 `https://my-pc.example-tailnet.ts.net:7443`）貼上。

- ❌ 不要用 `https://100.x.x.x` 或短名稱：TailRemote 的憑證只認完整名稱。
- ✅ 直連模式可以用 IP：`http://100.x.x.x:7444`（主機要先開「LAN / VPN 直連」，token 在主機的網頁輸入，不要貼進 App）。

## 專案結構

| 路徑 | 內容 |
|---|---|
| `app/` | PWA 本體（純 HTML/CSS/JS，不用建置） |
| `app/lib/hosts.js` | 網址解析、驗證、清單匯入匯出 |
| `app/lib/diagnose.js` | 依平台產生「連不上」檢查清單 |
| `tools/doctor.mjs` | 連線診斷 CLI（只讀，不改任何設定） |
| `tools/check-secrets.mjs` | commit／push 前的機密掃描 |
| `server.mjs` | 開發用靜態伺服器，只綁 127.0.0.1 |
| `docs/設計.md` | 設計文件：協定研究、平台比較、架構、安全性、授權、命名 |

## 授權

MIT，見 [LICENSE](LICENSE)。第三方元件見 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)。
為什麼不是 AGPL、什麼情況要改成 AGPL，見 [docs/設計.md §8](docs/設計.md#8-授權)。

---

## English

**RemoGate** (working name) is an unofficial companion PWA for [TailRemote](https://tailremote.com), the open-source browser remote desktop over Tailscale. It keeps a list of your hosts' full MagicDNS URLs, checks reachability (DNS + TLS + tailnet routing) with a cross-origin image probe, shows a device-specific troubleshooting checklist (Private DNS, Secure DNS / DoH, iCloud Private Relay, ACLs), supports TailRemote's LAN/VPN direct mode as a DNS-free fallback, and prints QR cards for workshops. A read-only Node CLI (`tools/doctor.mjs`) diagnoses connectivity from a computer. It never stores tokens and contains no TailRemote code. Not affiliated with TailRemote or Tailscale Inc. Licensed under MIT.
