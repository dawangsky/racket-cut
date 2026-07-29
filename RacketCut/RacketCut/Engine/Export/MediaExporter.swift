import Foundation
import AVFoundation
import Photos

enum ExportError: LocalizedError {
    case missingSource
    case noClips
    case compositionFailed(String)
    case photoAccessDenied
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingSource: return "找不到源视频"
        case .noClips: return "没有可导出的片段"
        case .compositionFailed(let m): return "合成失败：\(m)"
        case .photoAccessDenied: return "没有相册写入权限，请在设置中开启"
        case .saveFailed(let m): return "保存失败：\(m)"
        }
    }
}

struct ExportJob {
    let mode: ExportMode
    let clips: [(start: Double, end: Double, label: String)]
}

enum MediaExporter {
    static func buildJobs(
        mode: ExportMode,
        project: EditProject
    ) -> [ExportJob] {
        let included = project.sortedRallies.filter(\.isIncluded)
        guard !included.isEmpty else { return [] }

        switch mode {
        case .eachPoint:
            return included.map { clip in
                ExportJob(
                    mode: mode,
                    clips: [(
                        clip.startSeconds,
                        clip.endSeconds,
                        "第\(clip.gameIndex + 1)局-第\(clip.pointIndex)分"
                    )]
                )
            }
        case .eachGame:
            let grouped = Dictionary(grouping: included, by: \.gameIndex)
            return grouped.keys.sorted().compactMap { gameIndex in
                guard let list = grouped[gameIndex]?.sorted(by: { $0.startSeconds < $1.startSeconds }) else {
                    return nil
                }
                return ExportJob(
                    mode: mode,
                    clips: list.map {
                        ($0.startSeconds, $0.endSeconds, "第\(gameIndex + 1)局")
                    }
                )
            }
        case .merged:
            return [
                ExportJob(
                    mode: mode,
                    clips: included.map {
                        ($0.startSeconds, $0.endSeconds, "精华合并")
                    }
                )
            ]
        }
    }

    static func export(
        sourceURL: URL,
        job: ExportJob,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> URL {
        let asset = AVURLAsset(url: sourceURL)
        let composition = AVMutableComposition()
        guard
            let videoTrack = try await asset.loadTracks(withMediaType: .video).first,
            let compVideo = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
        else {
            throw ExportError.compositionFailed("无视频轨道")
        }

        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        let compAudio = audioTracks.isEmpty
            ? nil
            : composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )

        var cursor = CMTime.zero
        for clip in job.clips {
            let start = CMTimeBridge.time(clip.start)
            let duration = CMTimeBridge.time(max(0.01, clip.end - clip.start))
            let range = CMTimeRange(start: start, duration: duration)
            try compVideo.insertTimeRange(range, of: videoTrack, at: cursor)
            if let srcAudio = audioTracks.first, let compAudio {
                try compAudio.insertTimeRange(range, of: srcAudio, at: cursor)
            }
            cursor = CMTimeAdd(cursor, duration)
        }

        if let preferred = try? await videoTrack.load(.preferredTransform) {
            compVideo.preferredTransform = preferred
        }

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("racketcut-\(UUID().uuidString).mp4")
        if FileManager.default.fileExists(atPath: outURL.path) {
            try? FileManager.default.removeItem(at: outURL)
        }

        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetPassthrough
        ) ?? AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetHighestQuality
        ) else {
            throw ExportError.compositionFailed("无法创建导出会话")
        }

        // Passthrough may fail for discontinuous edits; fall back handled below
        do {
            try await runExport(session: exportSession, to: outURL, progress: progress)
            return outURL
        } catch {
            if FileManager.default.fileExists(atPath: outURL.path) {
                try? FileManager.default.removeItem(at: outURL)
            }
            guard let fallback = AVAssetExportSession(
                asset: composition,
                presetName: AVAssetExportPresetHighestQuality
            ) else {
                throw ExportError.compositionFailed(error.localizedDescription)
            }
            try await runExport(session: fallback, to: outURL, progress: progress)
            return outURL
        }
    }

    private static func runExport(
        session: AVAssetExportSession,
        to url: URL,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        session.outputURL = url
        session.outputFileType = .mp4
        session.shouldOptimizeForNetworkUse = false

        let timer = Task {
            while !Task.isCancelled {
                progress(Double(session.progress))
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
        defer { timer.cancel() }

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            session.exportAsynchronously {
                continuation.resume()
            }
        }
        switch session.status {
        case .completed:
            progress(1)
        case .failed, .cancelled:
            throw ExportError.compositionFailed(session.error?.localizedDescription ?? "导出未完成")
        default:
            throw ExportError.compositionFailed("导出状态异常")
        }
    }

    static func saveToPhotoLibrary(fileURL: URL) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw ExportError.photoAccessDenied
        }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: fileURL)
        }
    }
}
