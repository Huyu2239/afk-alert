# 06. ロック実行 DD

## 1. 概要
本DDは、`docs/prd/06-lock-execution.md` を実装するための設計を定義する。`lock_required` が必要のときだけ macOS の画面ロックを実行し、結果を `lock_execution_result` として出力する。

## 2. 責務（PRDとの対応）
- `lock_required` を受け取り、必要時だけロック実行する。
- 実行結果を `success` / `failure` / `notExecuted` で返す。
- 判定、記録、表示、再試行方針は扱わない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: Execution
- 上流入力: 05 の `lock_required`
- 下流出力: 07 の `lock_execution_result`
- 実装境界: macOS ロック起動まで。結果の記録や通知は行わない。

## 4. コンポーネント構成
- `LockExecutionCoordinator`
  - 入力受付、実行直列化、結果返却を担う。
- `ScreenLockCommandRunner`
  - `Process` で `/System/Library/CoreServices/Menu Extras/User.menu/Contents/Resources/CGSession -suspend` を実行する。
- `LockExecutionResultMapper`
  - 終了コードとプロセス起動結果を `LockExecutionResult` に変換する。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `LockExecutionResult` | enum (`success`, `failure`, `notExecuted`) | 実行結果 |
| `LockCommandContext` | struct | 実行開始時刻、プロセス終了コードを保持 |
| `LockRequired` | enum (`required`, `notRequired`) | 上流入力 |

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `lock_required` | 05 | `required` / `notRequired` |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `lock_execution_result` | 07 | `success` / `failure` / `notExecuted` |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func execute(_ lockRequired: LockRequired) async -> LockExecutionResult {
    guard lockRequired == .required else {
        return .notExecuted
    }

    do {
        let exitCode = try await screenLockCommandRunner.run()
        return exitCode == 0 ? .success : .failure
    } catch {
        return .failure
    }
}
```

`ScreenLockCommandRunner` は `Process.executableURL` に `CGSession` を設定し、引数 `["-suspend"]` で実行する。

## 8. 状態管理
- 実行モジュールは内部状態として `idle` / `executing` を持つ。
- 1 回の `lock_required` に対して 1 回だけコマンドを起動する。
- 実行中に追加入力が来た場合は直列キューへ積み、並列起動を避ける。

## 9. エラーハンドリング
- `lock_required = notRequired` では `notExecuted` を返す。
- 実行ファイルが見つからない、起動できない、終了コード非 0 の場合は `failure` を返す。
- タイムアウトやプロセス異常終了も `failure` とする。
- 再試行判断は出力までに留め、本モジュール内で自動再試行しない。

## 10. パフォーマンス考慮
- 実行は必要時のみ行い、通常時の常駐負荷を持たない。
- プロセス起動はバックグラウンドキューで行い、UI スレッドを塞がない。

## 11. セキュリティ / プライバシー考慮
- 実行するのはローカル OS 付属コマンドのみで、外部通信は行わない。
- 画像・映像・行動履歴は保存しない。
- private API は使わず、OS 標準の画面ロック経路を利用する。

## 12. テスト戦略
- 単体テスト
  - `notRequired` で `notExecuted` が返ること
  - 終了コード 0 で `success` になること
  - 起動失敗または非 0 で `failure` になること
- 結合テスト
  - 05 の `required` が実際のロックコマンド実行に接続されること
  - 07 が結果を受け取り、成功時のみ記録確定へ進むこと

## 13. 将来拡張ポイント
- 実行結果にローカルエラー分類を追加
- ロックコマンド実装の差し替え
- サンドボックス条件に応じた実行経路切替

