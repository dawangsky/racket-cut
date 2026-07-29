import Foundation

/// Tunable constants for rally / dead-time detection.
/// Adjust with real gym footage; keep defaults conservative to avoid cutting serves.
enum DetectionConfig {
    /// Audio analysis window size in seconds.
    static let audioWindowSeconds: Double = 0.04
    /// Hop between windows.
    static let audioHopSeconds: Double = 0.02
    /// Percentile of RMS used as adaptive noise floor baseline (0–1).
    static let noiseFloorPercentile: Double = 0.35
    /// Active if RMS > noiseFloor * this multiplier (or absolute floor).
    static let activeRatioOverNoise: Double = 2.8
    /// Absolute minimum RMS to count as active (avoids all-silence false positives).
    static let minActiveRMS: Float = 0.01
    /// Merge gaps shorter than this into the same rally (seconds).
    static let maxIntraRallyGap: Double = 1.2
    /// Idle longer than this ends a rally (seconds).
    static let deadGapSeconds: Double = 3.0
    /// Padding before/after detected active region (seconds).
    static let rallyPadding: Double = 0.45
    /// Minimum rally length to keep (seconds).
    static let minRallyDuration: Double = 0.8
    /// Sample video frames every N seconds for motion assist.
    static let motionSampleInterval: Double = 0.5
    /// Motion score weight blended into activity (0 = audio only).
    static let motionWeight: Double = 0.25
    /// Motion above this (normalized 0–1) boosts activity.
    static let motionActiveThreshold: Double = 0.12
}
