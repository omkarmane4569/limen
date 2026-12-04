import Foundation
import SwiftData

@Model
final class SensorySnapshot {
    var timestamp: Date
    
    // Legacy properties
    var soundLevel: Double = 0.0
    var movementLevel: Double = 0.0
    
    // New properties
    var durationSeconds: Double = 0.0
    var averageSoundLevel: Double = 0.0
    var peakSoundLevel: Double = 0.0
    var averageMovementLevel: Double = 0.0
    var peakMovementLevel: Double = 0.0
    
    init(
        timestamp: Date = Date(), 
        soundLevel: Double = 0.0, 
        movementLevel: Double = 0.0,
        durationSeconds: Double = 0.0,
        averageSoundLevel: Double = 0.0,
        peakSoundLevel: Double = 0.0,
        averageMovementLevel: Double = 0.0,
        peakMovementLevel: Double = 0.0
    ) {
        self.timestamp = timestamp
        self.soundLevel = soundLevel
        self.movementLevel = movementLevel
        self.durationSeconds = durationSeconds
        self.averageSoundLevel = averageSoundLevel
        self.peakSoundLevel = peakSoundLevel
        self.averageMovementLevel = averageMovementLevel
        self.peakMovementLevel = peakMovementLevel
    }
}
