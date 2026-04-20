# 07. ロック忘れ記録確定と集計 DD

## 1. 概要
本DDは、`docs/prd/07-lock-miss-recording-and-aggregation.md` を実装するための設計を定義する。`lock_miss_candidate` を候補イベントとして受け取り、`lock_execution_result` が成功した場合のみ記録を確定し、日次件数と累計件数を更新する。

## 2. 責務（PRDとの対応）
- `lock_miss_candidate` を候補イベントとして扱う。
- `lock_execution_result = success` のときだけ確定記録へ昇格させる。
- ローカル保存済みデータを更新し、`daily_lock_miss_count`、`total_lock_miss_count`、`更新データ` を返す。
- 判定、ロック実行、表示は扱わない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: Recording
- 上流入力: 05 の `lock_miss_candidate`、06 の `lock_execution_result`
- 下流出力: 08 の集計値、ローカル永続層への `更新データ`
- 永続化境界: ローカル保存のみ。外部送信しない。

## 4. コンポーネント構成
- `LockMissRecordingService`
  - 確定可否判定、重複防止、集計更新を行う。
- `LockMissRepository`
  - `UserDefaults` に保存された集計データの読込・書込を担当する。
- `DailyAggregationCalculator`
  - ローカル日付キー単位の件数を計算する。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `LockMissCandidateEvent` | struct | `id`, `occurredAt` を持つ候補イベント |
| `ConfirmedLockMissRecord` | struct | 確定済み記録 |
| `LockMissAggregateData` | struct | `confirmedIDs`, `dailyCounts`, `totalCount` を保持 |
| `DailyLockMissCount` | value object | 当日の件数 |
| `TotalLockMissCount` | value object | 累計件数 |

`dailyCounts` のキーはローカルタイムゾーンの `yyyy-MM-dd` 文字列で管理する。

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `lock_miss_candidate` | 05 | 候補イベントまたは候補なし |
| `lock_execution_result` | 06 | `success` / `failure` / `notExecuted` |
| `既存データ` | `LockMissRepository` | 現在の集計スナップショット |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `daily_lock_miss_count` | 08 | 当日の件数 |
| `total_lock_miss_count` | 08 | 累計件数 |
| `更新データ` | `LockMissRepository` | 更新後スナップショット |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func record(candidate: LockMissCandidate, result: LockExecutionResult, existing: LockMissAggregateData, now: Date) -> RecordingOutput {
    guard case let .candidate(event) = candidate else {
        return .from(existing, today: now)
    }
    guard result == .success else {
        return .from(existing, today: now)
    }
    guard !existing.confirmedIDs.contains(event.id.uuidString) else {
        return .from(existing, today: now)
    }

    var updated = existing
    let dayKey = localDayKey(for: event.occurredAt)
    updated.confirmedIDs.insert(event.id.uuidString)
    updated.dailyCounts[dayKey, default: 0] += 1
    updated.totalCount += 1

    return .from(updated, today: now)
}
```

書込時は `LockMissRepository` が更新後スナップショットを丸ごと保存する。

## 8. 状態管理
- 正本は `LockMissRepository` のローカルデータとする。
- メモリ上には起動中のキャッシュを持ち、書込成功後に差し替える。
- 候補イベント ID を `confirmedIDs` に残し、二重確定を防ぐ。

## 9. エラーハンドリング
- `lock_execution_result = failure / notExecuted` では確定しない。
- `既存データ` の読込・デコードに失敗した場合は更新を中止し、最後に読めた有効スナップショットを維持する。
- 書込失敗時はメモリキャッシュを巻き戻し、出力件数も更新前値を返す。

## 10. パフォーマンス考慮
- 保存対象は件数と最小限の識別子だけに絞る。
- 更新は候補確定時のみ行い、通常時は読込済みキャッシュを再利用する。
- 件数計算は `dailyCounts` と `totalCount` の増分更新で行い、全履歴再集計を避ける。

## 11. セキュリティ / プライバシー考慮
- 保存するのは候補イベント ID、日付キー、件数のみで、画像・映像は保存しない。
- 外部通信は行わない。
- データはローカル保存のみとし、ユーザー行動の最小限情報だけを保持する。

## 12. テスト戦略
- 単体テスト
  - `candidate + success` で件数が 1 増えること
  - `candidate + failure/notExecuted` で件数が増えないこと
  - 同一候補 ID が二重確定されないこと
  - 日付キーがローカル日付で計算されること
- 結合テスト
  - 保存後に再起動しても件数が復元されること
  - 08 が更新後件数を読み取れること

## 13. 将来拡張ポイント
- 保存先を `UserDefaults` からローカル DB へ移行
- 日次以外の集計粒度追加
- 期限付きで `confirmedIDs` を圧縮する保守処理

