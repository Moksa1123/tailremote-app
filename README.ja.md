<p align="center"><img src="app/assets/icon/macos.png" width="96" alt=""></p>

<h1 align="center">RemoGate</h1>

<p align="center">TailRemote の非公式ネイティブアプリ（Android／macOS）<br>パソコンを覚えておき、つながらない理由を教え、スマホでのリモート操作を快適にします。</p>

<p align="center"><a href="README.md">English</a> · <a href="README.zh-TW.md">繁體中文</a> · <b>日本語</b> · <a href="README.ko.md">한국어</a></p>

> 本プロジェクトは [TailRemote](https://tailremote.com)（[GitHub](https://github.com/LewisOrton/tailremote)、Lewis Orton）および Tailscale Inc. とは関係ありません。操作するパソコンには TailRemote ホストと Tailscale をインストールしておく必要があります。
>
> アプリの画面は現在、繁体字中国語のみです（下のスクリーンショットも同様）。

<p align="center">
  <img src="docs/images/computers.webp" width="200" alt="パソコン一覧：各パソコンの接続可否を表示">
  <img src="docs/images/diagnosis.webp" width="200" alt="診断：どこで止まっているかを順番に表示">
  <img src="docs/images/viewer-portrait.webp" width="200" alt="縦向き：下部のキーバーとフローティング方向キー">
</p>
<p align="center"><img src="docs/images/viewer-landscape.webp" width="620" alt="横向き：キーバーが左の黒帯に収まり、リモート画面は高さいっぱいに表示"></p>
<p align="center"><sub>スクリーンショットはサンプルデータです。リモート画面はイメージです。</sub></p>

## なぜ RemoGate？

TailRemote はブラウザだけでパソコンを遠隔操作できますが、スマホでは次のような問題がよく起きます。

- URL が長くて覚えられず、スマホを替えるたびに探し直す。
- つながらないと真っ白な画面だけで、パソコンがスリープ中なのか、Tailscale がオフなのか、スマホの DNS の問題なのか分からない。
- スマホのキーボードには Ctrl、Alt、Esc、F1〜F12 がなく、日本語入力も使いにくい。

RemoGate はこの 3 つを解決します：**パソコンを覚える → 診断する → 快適に操作する**。

## 機能

**接続と診断**
- 🖥 **パソコン一覧**：各パソコンに「接続できる／接続できない／予備ルート」をリアルタイム表示。タップで接続。
- 🩺 **ステップごとの診断**：Tailscale インターフェース → システム DNS → MagicDNS → TLS 証明書 → ホストの状態。どこで止まっているか、どう直すかを分かりやすく説明します。
- 🛟 **DNS レスキュー（Android）**：スマホの DNS でパソコン名を引けない場合（プライベート DNS、他の VPN）、アプリが自分で MagicDNS に問い合わせて接続します。スマホの設定変更は不要です。
- 🔁 **直接接続の予備手段**：TailRemote の LAN／VPN 直接接続モード（`http://100.x.x.x:7444`）にも対応。

**リモート操作**
- ⌨️ **スマホ用キーバー**：Ctrl／Alt／Win（Mac ホストでは ⌃⌥⌘）、Esc、Tab、方向キー、⋯ その他のキー、⌨ 文字入力。
  - 修飾キーは 1 回タップで次のキーにだけ適用、すばやく 2 回タップでロック、Ctrl／Win の長押しでショートカットを開きます。
- ✥ **フローティング方向キー**：押し続けると連続入力。ドラッグで移動、または四隅に配置。
- 🀄 **入力欄**：スマホのいつもの入力方式（日本語・中国語・韓国語など）で入力して送信。送信後に Enter を押す設定も可能。
- ⚡ **ショートカットパネル**：ホストが Windows か Mac かで自動切り替え（Alt+Tab、Win+D、タスクマネージャー、⌘Tab、Spotlight、スクリーンショットなど）。
- 🧰 **⋯ その他のキー**：F1〜F12、Home／End／PgUp／PgDn、Del、Ins、PrtSc、Ctrl+Alt+Del（Windows ホストのみ表示、誤操作防止のため長押し）。Mac ホストでは、Mac が受け取れない Ins、PrtSc、メディアキーは自動で隠れます。
- 🧩 **カスタムマクロ**：キー・文字・待ち時間の組み合わせを保存し、ワンタップで実行。
- 🔊 **メディアキー**：音量、ミュート、再生／一時停止。

**レイアウト**
- 📱 **スマホ縦向き**：キーバーは下部、リモート画面はその上にできるだけ大きく表示。
- 🔄 **スマホ横向き**：キーバーは左の黒帯へ（ノッチやジェスチャー領域を避けます）、リモート画面は高さいっぱい。入力中は入力欄だけを表示。
- 📲 **タブレット**：大きなボタンのフルキーバー。Bluetooth キーボードやキーボードケースをつなぐと画面上のキーは自動で隠れます。
- 💻 **macOS**：フルスクリーン（⌃⌘F）、⌘⇧K でキーバーの表示切り替え、リモート画面を「ダウンロード」に保存。
- ♿ WCAG 2.2 AA を目標：タッチ領域は 48dp 以上、TalkBack と大きな文字に対応、ライト／ダークはシステムに追従。

**プライバシー**
- 🔒 トークンを保存せず、データを収集せず、独自のサーバーもありません。接続履歴は端末内にだけ保存されます。

## 必要なもの

| 項目 | 説明 |
|---|---|
| 操作するパソコン | [TailRemote](https://tailremote.com) ホストをインストールして起動しておく（Windows／macOS／Linux） |
| Tailscale | パソコンとスマホが同じ tailnet にログインし、MagicDNS が有効 |
| スマホ／Mac | Android 7.0 以降、または macOS |

## インストール

**Android**：今後 [Releases](https://github.com/Moksa1123/tailremote-app/releases) で配布予定です。現在は下記の手順でビルドしてください。インストール時に「提供元不明のアプリ」を許可する必要があります。

**macOS**：同じく Releases で配布予定です。まだ Apple の公証を受けていないため、初回は Finder で右クリック →「開く」を選んでください。

**ソースからビルド**（Flutter 3.50 以降）：

```bash
cd app
flutter pub get
flutter test                 # 単体テスト
flutter build apk --release  # Android：build/app/outputs/flutter-apk/app-release.apk
flutter build macos          # macOS（Xcode のある Mac で）
```

## 使い始める

1. 操作したいパソコンで TailRemote を開き、表示される URL（例：`https://my-pc.example-tailnet.ts.net:7443`）をコピーします。
   - スマホの Tailscale アプリでパソコンをタップし、`my-pc.example-tailnet.ts.net` をコピーしても構いません。`https://` と `:7443` は自動で補われます。
   - `https://100.x.x.x` は使わないでください。証明書は完全な名前にしか一致しません。
2. RemoGate →「新增電腦」（パソコンを追加）→ 貼り付け →「加入」（追加）。
3. 「可以連線」（接続できる）と表示されたら「連線」（接続）をタップ。つながらない場合は開いて診断を確認します。

## ⚠️ スマホの Tailscale 設定（重要）

つながらない原因の多くは、パソコンではなくスマホ側にあります。

| 確認項目 | 方法 |
|---|---|
| **スプリットトンネリング（Split tunneling）** | Tailscale アプリ → 設定 → Split tunneling。オンの場合、**RemoGate が除外されていないこと**を確認。「選んだアプリだけ Tailscale を使う」設定なら RemoGate を追加。変更後、RemoGate を最近使ったアプリから閉じて開き直します。 |
| **プライベート DNS** | Android の設定 → ネットワーク → プライベート DNS を「自動」または「オフ」に。DNS サーバーを指定するとパソコン名を引けなくなります（RemoGate は予備ルートでつなぎますが、スマホのブラウザでは開けません）。 |
| **他の VPN** | VPN は同時に 1 つしか使えません。他の VPN をオンにすると Tailscale が外れます。 |
| **Tailscale は接続中？** | Tailscale アプリに Connected と表示されていること。 |

**診断結果の見方**

| 診断結果 | 意味 | 対処 |
|---|---|---|
| この端末の Tailscale がつながっていない | スマホの Tailscale がオフ | Tailscale アプリを開いて接続 |
| パソコン名が見つからないが、Tailscale では見つかる | スマホの DNS が MagicDNS を経由していない | アプリが自動で予備ルートを使用。根本的にはプライベート DNS／他の VPN をオフに |
| Tailscale でも見つからない | RemoGate の通信が Tailscale を通っていない、または名前の誤り | 上のスプリットトンネリングを確認し、名前も確認 |
| パソコンが応答しない | スリープ中、TailRemote が起動していない、または Tailscale Serve が無効 | パソコンを起こし、TailRemote を開く |
| 証明書の問題 | 名前の誤り、または証明書がまだ発行されていない | TailRemote が表示する完全な URL を使う |

## 接続画面の使い方

| 操作 | スマホ | タブレット／Mac |
|---|---|---|
| キーバーの表示／非表示 | ツールバーの ⌨ | ツールバーの ⌨、Mac では ⌘⇧K |
| Ctrl を 1 回だけ押す | Ctrl をタップしてから次のキー | 同じ |
| Ctrl をロック | すばやく 2 回タップ（もう一度タップで解除） | 同じ |
| 日本語を入力 | キーバー右端の ⌨ → 入力 → 送信 | キーバーの「打字」（入力） |
| 方向キー | ✥ でフローティング方向キーを開き、押し続けで連続入力 | キーバーの方向キー |
| 接続を終了 | ツールバーの「結束連線」（接続を終了）、または戻る | 同じ |

**マウスとタッチ操作**は RemoGate のキーバーではなく、TailRemote のビューアー自体が処理します。標準は「トラックパッドモード」です：

| ジェスチャー | 動作 |
|---|---|
| 1 本指でドラッグ | ポインターを移動 |
| タップ | ポインターの位置で左クリック |
| 約 0.5 秒長押ししてからドラッグ | 左ボタンを押したままドラッグ |
| 2 本指でタップ | 右クリック |
| 2 本指で平行にドラッグ | 拡大していないとき：リモート画面をスクロール。拡大中：表示位置を移動（RemoGate の追加機能、設定でオフにできます） |
| ピンチ | 拡大／縮小（スマホ側の表示だけ） |
| 3 本指でドラッグ | 拡大中に表示位置を移動（TailRemote 本来の操作、そのまま使えます） |
| ビューアーのツールバーの「Mouse」 | 画面上のマウスボタン（左、ホイール、右）を表示し、トラックパッドモードと直接タッチモード（指で触れた位置にポインターが移動）を切り替え |

画面上のホイール：上下にスライドでスクロール、引き離して止めたままにすると連続スクロール、タップで中クリック。

スマホでは、RemoGate が TailRemote のマウスボタンを画面の端に沿った長方形にします：縦向きは下、横向きは右側の黒い余白に置くので、画面を隠しません。「設定 › 滑鼠與觸控」（マウスとタッチ。接続中は ⋯ からも開けます）で、TailRemote 本来のボタンに戻す、ボタンやポインターを大きくする、拡大中の 2 本指移動をオフにする、ができます。変更はすぐ反映されます。

## コマンドラインツール

Node.js 20 以降。パッケージのインストールは不要です。

```bash
npm test                                         # ツールの単体テスト
npm run doctor -- my-pc.example-tailnet.ts.net   # 1 台のホストを診断
npm run doctor -- --all --redact                 # オンラインの全マシンを診断（名前と IP を伏せるので投影可）
npm run check-secrets                            # commit／push 前にトークンや実在のホスト名がないか確認
```

## プロジェクト構成

| パス | 内容 |
|---|---|
| `app/` | Flutter アプリ（Android＋macOS） |
| `app/lib/src/hosts.dart` | URL の解析と検証 |
| `app/lib/src/probe.dart`、`magicdns.dart`、`dns_rescue.dart` | 接続診断と DNS レスキュー |
| `app/lib/src/ui/viewer_shell.dart` | 接続画面の外枠：縦／横レイアウト、ツールバー |
| `app/lib/src/ui/key_pill.dart`、`key_bar.dart` | スマホ用キーバー、方向キー、入力欄、タブレット用キーバー |
| `app/lib/src/remote_input.dart` | ショートカット定義と、キー／文字を送る JS ブリッジ |
| `tools/` | `doctor.mjs`（診断 CLI）、`check-secrets.mjs`（機密情報スキャン） |
| `docs/設計.md` | 設計資料（中国語）：プロトコル調査、フレームワーク比較、アーキテクチャ、セキュリティ、ライセンス |

## ライセンス

[GNU AGPL-3.0](LICENSE)（AGPL-3.0-only）。改変版を配布する場合は同じライセンスでソースコードを提供してください。サードパーティーのコンポーネントは [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) を参照してください。

アプリアイコンの moksa ロゴ（`app/assets/icon/` と各プラットフォームのアイコンファイル）は商標であり、AGPL の対象外です。改変版を配布する場合はご自身のアイコンに差し替えてください。
