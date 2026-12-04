import Foundation
import AVFoundation

@MainActor
@Observable
final class AudioMonitor {
    /// The normalized relative sound intensity scale from 0 to 100.
    /// This is NOT a dB SPL value, but a non-linear scale representing perceptual activity.
    var currentSoundLevel: Double = 0.0
    var isRecording = false
    var isAuthorized = false
    
    // Kept for debugging/calibration
    var rawDBFS: Float = -160.0
    
    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?
    
    struct Measurement {
        let timestamp: Date
        let value: Double
    }
    private var history: [Measurement] = []
    
    init() {
        Task {
            await checkPermission()
        }
    }
    
    private func checkPermission() async {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            self.isAuthorized = true
        case .denied:
            self.isAuthorized = false
        case .undetermined:
            let granted = await AVAudioApplication.requestRecordPermission()
            self.isAuthorized = granted
        @unknown default:
            self.isAuthorized = false
        }
    }
    
    func startMonitoring() {
        Task {
            await checkPermission()
            
            guard isAuthorized else { return }
            guard !isRecording else { return }
            
            let url = URL(fileURLWithPath: "/dev/null")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatAppleLossless),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.min.rawValue
            ]
            
            do {
                audioRecorder = try AVAudioRecorder(url: url, settings: settings)
                audioRecorder?.isMeteringEnabled = true
                audioRecorder?.record()
                isRecording = true
                
                timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.updateSoundLevel()
                    }
                }
            } catch {
                print("Failed to start audio monitoring: \(error.localizedDescription)")
                isRecording = false
            }
        }
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
        audioRecorder?.stop()
        isRecording = false
        history.removeAll()
    }
    
    private func updateSoundLevel() {
        guard let recorder = audioRecorder, recorder.isRecording else { return }
        recorder.updateMeters()
        
        let db = recorder.averagePower(forChannel: 0)
        self.rawDBFS = db
        
        // Calibration curve:
        // We use a non-linear mapping so that low noise-floor environments
        // correspond to very low normalized percentages (15-30%), while allowing
        // loud peaks (0 dBFS) to successfully hit 100%.
        let minDb: Double = -65.0
        let maxDb: Double = 0.0
        
        // Clamp db to the workable range before math
        let clampedDb = min(max(Double(db), minDb), maxDb)
        
        // Exponential curve (power of 1.5) suppresses the bottom of the scale
        let fraction = (clampedDb - minDb) / (maxDb - minDb)
        let mapped = pow(fraction, 1.5) * 100.0
        let clampedNormalized = min(max(mapped, 0.0), 100.0)
        
        // Apply EMA smoothing to keep live UI stable but responsive
        self.currentSoundLevel = (self.currentSoundLevel * 0.8) + (clampedNormalized * 0.2)
        
        // Update history buffer
        let now = Date()
        history.append(Measurement(timestamp: now, value: self.currentSoundLevel))
        
        // Remove items older than 30 seconds
        let threshold = now.addingTimeInterval(-30.0)
        history.removeAll(where: { $0.timestamp < threshold })
    }
    
    func getRollingStats() -> (average: Double, peak: Double, duration: Double) {
        guard !history.isEmpty else {
            return (currentSoundLevel, currentSoundLevel, 0.0)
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
