import Foundation
import CoreMotion

@MainActor
@Observable
final class MotionMonitor {
    var currentMovementLevel: Double = 0.0
    var isMonitoring = false
    var isAvailable = false
    
    private let motionManager = CMMotionManager()
    
    struct Measurement {
        let timestamp: Date
        let value: Double
    }
    private var history: [Measurement] = []
    
    init() {
        self.isAvailable = motionManager.isDeviceMotionAvailable
    }
    
    func startMonitoring() {
        guard isAvailable, !isMonitoring else { return }
        
        motionManager.deviceMotionUpdateInterval = 0.1
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] data, error in
            guard let data = data, error == nil else { return }
            
            // CoreMotion callback is on OperationQueue.main, 
            // dispatching explicitly to MainActor task to satisfy Swift 6 isolation
            Task { @MainActor [weak self] in
                self?.updateMovementLevel(with: data)
            }
        }
        self.isMonitoring = true
    }
    
    func stopMonitoring() {
        motionManager.stopDeviceMotionUpdates()
        self.isMonitoring = false
        self.currentMovementLevel = 0.0
        self.history.removeAll()
    }
    
    private func updateMovementLevel(with data: CMDeviceMotion) {
        let x = data.userAcceleration.x
        let y = data.userAcceleration.y
        let z = data.userAcceleration.z
        
        let magnitude = sqrt(x*x + y*y + z*z)
        let scaledMovement = magnitude * 100.0 
        let clamped = min(max(scaledMovement, 0.0), 100.0)
        
        self.currentMovementLevel = (self.currentMovementLevel * 0.8) + (clamped * 0.2)
        
        let now = Date()
        history.append(Measurement(timestamp: now, value: self.currentMovementLevel))
        
        let threshold = now.addingTimeInterval(-30.0)
        history.removeAll(where: { $0.timestamp < threshold })
    }
    
    func getRollingStats() -> (average: Double, peak: Double, duration: Double) {
        guard !history.isEmpty else {
            return (currentMovementLevel, currentMovementLevel, 0.0)
        }
        
        let values = history.map { $0.value }
        let sum = values.reduce(0, +)
        let average = sum / Double(values.count)
        let peak = values.max() ?? 0.0
        
        if let first = history.first?.timestamp, let last = history.last?.timestamp {
            return (average, peak, last.timeIntervalSince(first))
        }
        
        return (average, peak, 0.0)
    }
}
