import Combine
import CoreMotion
import SwiftUI

// ==========================================
// センサー監視クラス (スマホの向き検知)
// ==========================================
@MainActor
final class MotionManager: ObservableObject {
    private let motionManager = CMMotionManager()
    @Published private(set) var isFaceDown = false

    var isDeviceMotionAvailable: Bool {
        motionManager.isDeviceMotionAvailable
    }

    // センサーの監視を開始
    func start(active: Bool) {
        guard motionManager.isDeviceMotionAvailable else {
            isFaceDown = false
            return
        }
        // タイマー動作中は頻繁に(0.2秒)、それ以外は少し間隔を空けて(0.5秒)更新
        motionManager.deviceMotionUpdateInterval = active ? 0.2 : 0.5

        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let z = motion.gravity.z
            // 重力加速度(z)から画面が下を向いているか判定
            if z > 0.8 { self.isFaceDown = true }
            else if z < 0.6 { self.isFaceDown = false }
        }
    }

    // センサーの監視を停止
    func stop() { motionManager.stopDeviceMotionUpdates() }
    deinit { motionManager.stopDeviceMotionUpdates() }
}
