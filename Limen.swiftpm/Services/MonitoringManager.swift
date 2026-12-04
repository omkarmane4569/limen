import Foundation
import SwiftData
import SwiftUI
import UserNotifications
import AVFoundation

enum MonitoringState {
    case inactive
    case active
}

enum AlertLevel: Int, Comparable {
    case normal = 0
    case approaching = 1
    case high = 2
    case overwhelming = 3
    
    static func < (lhs: AlertLevel, rhs: AlertLevel) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}

@MainActor
@Observable
final class MonitoringManager {
    
    // Core state
    var state: MonitoringState = .inactive
    var monitoringStartTime: Date?
    var durationElevated: TimeInterval = 0
    var lastAlertLevel: AlertLevel = .normal
    var lastNotificationTime: Date?
    
    // Summary tracking
    var sessionPeakSound: Double = 0.0
    var sessionPeakMovement: Double = 0.0
    var timeApproaching: TimeInterval = 0
    var timeHigh: TimeInterval = 0
    var alertsFired: Int = 0
    var overwhelmingEvents: Int = 0
    var sessionHistory: [(timestamp: Date, sound: Double, motion: Double, risk: AlertLevel)] = []
    
    // Settings (persisted manually or via app storage mappings)
    var earlyWarningEnabled: Bool = true
    var highRiskAlertEnabled: Bool = true
    var overwhelmingAlertEnabled: Bool = true
    
    #if DEBUG
    let notificationCooldownSeconds: TimeInterval = 10
    #else
    let notificationCooldownSeconds: TimeInterval = 600
    #endif
    
    // Configurable thresholds for sustained logic
    let approachingPersistenceSeconds: TimeInterval = 10
    let highPersistenceSeconds: TimeInterval = 10
    let overwhelmingPersistenceSeconds: TimeInterval = 5
    let hysteresisResetSeconds: TimeInterval = 15 // Time needed in lower state to reset escalation
    
    private var elevatedStartTime: Date?
    private var lastRecordedRiskLevel: AlertLevel = .normal
    private var timeInLowerState: TimeInterval = 0
    private var lowerStateTimerStart: Date?
    
    // Timers
    private var sessionTimer: Timer?
    
    init() {}
    
    // MARK: - Lifecycle
    func toggleMonitoring() {
        if state == .active {
            stopMonitoring()
        } else {
            startMonitoring()
        }
    }
    
    func startMonitoring() {
        guard state == .inactive else { return }
        
        state = .active
        monitoringStartTime = Date()
        durationElevated = 0
        lastAlertLevel = .normal
        lastNotificationTime = nil
        
        // Reset summary
        sessionPeakSound = 0.0
        sessionPeakMovement = 0.0
        timeApproaching = 0
        timeHigh = 0
        alertsFired = 0
        overwhelmingEvents = 0
        sessionHistory = []
        elevatedStartTime = nil
        lowerStateTimerStart = nil
        
        #if DEBUG
        print("[Monitoring] Started monitoring session.")
        #endif
        
        // Timer for session duration updating
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                // Timer tick just triggers UI update naturally because of @Observable
            }
        }
    }
    
    func stopMonitoring() {
        guard state == .active else { return }
        state = .inactive
        sessionTimer?.invalidate()
        sessionTimer = nil
        #if DEBUG
        print("[Monitoring] Stopped monitoring session.")
        #endif
    }
    
    // MARK: - Risk Evaluation Engine (Called by DashboardViewModel 2x/sec)
    func evaluateContinuousRisk(_ thresholdState: ThresholdState, soundLevel: Double, motionLevel: Double) {
        guard state == .active else { return }
        
        let now = Date()
        
        // Update peaks
        sessionPeakSound = max(sessionPeakSound, soundLevel)
        sessionPeakMovement = max(sessionPeakMovement, motionLevel)
        
        // Parse raw state into internal escalating levels
        let currentLevel: AlertLevel
        switch thresholdState {
        case .normal: currentLevel = .normal
        case .approaching: currentLevel = .approaching
        case .high: currentLevel = .high
        case .overwhelming: currentLevel = .overwhelming
        }
        
        // Tracking accumulated time
        if currentLevel == .approaching { timeApproaching += 0.5 }
        if currentLevel == .high { timeHigh += 0.5 }
        
        // Sustained Time Logic
        if currentLevel >= .approaching {
            if elevatedStartTime == nil {
                elevatedStartTime = now
            }
            durationElevated = now.timeIntervalSince(elevatedStartTime ?? now)
            lowerStateTimerStart = nil // Cancel any hysteresis countdown
            
            checkAlertEscalations(currentLevel: currentLevel, soundLevel: soundLevel, motionLevel: motionLevel)
            
        } else {
            // Hysteresis: We need to see NORMAL for `hysteresisResetSeconds` before resetting escalation tracking
            if let lowerStart = lowerStateTimerStart {
                if now.timeIntervalSince(lowerStart) >= hysteresisResetSeconds {
                    if elevatedStartTime != nil {
                        #if DEBUG
                        print("[Monitoring] Environment returned to Normal after hysteresis period.")
                        #endif
                    }
                    // Fully returned to baseline
                    elevatedStartTime = nil
                    durationElevated = 0
                    lastAlertLevel = .normal
                }
            } else {
                lowerStateTimerStart = now
            }
        }
    }
    
    private func checkAlertEscalations(currentLevel: AlertLevel, soundLevel: Double, motionLevel: Double) {
        let requiredTime: TimeInterval
        switch currentLevel {
        case .approaching: requiredTime = approachingPersistenceSeconds
        case .high: requiredTime = highPersistenceSeconds
        case .overwhelming: requiredTime = overwhelmingPersistenceSeconds
        case .normal: requiredTime = 0
        }
        
        // Ensure it's been sustained long enough
        guard durationElevated >= requiredTime else { return }
        
        // If we escalated successfully
        if currentLevel > lastAlertLevel {
            #if DEBUG
            print("[Monitoring] Risk escalated to: \(currentLevel)")
            #endif
            
            // Check if we hit the overwhelming threshold
            if currentLevel == .overwhelming && lastAlertLevel != .overwhelming {
                overwhelmingEvents += 1
            }
            
            triggerNotification(for: currentLevel, soundLevel: soundLevel, motionLevel: motionLevel)
            lastAlertLevel = currentLevel
            lastNotificationTime = Date()
        } else if currentLevel == lastAlertLevel {
            // Checking Cooldown for repeating the SAME notification
            if let lastTime = lastNotificationTime {
                let elapsed = Date().timeIntervalSince(lastTime)
                if elapsed >= notificationCooldownSeconds {
                    #if DEBUG
                    print("[Monitoring] Cooldown expired (\(String(format: "%.1fs", elapsed))). Sending repeate notification for: \(currentLevel)")
                    #endif
                    
                    triggerNotification(for: currentLevel, soundLevel: soundLevel, motionLevel: motionLevel)
                    lastNotificationTime = Date()
                } else {
                    let rounded = Int(elapsed)
                    let previousRounded = Int(elapsed - 0.5)
                    if rounded != previousRounded && (Int(notificationCooldownSeconds) - rounded) % 2 == 0 {
                        #if DEBUG
                        print("[Monitoring] Risk = \(currentLevel). Notification suppressed: cooldown active")
                        print("[Monitoring] Cooldown remaining = \(String(format: "%.1f", notificationCooldownSeconds - elapsed))s")
                        #endif
                    }
                }
            }
        }
    }
    
    // MARK: - Notifications
    private func triggerNotification(for level: AlertLevel, soundLevel: Double, motionLevel: Double) {
        // Obey user settings
        switch level {
        case .approaching: guard earlyWarningEnabled else { return }
        case .high: guard highRiskAlertEnabled else { return }
        case .overwhelming: guard overwhelmingAlertEnabled else { return }
        default: return
        }
        
        alertsFired += 1
        
        let content = UNMutableNotificationContent()
        
        switch level {
        case .approaching:
            content.title = "Limen Early Warning"
            content.body = "Your environment is becoming more intense than your usual pattern."
            #if DEBUG
            print("[Monitoring] Notification sent: APPROACHING")
            #endif
        case .high:
            content.title = "Limen High Risk Alert"
            content.body = "Your environment has remained elevated for a while."
            #if DEBUG
            print("[Monitoring] Notification sent: HIGH")
            #endif
        case .overwhelming:
            content.title = "Limen Overwhelming Alert"
            content.body = "Your current environment is strongly elevated compared with your learned pattern."
            #if DEBUG
            print("[Monitoring] Notification sent: OVERWHELMING")
            #endif
        case .normal:
            return
        }
        
        content.sound = .default
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil) // Fire immediately
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error { print("Error firing notification: \(error)") }
        }
    }
    
    var timeRunningString: String {
        guard let start = monitoringStartTime else { return "00:00" }
        let diff = Int(Date().timeIntervalSince(start))
        let h = diff / 3600
        let m = (diff % 3600) / 60
        let s = diff % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }
}
