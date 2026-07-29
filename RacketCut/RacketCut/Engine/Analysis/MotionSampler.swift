import Foundation
import AVFoundation

/// Thread-safe wrapper around motion sampling via AVAssetImageGenerator.
enum MotionSampler {
    static func analyze(
        asset: AVAsset,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> [MotionSample] {
        let duration = CMTimeBridge.seconds(try await asset.load(.duration))
        guard duration > 0 else {
            progress(1)
            return []
        }

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 160, height: 160)
        generator.requestedTimeToleranceBefore = CMTime(seconds: 0.05, preferredTimescale: 600)
        generator.requestedTimeToleranceAfter = CMTime(seconds: 0.05, preferredTimescale: 600)

        let interval = DetectionConfig.motionSampleInterval
        var timeSeconds: [Double] = []
        var t = 0.0
        while t < duration {
            timeSeconds.append(t)
            t += interval
        }
        if timeSeconds.isEmpty {
            progress(1)
            return []
        }

        var previousPixels: [UInt8]?
        var rawScores: [(Double, Float)] = []
        rawScores.reserveCapacity(timeSeconds.count)
        var maxDiff: Float = 0.0001

        for (index, second) in timeSeconds.enumerated() {
            let cmTime = CMTimeBridge.time(second)
            do {
                let (cgImage, _) = try await generator.image(at: cmTime)
                let pixels = grayscaleBytes(from: cgImage, width: 80, height: 45)
                if let prev = previousPixels, prev.count == pixels.count {
                    var sum: Float = 0
                    for i in 0..<pixels.count {
                        sum += Float(abs(Int(pixels[i]) - Int(prev[i])))
                    }
                    let mean = sum / Float(pixels.count) / 255.0
                    maxDiff = max(maxDiff, mean)
                    rawScores.append((second, mean))
                } else {
                    rawScores.append((second, 0))
                }
                previousPixels = pixels
            } catch {
                rawScores.append((second, 0))
            }
            progress(Double(index + 1) / Double(timeSeconds.count))
        }

        return rawScores.map { time, score in
            MotionSample(time: time, score: min(1, score / maxDiff))
        }
    }

    private static func grayscaleBytes(from image: CGImage, width: Int, height: Int) -> [UInt8] {
        let colorSpace = CGColorSpaceCreateDeviceGray()
        var bytes = [UInt8](repeating: 0, count: width * height)
        guard let ctx = CGContext(
            data: &bytes,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else {
            return bytes
        }
        ctx.interpolationQuality = .low
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return bytes
    }
}
