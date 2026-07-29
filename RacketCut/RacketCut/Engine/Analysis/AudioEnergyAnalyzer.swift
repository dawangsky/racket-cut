import Foundation
import AVFoundation
import Accelerate

struct AudioEnergySample: Sendable {
    let time: Double
    let rms: Float
}

enum AudioEnergyAnalyzer {
    static func analyze(
        asset: AVAsset,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> [AudioEnergySample] {
        guard let track = try await asset.loadTracks(withMediaType: .audio).first else {
            progress(1)
            return []
        }

        let reader = try AVAssetReader(asset: asset)
        let outputSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVLinearPCMIsFloatKey: true,
            AVLinearPCMBitDepthKey: 32,
            AVLinearPCMIsNonInterleaved: false,
            AVLinearPCMIsBigEndianKey: false,
            AVSampleRateKey: 16_000,
            AVNumberOfChannelsKey: 1
        ]
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: outputSettings)
        output.alwaysCopiesSampleData = false
        reader.add(output)
        guard reader.startReading() else {
            throw AnalysisError.readerFailed(reader.error?.localizedDescription ?? "无法读取音轨")
        }

        let window = DetectionConfig.audioWindowSeconds
        let hop = DetectionConfig.audioHopSeconds
        let sampleRate = 16_000.0
        let windowSamples = max(1, Int(window * sampleRate))
        let hopSamples = max(1, Int(hop * sampleRate))

        var monoBuffer: [Float] = []
        monoBuffer.reserveCapacity(16_000 * 30)
        var samples: [AudioEnergySample] = []

        let duration = CMTimeBridge.seconds(try await asset.load(.duration))

        while reader.status == .reading {
            guard let sampleBuffer = output.copyNextSampleBuffer() else { break }
            guard let block = CMSampleBufferGetDataBuffer(sampleBuffer) else { continue }
            let length = CMBlockBufferGetDataLength(block)
            var data = Data(count: length)
            data.withUnsafeMutableBytes { raw in
                if let base = raw.baseAddress {
                    CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: length, destination: base)
                }
            }

            let floatCount = length / MemoryLayout<Float>.size
            data.withUnsafeBytes { raw in
                let floats = raw.bindMemory(to: Float.self)
                for i in 0..<floatCount {
                    monoBuffer.append(floats[i])
                }
            }

            var offset = 0
            while offset + windowSamples <= monoBuffer.count {
                let slice = Array(monoBuffer[offset..<(offset + windowSamples)])
                let rms = Self.rms(of: slice)
                let time = Double(samples.count) * hop
                samples.append(AudioEnergySample(time: time, rms: rms))
                offset += hopSamples
                if duration > 0, samples.count % 50 == 0 {
                    progress(min(0.85, time / duration))
                }
            }
            if offset > 0 {
                monoBuffer.removeFirst(offset)
            }
        }

        if reader.status == .failed {
            throw AnalysisError.readerFailed(reader.error?.localizedDescription ?? "音轨读取失败")
        }

        progress(0.9)
        return samples
    }

    private static func rms(of samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        var meanSquare: Float = 0
        vDSP_measqv(samples, 1, &meanSquare, vDSP_Length(samples.count))
        return sqrtf(meanSquare)
    }
}
