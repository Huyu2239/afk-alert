# 01. 初回同意とカメラ権限 DD

## 1. 概要
本DDは、`docs/prd/01-initial-consent-and-camera-permission.md` を実装するための設計を定義する。初回起動時に利用目的とプライバシー条件を明示し、ユーザー同意と macOS のカメラ権限状態を確定する。

## 2. 責務（PRDとの対応）
- 初回状態の判定を行う。
- 同意ダイアログを表示し、`consent_state` を確定する。
- カメラ権限状態を確認し、必要時のみ OS の権限要求を起動する。
- 出力は `consent_state` と `camera_permission_state` に限定する。
- Detection / Decision / Execution / Recording / Presentation / Control は扱わない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: App Launch / Consent
- 呼び出し元: アプリ起動時の `AppCoordinator`
- 下流への提供: 04 Face Detection が参照する `consent_state` / `camera_permission_state`
- 永続化境界: 同意状態のみローカル保存し、権限状態は OS 状態を正とする

## 4. コンポーネント構成
- `ConsentCoordinator`
  - 初回判定、同意UI表示、権限確認フロー全体を制御する。
- `ConsentStore`
  - `UserDefaults` に同意状態を保存・読込する。
- `ConsentDialogPresenter`
  - `NSAlert` または初回専用ウィンドウで説明文を表示する。
- `CameraPermissionService`
  - `AVCaptureDevice.authorizationStatus(for: .video)` と `requestAccess(for: .video)` を呼ぶ。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `ConsentState` | enum (`undetermined`, `accepted`, `declined`) | 初回同意状態 |
| `CameraPermissionState` | enum (`undetermined`, `authorized`, `denied`) | カメラ権限状態 |
| `ConsentSnapshot` | struct | `consentState` と `cameraPermissionState` の組 |
| `LaunchContext` | struct | `isFirstLaunch` を保持する起動時入力 |

`isFirstLaunch` は `ConsentStore` に同意状態が未保存であることをもって判定する。

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `初回状態` | `ConsentStore` | 同意状態の保存有無から求める |
| `カメラ許可状態` | `AVCaptureDevice` | 現在の OS 権限状態 |
| `ユーザー操作` | 同意UI | 同意 / 不同意 / ダイアログ未完了 |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `consent_state` | AppCoordinator, 04 | `ConsentState` |
| `camera_permission_state` | AppCoordinator, 04 | `CameraPermissionState` |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func resolveConsent() async -> ConsentSnapshot {
    let storedConsent = consentStore.load()
    let consentState = storedConsent ?? .undetermined

    guard consentState != .declined else {
        return .init(consentState: .declined, cameraPermissionState: .undetermined)
    }

    let accepted = try await consentDialogPresenter.presentIfNeeded(isFirstLaunch: storedConsent == nil)
    guard accepted else {
        consentStore.save(.declined)
        return .init(consentState: .declined, cameraPermissionState: .undetermined)
    }

    consentStore.save(.accepted)

    switch cameraPermissionService.authorizationStatus() {
    case .authorized:
        return .init(consentState: .accepted, cameraPermissionState: .authorized)
    case .notDetermined:
        let granted = await cameraPermissionService.requestAccess()
        return .init(consentState: .accepted, cameraPermissionState: granted ? .authorized : .denied)
    default:
        return .init(consentState: .accepted, cameraPermissionState: .denied)
    }
}
```

不同意が確定した場合は `AppCoordinator` がアプリ終了処理へ渡す。本DD自体は終了実行を担当しない。

## 8. 状態管理
- 同意状態は `UserDefaults` の単一キーで管理する。
- 権限状態は保存せず、起動時または必要時に OS から取得する。
- UI表示中は `ConsentCoordinator` が一時的に `pending` の内部状態を持つが、外部出力には未完了を出さない。

## 9. エラーハンドリング
- 同意UIの表示に失敗した場合は `consent_state = undetermined` とし、下流処理へ進めない。
- 権限状態の取得に失敗した場合は `camera_permission_state = undetermined` とする。
- `requestAccess` 完了前にアプリが終了した場合は保存済み同意状態のみ残し、権限状態は次回起動時に再評価する。

## 10. パフォーマンス考慮
- 起動時に一度だけ状態を解決し、通常時に継続ポーリングしない。
- カメラ権限確認は OS API 呼び出しのみで、カメラセッションを開始しない。

## 11. セキュリティ / プライバシー考慮
- 同意画面には「顔有無判定のためだけにカメラを使う」「画像を保存しない」「外部送信しない」を明記する。
- 保存対象は同意結果のみとし、画像・映像・判定結果は保持しない。
- 外部通信は行わない。

## 12. テスト戦略
- 単体テスト
  - 同意未保存時に初回フローへ入ること
  - 同意済み時に同意UIを再表示しないこと
  - 不同意時に `consent_state = declined` になること
  - 権限 `authorized / notDetermined / denied` を正しく `camera_permission_state` に写像すること
- 結合テスト
  - 起動直後に `ConsentSnapshot` が生成され、04 が参照可能になること
  - 不同意時に下流へ進めないこと

## 13. 将来拡張ポイント
- 同意文面のローカライズ
- 権限未許可時のシステム設定誘導 UI 差し替え
- 初回説明 UI を `NSAlert` から SwiftUI 画面へ置換

