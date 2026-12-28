import Foundation
import CoreMotion
import Observation

/// Monitors device roll angle via CoreMotion while the app is active in the
/// foreground and reports a normalized tilt dimming boost (0.0...1.0).
@MainActor
@Observable
final class MotionPrivacyMonitor {
    private let motionManager = CMMotionManager()
    private(set) var currentRollDegrees: Double = 0
    private(set) var isMonitoring: Bool = false

    func start(interval: TimeInterval = 1.0 / 20.0) {
        guard !isMonitoring, motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = interval
        isMonitoring = true

        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let rollDeg = abs(motion.attitude.roll * 180.0 / .pi)
            MainActor.assumeIsolated {
                // Smooth low-pass filter to avoid jitter and unnecessary SwiftUI redraws.
                let smoothed = (self.currentRollDegrees * 0.78) + (rollDeg * 0.22)
                if abs(smoothed - self.currentRollDegrees) >= 0.4 {
                    self.currentRollDegrees = smoothed
                }
            }
        }
    }

    func stop() {
        guard isMonitoring else { return }
        motionManager.stopDeviceMotionUpdates()
        isMonitoring = false
        currentRollDegrees = 0
    }

    /// Computes additional dimming factor based on how far the device rolls past threshold.
    func tiltBoost(enabled: Bool, thresholdDegrees: Double) -> Double {
        guard enabled else { return 0 }
        let excess = max(0, currentRollDegrees - thresholdDegrees)
        return min(excess / 30.0, 1.0)
    }
}
