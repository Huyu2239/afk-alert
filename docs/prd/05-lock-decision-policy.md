# 05. ロック判定ポリシー

## 1. 概要
本PRDは、判定だけを扱う。対象は `idle_state` と `face_detection_result` を受けて、`lock_required` と `lock_miss_candidate` を出力することに限定する。

## 2. 目的
- アイドル状態かつ顔なしである場合に、ロック実行が必要かどうかを決める。
- 自動ロック対象となった未確定候補イベントを `lock_miss_candidate` として生成する。

## 3. スコープ
- `idle_state` の解釈
- `face_detection_result` の解釈
- `lock_required` の出力
- `lock_miss_candidate` の出力

## 4. 扱わないこと
- 実行
- 記録確定
- 表示

## 5. 入力
- `idle_state`
- `face_detection_result`

## 6. 出力
- `lock_required`
- `lock_miss_candidate`

## 7. 状態
- `lock_required` は、ロック実行が必要か不要かを表す。
- `lock_miss_candidate` は、未確定の候補イベント、または候補なしを表す。
- `lock_miss_candidate` は、「手動ロックされていない状態で離席し、自動ロック対象となった候補イベント」であり、この時点では未確定である。

## 8. 正常系ロジック
1. `idle_state` がアイドル状態であり、`face_detection_result` が顔なしである場合、`lock_required` を必要として出力する。
2. 前項の条件を満たす場合、`lock_miss_candidate` を候補ありとして生成する。
3. `idle_state` がアイドル状態ではない場合、`lock_required` を不要として出力する。
4. `face_detection_result` が顔ありである場合、`lock_required` を不要として出力する。
5. `lock_required` が不要である場合、`lock_miss_candidate` は候補なしとする。

## 9. 異常系・エッジケース
- `face_detection_result` が判定不能である場合、`lock_required` は不要とする。
- `idle_state` を解釈できない場合、`lock_required` は不要とする。
- 入力が不足している場合、`lock_miss_candidate` は生成しない。
- `lock_miss_candidate` の定義には「手動ロックされていない状態」が含まれるが、現行入力にはその明示情報がないため、この点は要確認事項として扱う。

## 10. 非機能要件
- 判定はオンデバイスのみで完結する。
- 画像を保存しない。
- 外部送信を行わない。
- 同一入力に対して同一出力を返す。
- 本PRDは判定結果の出力だけを行う。

## 11. 受け入れ条件
- `idle_state` がアイドル状態で、`face_detection_result` が顔なしである場合、`lock_required` が必要になる。
- `idle_state` がアイドル状態で、`face_detection_result` が顔なしである場合、`lock_miss_candidate` が生成される。
- `face_detection_result` が顔ありまたは判定不能である場合、`lock_required` は不要になる。
- `lock_required` が不要である場合、`lock_miss_candidate` は生成されない。
- 本PRDが実行、記録確定、表示を扱わない。

## 12. 要確認事項
- `idle_state` の表現を 03 とどの粒度で固定するか。
- `face_detection_result` の表現を 04 とどの粒度で固定するか。
- `lock_miss_candidate` の定義に含まれる「手動ロックされていない状態」を、現行入力のままでどう担保するか。
