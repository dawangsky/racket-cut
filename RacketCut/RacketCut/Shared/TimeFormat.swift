import Foundation
import AVFoundation

enum TimeFormat {
    static func clock(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    static func clockMs(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        let ms = Int((seconds - floor(seconds)) * 100)
        return String(format: "%02d:%02d.%02d", mins, secs, ms)
    }
}

enum CMTimeBridge {
    static func seconds(_ time: CMTime) -> Double {
        guard time.isNumeric else { return 0 }
        return time.seconds
    }

    static func time(_ seconds: Double, timescale: CMTimeScale = 600) -> CMTime {
        CMTime(seconds: max(0, seconds), preferredTimescale: timescale)
    }
}
