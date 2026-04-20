# OSS Release Checklist

## Phase 1: Public Source Release

- 公開してよいファイルだけが追跡対象に残っている
- `LICENSE` が確定している
- `README.md` の手順だけで build / verification / app bundle 生成が再現できる
- `swift build --disable-sandbox --product AFKAlertApp` が成功する
- `swift run --disable-sandbox AFKAlertVerification` が成功する
- `Scripts/build-app-bundle.sh` が成功する
- カメラ利用、オンデバイス処理、既知の制約が README に明記されている
- CI が green である
- 初回公開タグとリリースノートを用意している

## Phase 2: Signed Binary Distribution

- bundle identifier を正式値へ差し替えている
- Apple Developer Program の署名設定が整っている
- code signing を通している
- notarization を通している
- quarantine 付きダウンロード後の初回起動を確認している
- 権限ダイアログと Automation 挙動を実機で確認している
- release artifact の配布方法を決めている
