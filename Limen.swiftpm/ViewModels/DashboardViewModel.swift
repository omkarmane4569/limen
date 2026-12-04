import Foundation
import SwiftData
import AVFoundation

enum SaveState {
    case idle
    case saving
    case saved
}

@MainActor
@Observable
final class DashboardViewModel {
    let audioMonitor = AudioMonitor()
    let motionMonitor = MotionMonitor()
    let thresholdManager = ThresholdManager()
    let monitoringManager = MonitoringManager()
    
    var saveState: SaveState = .idle
    private var riskEvaluationTimer: Timer?
    
    init() {}
    
    func onAppear() {
        setupAudioSession()
        audioMonitor.startMonitoring()
        motionMonitor.startMonitoring()
        startRiskEvaluationLoop()
    }
    
    func onDisappear() {
        // If monitoring is active, keep sensors alive so background evaluation continues locally.
        if monitoringManager.state == .inactive {
            audioMonitor.stopMonitoring()
            motionMonitor.stopMonitoring()
            stopRiskEvaluationLoop()
        }
    }
    
    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            print("Failed to set up audio session: \(error.localizedDescription)")
        }
    }
    
    func updateLearningModel(with snapshots: [SensorySnapshot]) {
        thresholdManager.updateThresholds(from: snapshots)
    }
    
    private func startRiskEvaluationLoop() {
        // Avoid duplicate timers
        guard riskEvaluationTimer == nil else { return }
        
        riskEvaluationTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                
                let (audioAvg, audioPeak, _) = self.audioMonitor.getRollingStats()
                let (motionAvg, motionPeak, _) = self.motionMonitor.getRollingStats()
                
                self.thresholdManager.evaluateLiveRisk(
                    soundAvg: audioAvg, 
                    soundPeak: audioPeak, 
                    motionAvg: motionAvg, 
                    motionPeak: motionPeak
                )
                
                if self.monitoringManager.state == .active {
                    self.monitoringManager.evaluateContinuousRisk(
                        self.thresholdManager.currentState,
                        soundLevel: audioAvg,
                        motionLevel: motionAvg
                    )
                }
            }
        }
    }
    
    private func stopRiskEvaluationLoop() {
        riskEvaluationTimer?.invalidate()
        riskEvaluationTimer = nil
    }
    
    func recordOverwhelmedSnapshot(context: ModelContext) async {
        guard saveState == .idle else { return }
        
        saveState = .saving
        try? await Task.sleep(nanoseconds: 200_000_000)
        
        let (audioAvg, audioPeak, audioDuration) = audioMonitor.getRollingStats()
        let (motionAvg, motionPeak, _) = motionMonitor.getRollingStats()
        
        let newSnapshot = SensorySnapshot(
            timestamp: Date(),
            durationSeconds: max(0, audioDuration), 
            averageSoundLevel: audioAvg,
            peakSoundLevel: audioPeak,
            averageMovementLevel: motionAvg,
            peakMovementLevel: motionPeak
        )
        
        context.insert(newSnapshot)
        try? context.save()
        
        saveState = .saved
        
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if self.saveState == .saved {
                self.saveState = .idle
            }
        }
    }
    
    func deleteHistory(context: ModelContext, snapshots: [SensorySnapshot]) {
        for snapshot in snapshots {
            context.delete(snapshot)
        }
        try? context.save()
        updateLearningModel(with: [])
    }
    
    func deleteAllData(context: ModelContext, snapshots: [SensorySnapshot], profiles: [UserProfile]) {
        for snapshot in snapshots { context.delete(snapshot) }
        for profile in profiles { context.delete(profile) }
        try? context.save()
        updateLearningModel(with: [])
    }
    
    func generateCSV(from snapshots: [SensorySnapshot]) -> URL? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let dateStringForFile = dateFormatter.string(from: Date())
        let fileName = "Limen_History_\(dateStringForFile).csv"
        
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        var csvString = "Timestamp,DurationSeconds,AverageSoundLevel,PeakSoundLevel,AverageMovementLevel,PeakMovementLevel\n"
        
        for snap in snapshots.sorted(by: { $0.timestamp < $1.timestamp }) {
            let formatter = ISO8601DateFormatter()
            let dateString = formatter.string(from: snap.timestamp)
            
            let sAvg = snap.averageSoundLevel > 0 ? snap.averageSoundLevel : snap.soundLevel
            let sPeak = snap.peakSoundLevel > 0 ? snap.peakSoundLevel : snap.soundLevel
            let mAvg = snap.averageMovementLevel > 0 ? snap.averageMovementLevel : snap.movementLevel
            let mPeak = snap.peakMovementLevel > 0 ? snap.peakMovementLevel : snap.movementLevel
            
            let row = "\(dateString),\(String(format: "%.0f", snap.durationSeconds)),\(String(format: "%.2f", sAvg)),\(String(format: "%.2f", sPeak)),\(String(format: "%.2f", mAvg)),\(String(format: "%.2f", mPeak))\n"
            csvString.append(row)
        }
        
        do {
            try csvString.write(to: path, atomically: true, encoding: .utf8)
            return path
        } catch {
            return nil
        }
    }
}
