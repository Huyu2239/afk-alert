# 03. アイドル検知

## 1. 概要
本PRDは、アイドル検知だけを扱う。対象は `操作イベント`、`idle_threshold`、`monitoring_enabled` を受けて、`idle_state` と `face_detection_request` を出力することに限定する。

## 2. 目的
- 最終操作からの経過時間をもとにアイドル状態を判定する。
- 監視が有効でアイドル閾値を超えた場合に、顔有無判定の開始要求を出力する。

## 3. スコープ
- キーボード操作とマウス操作の受領
- 最終操作時刻の更新
- `idle_threshold` に基づくアイドル判定
- `monitoring_enabled` の反映
- `idle_state` の出力
- `face_detection_request` の出力

## 4. 扱わないこと
- 顔検出
- 判定
- 実行
- 記録
- 設定編集

## 5. 入力
- `操作イベント`
- `idle_threshold`
- `monitoring_enabled`

## 6. 出力
- `idle_state`
- `face_detection_request`

## 7. 状態
- 最終操作時刻を保持する。
- `idle_state` は、アイドル状態であるか、アイドル状態ではないかを表す。
- `face_detection_request` は、顔有無判定を開始すべきかどうかを表す。

## 8. 正常系ロジック
1. `操作イベント` を受けた場合、最終操作時刻を更新する。
2. `monitoring_enabled` が無効である場合、`idle_state` をアイドル状態ではないものとして扱う。
3. `monitoring_enabled` が有効である場合、最終操作時刻からの経過時間を `idle_threshold` と比較する。
4. 経過時間が `idle_threshold` 未満である場合、`idle_state` をアイドル状態ではないものとして出力する。
5. 経過時間が `idle_threshold` 以上である場合、`idle_state` をアイドル状態として出力する。
6. `idle_state` がアイドル状態であり、かつ `monitoring_enabled` が有効である場合、`face_detection_request` を出力する。

## 9. 異常系・エッジケース
- `idle_threshold` が未設定である場合、`idle_state` はアイドル状態ではないものとして扱う。
- `monitoring_enabled` が無効である場合、`face_detection_request` は出力しない。
- `操作イベント` が連続した場合、最後に受けた操作を基準に再判定する。
- `idle_threshold` の比較に必要な情報が不足している場合、`face_detection_request` は出力しない。

## 10. 非機能要件
- 画像を保存しない。
- 外部送信を行わない。
- 処理はオンデバイスのみで完結する。
- 通常時の処理負荷を小さく保つ。
- 本PRDは操作イベントの監視と時間比較だけを行う。

## 11. 受け入れ条件
- `monitoring_enabled` が有効で、経過時間が `idle_threshold` 未満である場合、`idle_state` はアイドル状態ではない。
- `monitoring_enabled` が有効で、経過時間が `idle_threshold` 以上である場合、`idle_state` はアイドル状態である。
- `monitoring_enabled` が無効である場合、`face_detection_request` は出力されない。
- `idle_state` がアイドル状態である場合に `face_detection_request` が出力される。
- 本PRDの出力が `idle_state` と `face_detection_request` に限定される。
- 本PRDが顔検出、判定、実行、記録、設定編集を扱わない。

## 12. 要確認事項
- `操作イベント` に含める範囲をどこまで明示するか。
- `face_detection_request` を同一アイドル状態中に繰り返し出すかどうか。
- 監視を再度有効にした直後の最終操作時刻の扱いをどうするか。
