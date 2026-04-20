# 02. メニューバー設定と実行制御

## 1. 概要
本PRDは、メニューバーからの設定変更と実行制御だけを扱う。対象はユーザー操作を受けて、`idle_threshold`、`detection_window`、`monitoring_enabled`、`app_exit_command` を更新または出力することに限定する。

## 2. 目的
- ユーザーがアイドル閾値を変更できるようにする。
- ユーザーが検出時間を変更できるようにする。
- ユーザーが監視の有効と無効を切り替えられるようにする。
- ユーザーがアプリ終了を指示できるようにする。

## 3. スコープ
- メニューバーからの設定変更
- `idle_threshold` の更新
- `detection_window` の更新
- `monitoring_enabled` の更新
- `app_exit_command` の出力

## 4. 扱わないこと
- 検知
- 判定
- 実行
- 記録
- 表示

## 5. 入力
- `ユーザー操作`

## 6. 出力
- `idle_threshold`
- `detection_window`
- `monitoring_enabled`
- `app_exit_command`

## 7. 状態
- `idle_threshold` は現在のアイドル閾値を表す。初期値は15秒とする。
- `detection_window` は現在の検出時間を表す。初期値は15秒とする。
- `monitoring_enabled` は現在の監視有効状態を表す。
- `app_exit_command` はアプリ終了指示の有無を表す。

## 8. 正常系ロジック
1. ユーザーがアイドル閾値を変更した場合、`idle_threshold` を変更後の値に更新する。
2. ユーザーが検出時間を変更した場合、`detection_window` を変更後の値に更新する。
3. ユーザーが監視を有効にした場合、`monitoring_enabled` を有効に更新する。
4. ユーザーが監視を無効にした場合、`monitoring_enabled` を無効に更新する。
5. ユーザーがアプリ終了を選択した場合、`app_exit_command` を出力する。

## 9. 異常系・エッジケース
- `ユーザー操作` が未完了である場合、状態を更新しない。
- 未定義の操作である場合、状態を更新しない。
- 同じ値への変更である場合、保持中の値をそのまま維持する。
- 複数の設定変更が連続した場合、最後に確定した操作結果を反映する。

## 10. 非機能要件
- 画像を保存しない。
- 外部送信を行わない。
- 処理はオンデバイスのみで完結する。
- 設定変更はユーザー操作の確定後に反映される。
- 本PRDは設定変更と実行制御だけを担当する。

## 11. 受け入れ条件
- ユーザー操作で `idle_threshold` を変更できる。
- ユーザー操作で `detection_window` を変更できる。
- ユーザー操作で `monitoring_enabled` を切り替えできる。
- ユーザー操作で `app_exit_command` を出力できる。
- 本PRDの出力が `idle_threshold`、`detection_window`、`monitoring_enabled`、`app_exit_command` に限定される。
- 本PRDが検知、判定、実行、記録、表示を扱わない。

## 12. 要確認事項
- `idle_threshold` の変更可能範囲をどこまで定義するか。
- `detection_window` の変更可能範囲をどこまで定義するか。
- `monitoring_enabled` の初期値をどこで決めるか。
