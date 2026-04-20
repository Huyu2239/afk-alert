# AFK Alert

AFK Alert は、macOS 向けのメニューバー常駐アプリです。キーボード・マウスのアイドル状態とカメラの顔有無を組み合わせて、離席時に画面ロックを補助します。

現状は「ソース公開を前提にした初期 OSS 版」です。署名済み / notarized 済みの配布バイナリはまだ提供していません。

## 特徴

- macOS メニューバー常駐
- アイドル検知後のみカメラを起動
- 顔が見えていないときだけロック判定
- ロック忘れ回数をローカル保存してフィードバック表示
- 画像・動画の保存なし
- 外部送信なし

## リポジトリ構成

- `AFKAlertCore`: ドメインロジック
- `AFKAlertApp`: 実行用メニューバーアプリ
- `AFKAlertVerification`: 検証用 executable
- `docs/`: PRD / DD / 補足ドキュメント

## 動作要件

- macOS 13 以上
- Swift 6.2 toolchain
- Apple Command Line Tools または Xcode

`xcodebuild` は不要ですが、`swift build` / `swift run` が通る環境は必要です。

## ビルド

```bash
swift build --disable-sandbox --product AFKAlertApp
```

## 検証

```bash
swift run --disable-sandbox AFKAlertVerification
```

期待結果:

```text
AFKAlertVerification passed
```

## ローカル起動

```bash
swift run --disable-sandbox AFKAlertApp
```

起動後の挙動:

- メニューバーに `AFK` が表示される
- 初回起動時に同意ダイアログが出る
- 同意状態、カメラ権限状態、セッションロック状態、アイドル状態、設定値をメニューから確認できる
- idle 検知後に顔検出、ロック判定、画面ロック、件数更新までが順に走る

## `.app` バンドル生成

SwiftPM executable から簡易 `.app` バンドルを生成できます。

```bash
Scripts/build-app-bundle.sh
```

デフォルトの生成先:

```text
dist/AFK Alert.app
```

主な環境変数:

- `APP_BUNDLE_PATH`: 出力先を上書き
- `APP_BUNDLE_IDENTIFIER`: bundle identifier を上書き
- `APP_VERSION`: `CFBundleShortVersionString` を上書き
- `APP_BUILD_NUMBER`: `CFBundleVersion` を上書き
- `CONFIGURATION=release`: release build に切り替え
- `SDKROOT`: 必要な環境だけ明示指定
- `BUILD_HOME`: `HOME` を隔離したい場合だけ指定

例:

```bash
APP_BUNDLE_IDENTIFIER=io.github.example.afkalert \
APP_VERSION=0.1.0 \
APP_BUILD_NUMBER=1 \
CONFIGURATION=release \
Scripts/build-app-bundle.sh
```

生成した `.app` の起動:

```bash
open "dist/AFK Alert.app"
```

## 権限と挙動

- カメラ権限が必要です
- ロック fallback で `System Events` を使うため、環境によっては Automation の許可が必要です
- デフォルトの idle 閾値は 15 秒です
- デフォルトの顔検出ウィンドウは 15 秒です
- カメラに顔が見えている場合はロックしません

## プライバシー

- 画像・動画は保存しません
- 顔認識は行わず、顔の有無だけを扱います
- 外部サーバーへの送信は行いません
- ロック忘れ件数はローカル保存のみです

## 既知の制約

- 現在の `.app` は未署名です
- notarization は未整備です
- 配布用の release artifact は未提供です
- GitHub Actions 上では GUI 操作そのものは検証していません

## トラブルシュート

- Command Line Tools 環境で Swift compiler と SDK の不整合が出る場合は、対応する Xcode / SDK へ切り替えるか、`SDKROOT` を明示指定してください
- `System Events` を使う lock fallback が失敗する場合は、Automation 権限設定を確認してください

## 開発メモ

よく使うコマンド:

```bash
swift build --disable-sandbox --product AFKAlertApp
swift run --disable-sandbox AFKAlertVerification
swift run --disable-sandbox AFKAlertApp
Scripts/build-app-bundle.sh
```
