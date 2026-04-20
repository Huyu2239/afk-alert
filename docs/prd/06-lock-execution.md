# 06. ロック実行

## 1. 概要
本PRDは、ロック実行だけを扱う。対象は `lock_required` を受けて、`lock_execution_result` を出力することに限定する。

## 2. 目的
- ロックが必要と判断された場合にだけ、画面ロックを実行する。
- 実行結果を後続PRDに渡せるようにする。

## 3. スコープ
- `lock_required` の受領
- 画面ロックの実行
- `lock_execution_result` の出力

## 4. 扱わないこと
- 判定
- 記録
- 表示

## 5. 入力
- `lock_required`

## 6. 出力
- `lock_execution_result`

## 7. 状態
- `lock_execution_result` は、成功、失敗、未実行のいずれかを表す。

## 8. 正常系ロジック
1. `lock_required` が必要である場合、画面ロックを実行する。
2. 画面ロックが完了した場合、`lock_execution_result` を成功として出力する。
3. `lock_required` が不要である場合、画面ロックを実行せず、`lock_execution_result` を未実行として出力する。

## 9. 異常系・エッジケース
- 画面ロックを完了できない場合、`lock_execution_result` を失敗として出力する。
- `lock_required` を解釈できない場合、`lock_execution_result` を未実行として出力する。
- 本PRDは失敗結果の出力までを担当し、再試行判断は扱わない。

## 10. 非機能要件
- 処理はオンデバイスのみで完結する。
- 画像を保存しない。
- 外部送信を行わない。
- 実行結果は出力に限定し、記録しない。
- 本PRDはロック実行だけを担当する。

## 11. 受け入れ条件
- `lock_required` が必要である場合にだけ画面ロックが実行される。
- ロック完了時に `lock_execution_result` が成功になる。
- ロック未実行時に `lock_execution_result` が未実行になる。
- ロック完了不能時に `lock_execution_result` が失敗になる。
- 本PRDが判定、記録、表示を扱わない。

## 12. 要確認事項
- `lock_execution_result` の表現を 07 とどの粒度で固定するか。
- 実行失敗時に追加情報を持たせる必要があるか。
- 未実行を独立した結果として扱う運用でよいか。
