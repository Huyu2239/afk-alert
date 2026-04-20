# 04. 顔有無判定

## 1. 概要
本PRDは、顔有無判定だけを扱う。対象は `consent_state`、`camera_permission_state`、`face_detection_request`、`detection_window` を受けて、`face_detection_result` を出力することに限定する。

## 2. 目的
- 顔が存在するかどうかだけを判定する。
- 顔の個人識別を行わず、後続PRDに必要な最小限の結果だけを返す。

## 3. スコープ
- `consent_state` の確認
- `camera_permission_state` の確認
- `face_detection_request` の受領
- `detection_window` の間だけの顔有無判定
- `face_detection_result` の出力

## 4. 扱わないこと
- 個人識別
- 保存
- 外部送信
- 判定
- 実行
- 記録

## 5. 入力
- `consent_state`
- `camera_permission_state`
- `face_detection_request`
- `detection_window`

## 6. 出力
- `face_detection_result`

## 7. 状態
- `face_detection_result` は、顔あり、顔なし、判定不能のいずれかを表す。
- 本PRDは顔有無判定のために必要な間だけカメラを使用する。

## 8. 正常系ロジック
1. `consent_state` が同意済みであることを確認する。
2. `camera_permission_state` が許可済みであることを確認する。
3. `face_detection_request` を受けた場合にだけ判定を開始する。
4. 判定は `detection_window` の間だけ実施する。
5. `detection_window` 内に顔が存在すると判定された場合、`face_detection_result` を顔ありとして出力する。
6. `detection_window` 内に顔が存在しないと判定された場合、`face_detection_result` を顔なしとして出力する。
7. 判定終了後はカメラ使用を停止する。

## 9. 異常系・エッジケース
- `consent_state` が同意済みでない場合、`face_detection_result` は判定不能とする。
- `camera_permission_state` が許可済みでない場合、`face_detection_result` は判定不能とする。
- `face_detection_request` がない場合、`face_detection_result` は判定不能とする。
- `detection_window` に基づく判定を完了できない場合、`face_detection_result` は判定不能とする。

## 10. 非機能要件
- 画像を保存しない。
- 外部送信を行わない。
- 処理はオンデバイスのみで完結する。
- 個人識別を行わない。
- カメラは通常時に使用しない。

## 11. 受け入れ条件
- `consent_state` が同意済みで、`camera_permission_state` が許可済みで、`face_detection_request` がある場合にだけ判定が行われる。
- 顔が存在する場合、`face_detection_result` が顔ありになる。
- 顔が存在しない場合、`face_detection_result` が顔なしになる。
- 判定前提が満たされない場合、`face_detection_result` が判定不能になる。
- 判定終了後にカメラ使用が停止する。
- 本PRDが個人識別、保存、外部送信、判定、実行、記録を扱わない。

## 12. 要確認事項
- `face_detection_result` の表現を後続PRDとどの粒度でそろえるか。
- `detection_window` を満たせない場合の利用者向け案内を別責務に切り出すか。
- `face_detection_request` が連続した場合の再判定間隔を定義するか。
