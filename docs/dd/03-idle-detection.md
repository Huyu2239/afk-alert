# 03. アイドル検知 DD

## 1. 概要
本DDは、`docs/prd/03-idle-detection.md` を実装するための設計を定義する。キーボード・マウス操作の停止時間を監視し、`idle_state` と `face_detection_request` を生成する。

## 2. 責務（PRDとの対応）
- ユーザー入力の最終時刻を追跡する。
- `idle_threshold` と `monitoring_enabled` に基づいてアイドル状態を判定する。
- アクティブからアイドルへ遷移した瞬間にのみ `face_detection_request` を出力する。
- 顔検出、ロック判定、ロック実行、記録、表示は扱わない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: Detection / Input Activity
- 上流入力: 02 からの `idle_threshold` / `monitoring_enabled`
- 下流出力: 04 への `face_detection_request`、05 とは間接的に `idle_state` を共有
- 実装境界: OS の入力アイドル時間取得だけを担当し、下流の検知実行は呼び出さない

## 4. コンポーネント構成
- `IdleDetectionCoordinator`
  - 設定購読、タイマー起動、状態遷移制御を担う。
- `SystemIdleTimeProvider`
  - CoreGraphics のアイドル時間 API を呼び出す。
- `IdleEvaluationTimer`
  - 1秒周期で現在のアイドル秒数を評価する。
- `FaceDetectionRequestEmitter`
  - アイドル遷移時のみ一回限りの要求イベントを発火する。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `IdleState` | enum (`active`, `idle`) | 現在のアイドル状態 |
| `FaceDetectionRequest` | struct | `requestID`, `requestedAt` を持つ開始要求 |
| `IdleDetectionContext` | struct | `idleThreshold`, `monitoringEnabled`, `lastEvaluatedIdleSeconds` |

OS 由来のアイドル秒数は内部値として保持し、外部出力は `IdleState` と `FaceDetectionRequest` に限定する。

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `操作イベント` | macOS 入力サブシステム | CoreGraphics が集計するユーザー操作 |
| `idle_threshold` | 02 | 秒単位閾値 |
| `monitoring_enabled` | 02 | 監視の有効/無効 |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `idle_state` | 05 | `active` / `idle` |
| `face_detection_request` | 04 | 一回限りの検出開始要求 |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func tick(now: Date) {
    guard monitoringEnabled, idleThreshold > 0 else {
        currentState = .active
        return
    }

    let idleSeconds = systemIdleTimeProvider.fetchIdleSeconds()
    let nextState: IdleState = idleSeconds >= idleThreshold ? .idle : .active

    if currentState == .active && nextState == .idle {
        requestEmitter.emit(.init(requestID: UUID(), requestedAt: now))
    }

    currentState = nextState
    outputIdleState(currentState)
}
```

`SystemIdleTimeProvider` は `CGEventSource.secondsSinceLastEventType(.combinedSessionState, .null)` を用いて OS のアイドル秒数を取得する。

## 8. 状態管理
- メモリ上で `currentState` を保持する。
- `monitoring_enabled = false` の間は常に `idle_state = active` として扱う。
- `face_detection_request` はイベントであり、同一アイドル継続中に再送しない。

## 9. エラーハンドリング
- アイドル秒数取得に失敗した場合は `idle_state = active` とし、`face_detection_request` を出さない。
- `idle_threshold` が未設定または 0 以下の場合は判定を停止する。
- タイマー停止中に設定が変更された場合は次回 tick から新設定を反映する。

## 10. パフォーマンス考慮
- 監視は 1 秒周期の軽量ポーリングに限定する。
- CoreGraphics の集計値を読むだけで、イベントタップや高頻度コールバックを使わない。
- `face_detection_request` はアイドル遷移時のみ生成し、下流の無駄な起動を防ぐ。

## 11. セキュリティ / プライバシー考慮
- 取得するのは入力停止時間だけで、キー内容や座標履歴は保存しない。
- 画像・映像は扱わない。
- 外部通信は行わない。

## 12. テスト戦略
- 単体テスト
  - `idleSeconds < idle_threshold` で `active` を返すこと
  - `idleSeconds >= idle_threshold` で `idle` を返すこと
  - `active -> idle` 遷移時にのみ `face_detection_request` が出ること
  - `monitoring_enabled = false` で常に `active` になること
- 結合テスト
  - 02 の設定変更が次回評価から反映されること
  - 04 が重複要求なしで起動すること

## 13. 将来拡張ポイント
- スリープ復帰直後の再評価最適化
- ポーリング間隔の動的調整
- 複数入力ソースに対する統合アイドル時間戦略

