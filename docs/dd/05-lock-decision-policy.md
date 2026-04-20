# 05. ロック判定ポリシー DD

## 1. 概要
本DDは、`docs/prd/05-lock-decision-policy.md` を実装するための設計を定義する。`idle_state`、`face_detection_result`、`session_lock_state` を入力に、ロック要否と候補イベント `lock_miss_candidate` を決定する純粋な判定モジュールを設計する。

## 2. 責務（PRDとの対応）
- `idle_state`、`face_detection_result`、`session_lock_state` の組み合わせで `lock_required` を決める。
- 自動ロック対象となったときに `lock_miss_candidate` を候補イベントとして生成する。
- 実行、記録確定、表示は扱わない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: Decision
- 上流入力: 03 の `idle_state`、04 の `face_detection_result`、常駐アプリ本体ランタイムが保持する `session_lock_state`
- 下流出力: 06 の `lock_required`、07 の `lock_miss_candidate`
- 実装境界: 副作用なしの判定関数として実装し、永続化や OS 呼び出しを持たない

`session_lock_state` は 02/03/04/06/07/08 の責務ではなく、常駐アプリ本体が macOS のセッションロック/アンロック通知を購読して保持するランタイム状態スナップショットとして 05 に供給する。

## 4. コンポーネント構成
- `LockDecisionEngine`
  - 判定ルール本体。入力から出力を生成する。
- `LockMissCandidateFactory`
  - 候補イベント識別子と発生時刻を付与する。
- `DecisionSnapshot`
  - 同一入力に対する出力のまとまりを保持する。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `SessionLockState` | enum (`locked`, `unlocked`) | 判定時点のセッションロック状態 |
| `LockRequired` | enum (`required`, `notRequired`) | ロック実行要否 |
| `LockMissCandidate` | enum (`none`, `candidate`) | 候補イベントの有無 |
| `LockMissCandidateEvent` | struct | `id`, `occurredAt` を持つ候補イベント |
| `DecisionSnapshot` | struct | `lockRequired`, `lockMissCandidate` を保持 |

`lock_miss_candidate` は候補イベントであり、確定記録ではない。

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `idle_state` | 03 | `active` / `idle` |
| `face_detection_result` | 04 | `requestID`、`completedAt`、`outcome` を含む判定結果 |
| `session_lock_state` | 常駐アプリ本体ランタイム | 判定時点の `locked` / `unlocked` |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `lock_required` | 06 | `required` / `notRequired` |
| `lock_miss_candidate` | 07 | 候補イベントまたは候補なし |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func evaluate(idleState: IdleState, faceResult: FaceDetectionResult, sessionLockState: SessionLockState) -> DecisionSnapshot {
    guard idleState == .idle else {
        return .init(lockRequired: .notRequired, lockMissCandidate: .none)
    }
    guard sessionLockState == .unlocked else {
        return .init(lockRequired: .notRequired, lockMissCandidate: .none)
    }

    switch faceResult.outcome {
    case .faceAbsent:
        let candidate = LockMissCandidateEvent(id: faceResult.requestID, occurredAt: faceResult.completedAt)
        return .init(lockRequired: .required, lockMissCandidate: .candidate(candidate))
    case .facePresent, .indeterminate:
        return .init(lockRequired: .notRequired, lockMissCandidate: .none)
    }
}
```

## 8. 状態管理
- モジュール内の永続状態は持たない。
- `session_lock_state` は常駐アプリ本体ランタイムが保持する最新スナップショットを入力として受け取る。
- 候補イベント ID は 03 で生成され 04 が引き継いだ `requestID` を流用し、07 側で重複確定防止に使う。
- 同一入力スナップショットに対して同一出力を返せるよう、候補イベント識別子は入力由来とする。

## 9. エラーハンドリング
- `idle_state` を解釈できない場合は `notRequired` / `none` を返す。
- `session_lock_state` を受け取れない場合は `lock_miss_candidate` を生成せず、`notRequired` / `none` を返す。
- `face_detection_result = indeterminate` は安全側として `notRequired` / `none` を返す。
- `session_lock_state = locked` の場合は、手動ロック済みと解釈して `lock_miss_candidate` を生成しない。

## 10. パフォーマンス考慮
- 単一関数評価のみで、CPU・メモリ負荷は極小とする。
- 外部 I/O を行わないためメインスレッドでも実行可能だが、パイプライン統一のため直列キュー上で扱う。

## 11. セキュリティ / プライバシー考慮
- 入力は状態値のみで、画像・映像・個人情報を扱わない。
- 候補イベントには識別子と時刻のみを含める。
- 外部通信は行わない。

## 12. テスト戦略
- 単体テスト
  - `idle + unlocked + faceAbsent` で `required` と候補イベントが返ること
  - `idle + locked + faceAbsent` で `notRequired` / `none` になること
  - `idle + unlocked + facePresent` で `notRequired` になること
  - `idle + unlocked + indeterminate` で `notRequired` になること
  - `active + any` で `notRequired` になること
  - `session_lock_state` 欠落時に `notRequired` / `none` になること
- 契約テスト
  - 06 と 07 が期待する enum / event 形式に一致すること

## 13. 将来拡張ポイント
- 判定理由コードの追加
- 候補イベントへの最小限メタデータ付与
- 追加入力が仕様化された場合のルール拡張
