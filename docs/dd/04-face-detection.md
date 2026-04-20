# 04. 顔有無判定 DD

## 1. 概要
本DDは、`docs/prd/04-face-detection.md` を実装するための設計を定義する。`face_detection_request` を受けたときだけカメラを起動し、一定時間内の顔の有無を判定して `face_detection_result` を返す。

## 2. 責務（PRDとの対応）
- `consent_state` と `camera_permission_state` を前提条件として確認する。
- `detection_window` の間だけ映像フレームを取得し、顔があるかどうかだけを判定する。
- 判定後は必ずカメラを停止する。
- 個人識別、画像保存、外部送信、ロック判定、記録は扱わない。

## 3. アーキテクチャ上の位置づけ
- レイヤ: Detection / Vision
- 上流入力: 01 からの同意・権限状態、02 からの `detection_window`、03 からの `face_detection_request`
- 下流出力: 05 への `face_detection_result`
- 実装境界: カメラ取得と顔矩形検出まで。ロック可否は判断しない。

## 4. コンポーネント構成
- `FaceDetectionCoordinator`
  - 要求受付、前提条件確認、セッション開始/停止を制御する。
- `CameraSessionManager`
  - `AVCaptureSession`、`AVCaptureDeviceInput`、`AVCaptureVideoDataOutput` を管理する。
- `VisionFaceDetector`
  - `VNDetectFaceRectanglesRequest` を実行し、顔矩形の有無だけを返す。
- `DetectionWindowController`
  - 期限到来でセッションを終了させるタイマーを管理する。

## 5. データ構造
| 名称 | 形式 | 用途 |
| --- | --- | --- |
| `FaceDetectionResult` | struct | `requestID`, `completedAt`, `outcome` を持つ判定結果 |
| `FaceDetectionOutcome` | enum (`facePresent`, `faceAbsent`, `indeterminate`) | 判定結果本体 |
| `FaceDetectionSession` | struct | `requestID`, `startedAt`, `deadline`, `didEmitResult` を保持 |
| `DetectionWindow` | value object | 秒単位の検出期間 |

## 6. インターフェース定義（入力 / 出力）
### 入力
| 名称 | 供給元 | 内容 |
| --- | --- | --- |
| `consent_state` | 01 | `accepted` / その他 |
| `camera_permission_state` | 01 | `authorized` / その他 |
| `face_detection_request` | 03 | 検出開始イベント |
| `detection_window` | 02 | 秒単位検出期間 |

### 出力
| 名称 | 受け取り先 | 内容 |
| --- | --- | --- |
| `face_detection_result` | 05 | `requestID` 付きの判定結果 |

## 7. 処理フロー（ステップ or 疑似コード）
```swift
func handle(request: FaceDetectionRequest) async {
    guard consentState == .accepted else {
        emit(.init(requestID: request.requestID, completedAt: Date(), outcome: .indeterminate))
        return
    }
    guard cameraPermissionState == .authorized else {
        emit(.init(requestID: request.requestID, completedAt: Date(), outcome: .indeterminate))
        return
    }
    guard detectionWindow > 0 else {
        emit(.init(requestID: request.requestID, completedAt: Date(), outcome: .indeterminate))
        return
    }

    let session = try cameraSessionManager.start()
    defer { cameraSessionManager.stop() }

    let deadline = Date().addingTimeInterval(detectionWindow)
    while Date() < deadline {
        let sampleBuffer = try await session.nextFrame()
        let hasFace = try visionFaceDetector.detectFace(in: sampleBuffer)
        if hasFace {
            emit(.init(requestID: request.requestID, completedAt: Date(), outcome: .facePresent))
            return
        }
    }

    emit(.init(requestID: request.requestID, completedAt: Date(), outcome: .faceAbsent))
}
```

`VisionFaceDetector` は `Vision` フレームワークを用い、検出対象は顔矩形の存在有無だけに限定する。

## 8. 状態管理
- 同時に保持する `FaceDetectionSession` は 1 件のみとする。
- 判定結果を一度出力したら `didEmitResult = true` とし、同セッションから再出力しない。
- 要求がない通常時は `AVCaptureSession` を生成しない。

## 9. エラーハンドリング
- 同意未完了、権限未許可、`detection_window` 不正値では `outcome = indeterminate` を返す。
- カメラ開始失敗、フレーム取得失敗、Vision 実行失敗では `outcome = indeterminate` を返し、必ずセッションを停止する。
- 要求が連続した場合は直列キューで順次処理し、前セッション完了前の並列実行を許可しない。

## 10. パフォーマンス考慮
- カメラ起動は要求時のみ行う。
- Vision 実行は専用バックグラウンドキューで処理する。
- フレームは全件判定せず、必要十分な頻度でサンプリングして CPU 使用率を抑える。

## 11. セキュリティ / プライバシー考慮
- 顔の個人識別は行わない。
- 画像・映像・フレームバッファは永続化しない。
- 外部通信は行わない。
- カメラ停止を `defer` で保証し、不要な継続利用を避ける。

## 12. テスト戦略
- 単体テスト
  - 同意未完了で `outcome = indeterminate` を返すこと
  - 権限未許可で `outcome = indeterminate` を返すこと
  - 検出ウィンドウ内で顔ありなら `outcome = facePresent` を返すこと
  - 検出ウィンドウ満了まで顔なしなら `outcome = faceAbsent` を返すこと
  - 出力結果に要求元 `requestID` と `completedAt` が保持されること
- 結合テスト
  - 03 の要求でのみカメラが起動すること
  - 結果出力後にセッションが停止すること

## 13. 将来拡張ポイント
- Vision リクエストの最適化
- カメラデバイス選択ポリシーの差し替え
- 低負荷サンプリング戦略の調整
