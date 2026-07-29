import Foundation
import AVFoundation
import UniformTypeIdentifiers

enum VideoSourceStore {
    static var videosDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Videos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Import a picked video URL into the app sandbox and return relative path + duration.
    static func importVideo(from url: URL, projectId: UUID) async throws -> (relativePath: String, duration: Double, title: String) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }

        let ext = url.pathExtension.isEmpty ? "mov" : url.pathExtension
        let filename = "\(projectId.uuidString).\(ext)"
        let dest = videosDirectory.appendingPathComponent(filename)
        if FileManager.default.fileExists(atPath: dest.path) {
            try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: url, to: dest)

        let asset = AVURLAsset(url: dest)
        let duration = try await asset.load(.duration)
        let seconds = CMTimeBridge.seconds(duration)
        let title = url.deletingPathExtension().lastPathComponent
        return (filename, seconds, title)
    }

    static func resolveURL(relativePath: String?) -> URL? {
        guard let relativePath, !relativePath.isEmpty else { return nil }
        return videosDirectory.appendingPathComponent(relativePath)
    }

    static func bookmark(for url: URL) -> Data? {
        try? url.bookmarkData(
            options: .minimalBookmark,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    static func url(fromBookmark data: Data?) -> URL? {
        guard let data else { return nil }
        var stale = false
        return try? URL(
            resolvingBookmarkData: data,
            options: [],
            relativeTo: nil,
            bookmarkDataIsStale: &stale
        )
    }
}

extension EditProject {
    func resolvedSourceURL() -> URL? {
        if let path = sourceRelativePath, let url = VideoSourceStore.resolveURL(relativePath: path) {
            return url
        }
        return VideoSourceStore.url(fromBookmark: sourceBookmark)
    }
}
