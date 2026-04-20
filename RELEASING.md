# Releasing

## Public Source Release

1. 公開対象の棚卸しを行う

- 公開不要な内部運用ファイル、個人設定、ローカル専用ファイルが追跡対象に残っていないことを確認する
- `.gitignore` がその方針と一致していることを確認する

2. 公開前の最終確認を行う

```bash
swift build --disable-sandbox --product AFKAlertApp
swift run --disable-sandbox AFKAlertVerification
Scripts/build-app-bundle.sh
```

3. changelog と release notes を確認する
4. ライセンス、README、既知の制約、公開後の問い合わせ導線を確認する
5. `v0.1.0` のような初回タグを切る
6. GitHub Releases で source-first の初回公開を行う

## Signed Binary Release

1. `APP_BUNDLE_IDENTIFIER` を正式値へ差し替える
2. code signing を通す
3. notarization を通す
4. quarantine 付きのダウンロード後起動を実機確認する
5. release artifact を添付する
