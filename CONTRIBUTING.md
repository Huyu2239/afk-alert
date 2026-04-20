# Contributing

Issue や Pull Request は歓迎します。大きな変更を始める前に、まず issue で方針を共有してください。

## 開発環境

- macOS 13 以上
- Swift 6.2 toolchain
- Apple Command Line Tools または Xcode

## ローカル確認

変更前後で少なくとも以下を確認してください。

```bash
swift build --disable-sandbox --product AFKAlertApp
swift run --disable-sandbox AFKAlertVerification
```

GUI 挙動を触る変更では、必要に応じて以下も確認してください。

```bash
swift run --disable-sandbox AFKAlertApp
Scripts/build-app-bundle.sh
```

## 設計方針

- 画像・動画は保存しない
- 外部通信を追加しない
- 顔の有無だけを扱い、個人識別をしない
- 変更は責務境界を崩さず、小さく保つ

## Pull Request

- 目的と変更内容を簡潔に書く
- ユーザー影響がある場合は挙動差分を書く
- 未確認事項や既知の制約があれば明記する
