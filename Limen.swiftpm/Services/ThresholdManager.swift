import Foundation
import SwiftData

/// The overarching condition state of the user's environment relative to their personal baseline.
/// These represent product-level UI states, not medical diagnoses.
enum ThresholdState: String, CustomStringConvertible {
    case normal = "Normal"
    case approaching = "Approaching Threshold"
    case high = "High Risk"
    case overwhelming = "Overwhelming"
    
    var description: String { self.rawValue }
}

/// The product-level learning state of the baseline algorithm based on sample size and IQR spread.
/// This reflects application status, not a mathematically proven confidence interval.
enum LearningStatus: String, CustomStringConvertible {
    case insufficient = "Needs more data"
    case early = "Early estimate"
    case developing = "Developing profile"
    case established = "Established profile"
    
    var description: String { self.rawValue }
}

@MainActor
@Observable
final class ThresholdManager {
    
    // Learning status
    var learningStatus: LearningStatus = .insufficient
    var hasSufficientData: Bool = false
    
    // Learned Thresholds (Sustained baselines)
    var learnedSoundAvgThreshold: Double?
    var learnedSoundPeakThreshold: Double?
    var learnedMotionAvgThreshold: Double?
    var learnedMotionPeakThreshold: Double?
    
    // Live Risk Outputs
    var currentSoundRisk: Double = 0.0
    var currentMotionRisk: Double = 0.0
    var rawCombinedRisk: Double = 0.0
    
    // 0...1 user-facing risk metric
    var normalizedCombinedRisk: Double = 0.0
    var currentState: ThresholdState = .normal
    
    init() {}
    
    /// Updates the statistical model based on the entire historical dataset.
    func updateThresholds(from snapshots: [SensorySnapshot]) {
        let count = snapshots.count
        
        // Edge Case: No snapshots
        guard count > 0 else {
            learningStatus = .insufficient
            hasSufficientData = false
            learnedSoundAvgThreshold = nil
            learnedSoundPeakThreshold = nil
            learnedMotionAvgThreshold = nil
            learnedMotionPeakThreshold = nil
            return
        }
        
        // Ensure minimum 3 snapshots before we claim to have 'sufficient data' for baseline warnings.
        hasSufficientData = count >= 3
        
        // Map data, handling legacy snapshots safely
        let soundAvgs = snapshots.map { $0.averageSoundLevel > 0 ? $0.averageSoundLevel : $0.soundLevel }
        let soundPeaks = snapshots.map { $0.peakSoundLevel > 0 ? $0.peakSoundLevel : $0.soundLevel }
        let motionAvgs = snapshots.map { $0.averageMovementLevel > 0 ? $0.averageMovementLevel : $0.movementLevel }
        let motionPeaks = snapshots.map { $0.peakMovementLevel > 0 ? $0.peakMovementLevel : $0.movementLevel }
        
        // Mathematical Method: 75th Percentile
        // We use the 75th percentile as a robust upper-distribution estimator of the levels 
        // observed during self-reported overwhelm events. It provides a stable boundary that isn't 
        // artificially dragged down by instances where a particular dimension happened to be exceptionally low,
        // and resists being distorted by a single extreme absolute maximum outlier.
        let targetPercentile = 0.75
        
        // Calculate thresholds, imposing a minimum computational floor (10.0).
        // This is solely to prevent division by zero or highly unstable ratios if a dimension 
        // consistently sits near 0.0; it is not meant to represent a true sensory threshold.
        self.learnedSoundAvgThreshold = max(calculatePercentile(array: soundAvgs, percentile: targetPercentile), 10.0)
        self.learnedSoundPeakThreshold = max(calculatePercentile(array: soundPeaks, percentile: targetPercentile), 10.0)
        self.learnedMotionAvgThreshold = max(calculatePercentile(array: motionAvgs, percentile: targetPercentile), 10.0)
        self.learnedMotionPeakThreshold = max(calculatePercentile(array: motionPeaks, percentile: targetPercentile), 10.0)
        
        // Evaluate learning state logically based on sample size and variance (IQR spread).
        learningStatus = evaluateLearningStatus(count: count, array1: soundAvgs, array2: motionAvgs)
    }
    
    /// Evaluates the product learning status using sample size and Interquartile Range.
    private func evaluateLearningStatus(count: Int, array1: [Double], array2: [Double]) -> LearningStatus {
        if count < 3 {
             return .insufficient
        }
        if count < 10 {
             return .early
        }
        
        // Check structural stability using IQR. If the IQR is high, the model is still developing.
        let soundIQR = calculatePercentile(array: array1, percentile: 0.75) - calculatePercentile(array: array1, percentile: 0.25)
        let motionIQR = calculatePercentile(array: array2, percentile: 0.75) - calculatePercentile(array: array2, percentile: 0.25)
        
        if soundIQR > 40.0 || motionIQR > 40.0 {
            return .developing
        } else if count >= 20 {
            return .established
        }
        
        return .developing
    }
    
    /// Calculates the live risk independently using proximity ratios and peak compounding.
    func evaluateLiveRisk(
        soundAvg: Double, soundPeak: Double,
        motionAvg: Double, motionPeak: Double
    ) {
        guard let sAvgT = learnedSoundAvgThreshold,
              let sPeakT = learnedSoundPeakThreshold,
              let mAvgT = learnedMotionAvgThreshold,
              let mPeakT = learnedMotionPeakThreshold,
              hasSufficientData else {
            currentSoundRisk = 0
            currentMotionRisk = 0
            rawCombinedRisk = 0
            normalizedCombinedRisk = 0
            currentState = .normal
            return
        }
        
        // 1. Independent Sustained Risk (Primary)
        // Ratio of current rolling average environment vs the established baseline.
        // Clamped at 0.0 to 1.5 to allow for identifying over-threshold states internally.
        let baseSoundRisk = clamp(soundAvg / sAvgT, min: 0.0, max: 1.5)
        let baseMotionRisk = clamp(motionAvg / mAvgT, min: 0.0, max: 1.5)
        
        // 2. Secondary Peak Contribution
        // Peaks elevate risk safely without redefining the sustained baseline math.
        let peakSoundRatio = clamp(soundPeak / sPeakT, min: 0.0, max: 1.5)
        let peakMotionRatio = clamp(motionPeak / mPeakT, min: 0.0, max: 1.5)
        
        let finalSoundRisk = clamp(baseSoundRisk + (peakSoundRatio * 0.15), min: 0.0, max: 1.5)
        let finalMotionRisk = clamp(baseMotionRisk + (peakMotionRatio * 0.15), min: 0.0, max: 1.5)
        
        currentSoundRisk = finalSoundRisk
        currentMotionRisk = finalMotionRisk
        
        // 3. Combined Compounding Risk
        // Retains the dominant stressor and adds a modest penalty if BOTH stressors elevate simultaneously.
        let primaryStress = max(finalSoundRisk, finalMotionRisk)
        let secondaryStress = min(finalSoundRisk, finalMotionRisk)
        
        self.rawCombinedRisk = clamp(primaryStress + (0.15 * secondaryStress), min: 0.0, max: 2.0)
        
        // Final user-facing normalized risk mapped strictly between [0.0 ... 1.0]
        self.normalizedCombinedRisk = min(self.rawCombinedRisk, 1.0)
        
        // 4. State Classification Boundaries (Product/UI definitions)
        if normalizedCombinedRisk >= 1.0 {
            currentState = .overwhelming
        } else if normalizedCombinedRisk >= 0.75 {
            currentState = .high
        } else if normalizedCombinedRisk >= 0.50 {
            currentState = .approaching
        } else {
            currentState = .normal
        }
    }
    
    // Pure function for standard linear interpolation percentile calculation.
    private func calculatePercentile(array: [Double], percentile: Double) -> Double {
        guard !array.isEmpty else { return 0.0 }
        let sorted = array.sorted()
        if array.count == 1 { return sorted[0] }
        
        let index = Double(sorted.count - 1) * percentile
        let lower = Int(floor(index))
        let upper = Int(ceil(index))
        let weight = index - Double(lower)
        
        if lower == upper {
            return sorted[lower]
        }
        
        return sorted[lower] * (1.0 - weight) + sorted[upper] * weight
    }
    
    private func clamp(_ value: Double, min minVal: Double, max maxVal: Double) -> Double {
        return Swift.min(Swift.max(value, minVal), maxVal)
    }
}
