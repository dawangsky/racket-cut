import Foundation
import AVFoundation

enum AnalysisError: LocalizedError {
    case missingSource
    case readerFailed(String)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .missingSource: return "找不到源视频文件"
        case .readerFailed(let msg): return "分析失败：\(msg)"
        case .cancelled: return "分析已取消"
        }
    }
}

struct DetectedRally: Sendable {
    let gameIndex: Int
    let start: Double
    let end: Double
}

enum RallyDetector {
    static func detect(
        sourceURL: URL,
        gameRanges: [(gameIndex: Int, start: Double, end: Double)],
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> [DetectedRally] {
        let asset = AVURLAsset(url: sourceURL)

        progress(0.02)
        let audio = try await AudioEnergyAnalyzer.analyze(asset: asset) { p in
            progress(0.02 + p * 0.55)
        }

        progress(0.58)
        let motion = try await MotionSampler.analyze(asset: asset) { p in
            progress(0.58 + p * 0.25)
        }

        progress(0.85)
        let activity = buildActivityTimeline(audio: audio, motion: motion)
        var rallies: [DetectedRally] = []

        for range in gameRanges {
            let segment = detectInRange(
                activity: activity,
                rangeStart: range.start,
                rangeEnd: range.end
            )
            for (idx, seg) in segment.enumerated() {
                _ = idx
                rallies.append(DetectedRally(gameIndex: range.gameIndex, start: seg.start, end: seg.end))
            }
        }

        progress(1)
        return rallies.sorted {
            if $0.gameIndex == $1.gameIndex { return $0.start < $1.start }
            return $0.gameIndex < $1.gameIndex
        }
    }

    private struct ActivityPoint {
        let time: Double
        let active: Bool
    }

    private static func buildActivityTimeline(
        audio: [AudioEnergySample],
        motion: [MotionSample]
    ) -> [ActivityPoint] {
        guard !audio.isEmpty else { return [] }

        let sortedRMS = audio.map(\.rms).sorted()
        let idx = min(sortedRMS.count - 1, Int(Double(sortedRMS.count) * DetectionConfig.noiseFloorPercentile))
        let noise = max(sortedRMS[idx], 0.0001)
        let threshold = max(DetectionConfig.minActiveRMS, noise * Float(DetectionConfig.activeRatioOverNoise))

        return audio.map { sample in
            let motionScore = interpolatedMotion(at: sample.time, motion: motion)
            let audioActive = sample.rms >= threshold
            let motionActive = motionScore >= Float(DetectionConfig.motionActiveThreshold)
            let blended: Bool
            if DetectionConfig.motionWeight <= 0 {
                blended = audioActive
            } else if audioActive {
                blended = true
            } else {
                // Require stronger motion if audio is quiet (talking vs playing)
                blended = motionActive && motionScore > Float(DetectionConfig.motionActiveThreshold) * 1.4
            }
            return ActivityPoint(time: sample.time, active: blended)
        }
    }

    private static func interpolatedMotion(at time: Double, motion: [MotionSample]) -> Float {
        guard let last = motion.last else { return 0 }
        if time <= motion[0].time { return motion[0].score }
        if time >= last.time { return last.score }
        for i in 1..<motion.count {
            let a = motion[i - 1]
            let b = motion[i]
            if time <= b.time {
                let t = (time - a.time) / max(0.0001, b.time - a.time)
                return a.score + Float(t) * (b.score - a.score)
            }
        }
        return 0
    }

    private static func detectInRange(
        activity: [ActivityPoint],
        rangeStart: Double,
        rangeEnd: Double
    ) -> [(start: Double, end: Double)] {
        let points = activity.filter { $0.time >= rangeStart && $0.time <= rangeEnd }
        guard !points.isEmpty else { return [] }

        var rawSegments: [(Double, Double)] = []
        var currentStart: Double?
        var lastActiveTime: Double?

        for p in points {
            if p.active {
                if currentStart == nil {
                    currentStart = p.time
                }
                lastActiveTime = p.time
            } else if let start = currentStart, let last = lastActiveTime {
                let gap = p.time - last
                if gap >= DetectionConfig.deadGapSeconds {
                    rawSegments.append((start, last))
                    currentStart = nil
                    lastActiveTime = nil
                }
                // else keep open — short gap inside rally
            }
        }
        if let start = currentStart, let last = lastActiveTime {
            rawSegments.append((start, last))
        }

        // Merge segments separated by small gaps
        var merged: [(Double, Double)] = []
        for seg in rawSegments {
            if let last = merged.last, seg.0 - last.1 <= DetectionConfig.maxIntraRallyGap {
                merged[merged.count - 1] = (last.0, max(last.1, seg.1))
            } else {
                merged.append(seg)
            }
        }

        let pad = DetectionConfig.rallyPadding
        return merged.compactMap { start, end in
            let s = max(rangeStart, start - pad)
            let e = min(rangeEnd, end + pad)
            guard e - s >= DetectionConfig.minRallyDuration else { return nil }
            return (s, e)
        }
    }
}
