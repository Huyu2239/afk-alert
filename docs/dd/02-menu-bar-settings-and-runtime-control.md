# 02. メニューバー設定と実行制御 DD

## 1. 概要
本DDは、`docs/prd/02-menu-bar-settings-and-runtime-control.md` を実装するための設計を定義する。メニューバー常駐 UI から設定値を更新し、監視の有効/無効とアプリ終了指示を出力する。

## 2. 責務（PRDとの対応）
- `idle_threshold`、`detection_window`、`monitoring_enabled` をユーザー操作で更新する。
- `app_exit_command` を一時イベントとして出力する。
- 出力した設定値を他モジュールへ配信する。
- Detection / Decision / Execution / Recording / Presentation の内部実装には立ち入らない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: Control / Menu Bar
- 呼び出し元: 常駐アプリ本体
- 下流への提供: 03 Idle Detection、04 Face Detection、AppLifecycle
- 永続化境界: 設定値はローカル保存し、終了指示は保存しない

## 4. コンポーネント構成
- `MenuBarController`
  - `NSStatusItem` と `NSMenu` を生成し、ユーザー操作を受ける。
- `SettingsStore`
  - `UserDefaults` に `idle_threshold`、`detection_window`、`monitoring_enabled` を保存する。
- `ControlStatePublisher`
  - 設定変更を `AsyncStream` または `Combine` で他モジュールへ配信する。
- `AppExitCommandEmitter`
  - 終了メニュー選択時に一回限りのイベントを発火する。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `RuntimeSettings` | struct | `idleThreshold`, `detectionWindow`, `monitoringEnabled` を保持 |
| `IdleThreshold` | value object | 秒単位の閾値 |
| `DetectionWindow` | value object | 秒単位の検出時間 |
| `AppExitCommand` | enum (`requested`) | 一回限りの終了指示 |

デフォルト値は PRD に合わせて `idle_threshold = 15s`、`detection_window = 15s` とする。`monitoring_enabled` の初期値は `AppConfiguration` から注入し、保存済み値がある場合はそちらを優先する。

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `ユーザー操作` | `NSMenuItem` | 閾値変更、検出時間変更、監視ON/OFF、終了 |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `idle_threshold` | 03 | 秒単位の閾値 |
| `detection_window` | 04 | 秒単位の検出時間 |
| `monitoring_enabled` | 03 | 監視の有効/無効 |
| `app_exit_command` | AppLifecycle | 終了要求イベント |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func handleMenuAction(_ action: MenuAction) {
    var settings = settingsStore.loadOrDefault()

    switch action {
    case .changeIdleThreshold(let seconds):
        guard seconds > 0 else { return }
        settings.idleThreshold = seconds
        settingsStore.save(settings)
        statePublisher.publish(settings)

    case .changeDetectionWindow(let seconds):
        guard seconds > 0 else { return }
        settings.detectionWindow = seconds
        settingsStore.save(settings)
        statePublisher.publish(settings)

    case .toggleMonitoring(let enabled):
        settings.monitoringEnabled = enabled
        settingsStore.save(settings)
        statePublisher.publish(settings)

    case .quitApp:
        exitCommandEmitter.emit(.requested)
    }
}
```

## 8. 状態管理
- 現在値は `SettingsStore` と `MenuBarController` のメモリ上スナップショットで保持する。
- `app_exit_command` は状態ではなくイベントとして扱い、処理後に破棄する。
- 同じ値への更新は no-op として再配信しない。

## 9. エラーハンドリング
- 無効な設定値は破棄し、現在値を維持する。
- `UserDefaults` 書込失敗時はメモリ状態も更新しない。
- メニュー構築失敗時は設定UIを出せないため、既定値で起動継続し、ローカルログのみ残す。

## 10. パフォーマンス考慮
- メニューバー操作時のみ保存と配信を行い、常時負荷を持たない。
- `NSStatusItem` は単一インスタンスで保持し、不要な再生成を避ける。

## 11. セキュリティ / プライバシー考慮
- 保存対象は閾値と ON/OFF 状態のみで、画像・映像・検知結果は保存しない。
- 外部通信は行わない。
- 権限情報や行動履歴の編集責務は持たない。

## 12. テスト戦略
- 単体テスト
  - 各メニュー操作が対応する設定値だけを更新すること
  - 不正値が保存されないこと
  - `quitApp` が `app_exit_command` のみを発火すること
- UI テスト
  - メニューバーから閾値変更、監視切替、終了操作が行えること
- 結合テスト
  - 03 と 04 が設定変更イベントを受け取れること

## 13. 将来拡張ポイント
- SwiftUI ベースのメニューバー popover への差し替え
- 設定値入力方式の追加
- ローカル設定保存先を `UserDefaults` から軽量 DB へ置換
