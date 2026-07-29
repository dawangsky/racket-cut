import Foundation
import SwiftData

enum AnalysisStatus: String, Codable, CaseIterable {
    case idle
    case analyzing
    case ready
    case failed
}

enum ExportStatus: String, Codable, CaseIterable {
    case idle
    case exporting
    case succeeded
    case failed
}

enum DraftViewMode: String, Codable, CaseIterable, Identifiable {
    case byPoint
    case byGame

    var id: String { rawValue }

    var title: String {
        switch self {
        case .byPoint: return "按分"
        case .byGame: return "按局"
        }
    }
}

enum ExportMode: String, Codable, CaseIterable, Identifiable {
    case eachPoint
    case eachGame
    case merged

    var id: String { rawValue }

    var title: String {
        switch self {
        case .eachPoint: return "按分导出（多个文件）"
        case .eachGame: return "按局导出（每局一个文件）"
        case .merged: return "合并成一条"
        }
    }

    var subtitle: String {
        switch self {
        case .eachPoint: return "每一分对打各导出一个视频"
        case .eachGame: return "每一局内对打拼接成一个视频"
        case .merged: return "所有对打按时间拼成一条精华片"
        }
    }
}

@Model
final class EditProject {
    var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date
    /// Security-scoped bookmark data for the source video, if available.
    var sourceBookmark: Data?
    /// Fallback absolute path inside app sandbox after copy.
    var sourceRelativePath: String?
    var durationSeconds: Double
    var analysisStatusRaw: String
    var exportStatusRaw: String
    var analysisProgress: Double
    var exportProgress: Double
    var lastErrorMessage: String?
    var draftViewModeRaw: String

    @Relationship(deleteRule: .cascade, inverse: \GameMarker.project)
    var markers: [GameMarker]

    @Relationship(deleteRule: .cascade, inverse: \RallyClip.project)
    var rallies: [RallyClip]

    init(
        id: UUID = UUID(),
        title: String,
        durationSeconds: Double,
        sourceBookmark: Data? = nil,
        sourceRelativePath: String? = nil
    ) {
        self.id = id
        self.title = title
        self.createdAt = Date()
        self.updatedAt = Date()
        self.sourceBookmark = sourceBookmark
        self.sourceRelativePath = sourceRelativePath
        self.durationSeconds = durationSeconds
        self.analysisStatusRaw = AnalysisStatus.idle.rawValue
        self.exportStatusRaw = ExportStatus.idle.rawValue
        self.analysisProgress = 0
        self.exportProgress = 0
        self.lastErrorMessage = nil
        self.draftViewModeRaw = DraftViewMode.byPoint.rawValue
        self.markers = []
        self.rallies = []
    }

    var analysisStatus: AnalysisStatus {
        get { AnalysisStatus(rawValue: analysisStatusRaw) ?? .idle }
        set { analysisStatusRaw = newValue.rawValue }
    }

    var exportStatus: ExportStatus {
        get { ExportStatus(rawValue: exportStatusRaw) ?? .idle }
        set { exportStatusRaw = newValue.rawValue }
    }

    var draftViewMode: DraftViewMode {
        get { DraftViewMode(rawValue: draftViewModeRaw) ?? .byPoint }
        set { draftViewModeRaw = newValue.rawValue }
    }

    var sortedMarkers: [GameMarker] {
        markers.sorted { $0.timeSeconds < $1.timeSeconds }
    }

    var sortedRallies: [RallyClip] {
        rallies.sorted {
            if $0.gameIndex == $1.gameIndex {
                return $0.startSeconds < $1.startSeconds
            }
            return $0.gameIndex < $1.gameIndex
        }
    }

    /// Game time ranges derived from markers. Markers are treated as end boundaries of games.
    func gameRanges() -> [(gameIndex: Int, start: Double, end: Double)] {
        let ends = sortedMarkers.map(\.timeSeconds).filter { $0 > 0 && $0 < durationSeconds }
        var boundaries = [0.0] + ends + [durationSeconds]
        // unique sorted
        boundaries = Array(Set(boundaries)).sorted()
        var ranges: [(Int, Double, Double)] = []
        for i in 0..<(boundaries.count - 1) {
            let start = boundaries[i]
            let end = boundaries[i + 1]
            if end - start > 0.05 {
                ranges.append((i, start, end))
            }
        }
        if ranges.isEmpty {
            ranges = [(0, 0, durationSeconds)]
        }
        return ranges
    }
}

@Model
final class GameMarker {
    var id: UUID
    var timeSeconds: Double
    var label: String
    var project: EditProject?

    init(timeSeconds: Double, label: String) {
        self.id = UUID()
        self.timeSeconds = timeSeconds
        self.label = label
    }
}

@Model
final class RallyClip {
    var id: UUID
    var gameIndex: Int
    var pointIndex: Int
    var startSeconds: Double
    var endSeconds: Double
    var isIncluded: Bool
    var project: EditProject?

    init(gameIndex: Int, pointIndex: Int, startSeconds: Double, endSeconds: Double) {
        self.id = UUID()
        self.gameIndex = gameIndex
        self.pointIndex = pointIndex
        self.startSeconds = startSeconds
        self.endSeconds = endSeconds
        self.isIncluded = true
    }

    var durationSeconds: Double {
        max(0, endSeconds - startSeconds)
    }
}
