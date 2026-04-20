# 08. フィードバック表示 DD

## 1. 概要
本DDは、`docs/prd/08-feedback-presentation.md` を実装するための設計を定義する。日次件数と累計件数を読み取り専用で受け取り、ユーザーに提示する `表示内容` を生成してメニューバーまたは通知へ渡す。

## 2. 責務（PRDとの対応）
- `daily_lock_miss_count` と `total_lock_miss_count` から表示文言を生成する。
- 表示先アダプタへ `表示内容` を渡す。
- 記録更新、設定変更、ロック実行は扱わない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: Presentation
- 上流入力: 07 の集計値
- 下流出力: メニューバー表示面またはローカル通知表示面
- 実装境界: 読み取り専用の整形と描画依頼まで。件数の更新責務は持たない。

## 4. コンポーネント構成
- `FeedbackPresentationCoordinator`
  - 入力値の整合確認、表示内容生成、表示面への配信を担当する。
- `FeedbackContentBuilder`
  - 日本語文言を組み立てる。
- `PresentationSurface`
  - `render(_ content: FeedbackContent)` を持つ抽象インターフェース。
- `MenuBarFeedbackSurface`
  - `NSStatusItem` またはメニュー先頭行へ表示する。
- `NotificationFeedbackSurface`
  - `UNUserNotificationCenter` によるローカル通知を表示する。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `FeedbackContent` | struct | `title`, `message`, `accessibilityLabel` を保持 |
| `DailyLockMissCount` | value object | 今日の件数 |
| `TotalLockMissCount` | value object | 累計件数 |

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `daily_lock_miss_count` | 07 | 当日の件数 |
| `total_lock_miss_count` | 07 | 累計件数 |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `表示内容` | 表示面アダプタ | 整形済み表示文言 |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func present(daily: DailyLockMissCount, total: TotalLockMissCount?) {
    guard daily.value >= 0 else { return }

    let message: String
    if let total {
        message = "今日は\(daily.value)回ロックせずに離席しました。累計は\(total.value)回です。"
    } else {
        message = "今日は\(daily.value)回ロックせずに離席しました。"
    }

    let content = FeedbackContent(
        title: "AFK Alert",
        message: message,
        accessibilityLabel: message
    )

    surfaces.forEach { $0.render(content) }
}
```

表示先は `PresentationSurface` 実装に委譲し、本DDは入力値を更新しない。

## 8. 状態管理
- 表示モジュールは最新の `FeedbackContent` をメモリ上に 1 件保持する。
- 件数はキャッシュしない。正本は 07 の出力とする。
- 再描画時は毎回入力値から表示内容を再生成する。

## 9. エラーハンドリング
- `daily_lock_miss_count` が取得不能または負値の場合は表示更新を中止する。
- `total_lock_miss_count` が取得不能な場合は、今日の件数だけを含む文言を生成する。
- 表示面アダプタが失敗しても入力値は変更しない。別の表示面があれば継続する。

## 10. パフォーマンス考慮
- 文字列整形と軽量 UI 更新のみとし、件数更新時にだけ再描画する。
- 通知表示はローカル OS 機能を使い、外部処理を挟まない。

## 11. セキュリティ / プライバシー考慮
- 表示に使うのは件数のみで、画像・映像・個人識別情報は扱わない。
- 外部通信は行わない。
- 表示モジュールは読み取り専用で、集計データを変更しない。

## 12. テスト戦略
- 単体テスト
  - 日次件数だけで表示文言を生成できること
  - 累計件数ありで拡張文言を生成できること
  - 異常値で表示更新しないこと
- 結合テスト
  - 07 の件数更新後に表示内容が更新されること
  - メニューバー面、通知面の各アダプタが `FeedbackContent` を受け取ること

## 13. 将来拡張ポイント
- 表示文言テンプレートのローカライズ
- 表示面アダプタの差し替え
- アクセシビリティ向け読み上げ最適化

