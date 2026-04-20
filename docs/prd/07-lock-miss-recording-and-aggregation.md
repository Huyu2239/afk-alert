# 07. ロック忘れ記録確定と集計

## 1. 概要
本PRDは、記録確定と集計だけを扱う。対象は `lock_miss_candidate`、`lock_execution_result`、`既存データ` を受けて、`daily_lock_miss_count`、`total_lock_miss_count`、`更新データ` を出力することに限定する。

## 2. 目的
- 未確定の `lock_miss_candidate` を記録として確定する。
- 確定済み記録に基づいて日次回数と累計回数を更新する。

## 3. スコープ
- `lock_miss_candidate` の記録確定
- `lock_execution_result` に基づく確定可否の判断
- `既存データ` の読み取り
- `daily_lock_miss_count` の更新
- `total_lock_miss_count` の更新
- `更新データ` の出力

## 4. 扱わないこと
- 判定
- 実行
- 表示

## 5. 入力
- `lock_miss_candidate`
- `lock_execution_result`
- `既存データ`

## 6. 出力
- `daily_lock_miss_count`
- `total_lock_miss_count`
- `更新データ`

## 7. 状態
- `lock_miss_candidate` は未確定候補を表す。
- `既存データ` は、確定済み記録と集計結果を表すローカルデータを指す。
- `更新データ` は、今回の確定結果を反映した更新後のローカルデータを表す。

## 8. 正常系ロジック
1. `lock_miss_candidate` が候補ありであり、`lock_execution_result` が成功である場合、当該候補を確定記録として扱う。
2. 確定記録を `既存データ` に反映し、`更新データ` を生成する。
3. 確定記録を反映した結果として、当日の `daily_lock_miss_count` を更新する。
4. 確定記録を反映した結果として、`total_lock_miss_count` を更新する。
5. `lock_miss_candidate` が候補なしである場合、`既存データ` を維持したまま現在値を出力する。

## 9. 異常系・エッジケース
- `lock_execution_result` が失敗または未実行である場合、記録を確定しない。
- `lock_miss_candidate` を解釈できない場合、記録を確定しない。
- `既存データ` を解釈できない場合、更新を行わない。
- 同じ候補を二重に確定しないことを要件とするが、識別方法は要確認事項として扱う。

## 10. 非機能要件
- 処理はオンデバイスのみで完結する。
- 画像を保存しない。
- 外部送信を行わない。
- 記録確定はこのPRDだけが行う。
- 集計対象はローカルデータだけとする。

## 11. 受け入れ条件
- `lock_miss_candidate` が候補ありで、`lock_execution_result` が成功である場合にだけ記録が確定する。
- 記録確定時に `daily_lock_miss_count` が更新される。
- 記録確定時に `total_lock_miss_count` が更新される。
- `lock_execution_result` が失敗または未実行である場合、記録は確定しない。
- 本PRDが判定、実行、表示を扱わない。
- 記録確定が本PRDに限定される。

## 12. 要確認事項
- 同一候補の重複確定を防ぐために、`lock_miss_candidate` にどの情報を持たせるか。
- `既存データ` の最小構成をどこまで定義するか。
- 日次集計の区切りに用いる日付情報をどこで確定するか。
