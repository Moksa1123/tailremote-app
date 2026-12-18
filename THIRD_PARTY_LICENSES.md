# 第三方元件授權

Moksa Remote 本身以 AGPL-3.0-only 授權。App 使用的 Dart／Flutter 套件（版本鎖定在 `app/pubspec.lock`）：

| 套件 | 授權 | 用途 |
|---|---|---|
| Flutter SDK、material_ui | BSD-3-Clause | App 框架與介面 |
| webview_flutter、webview_flutter_android、webview_flutter_wkwebview | BSD-3-Clause | 在 App 內顯示 TailRemote 主機的畫面 |
| shared_preferences | BSD-3-Clause | 在裝置本機存主機清單 |
| url_launcher | BSD-3-Clause | 用系統瀏覽器開外部連結 |
| qr_flutter | BSD-3-Clause | 工作坊 QR code |

以上授權都可以與 AGPL-3.0 一起散布。完整授權文字隨各套件發布（`flutter pub deps` 可列出所有間接相依）。

"QR Code" is a registered trademark of DENSO WAVE INCORPORATED.

## 參考的專案

- TailRemote（https://github.com/LewisOrton/tailremote，AGPL-3.0）：閱讀原始碼了解主機的埠號、API、同源規則與檢視器的鍵盤／文字輸入方式。Moksa Remote 在 App 內載入的檢視器網頁是主機執行時送來的，沒有內含在 App 裡。
- TailDesk／taildesk-mobile（https://github.com/akari-sora/taildesk-mobile，AGPL-3.0-only）：參考其網址分類與 token 不落地的設計原則；目前沒有複製程式碼。
