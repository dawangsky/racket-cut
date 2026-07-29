import Foundation
import SwiftData

/// Holds analysis progress updates that can be applied on the main actor.
@MainActor
final class AnalysisProgressBox {
    var value: Double = 0
}

@MainActor
enum AnalysisController {
    static func run(project: EditProject, modelContext: ModelContext) async {
        guard let url = project.resolvedSourceURL() else {
            project.analysisStatus = .failed
            project.lastErrorMessage = AnalysisError.missingSource.localizedDescription
            return
        }

        project.analysisStatus = .analyzing
        project.analysisProgress = 0
        project.lastErrorMessage = nil
        project.updatedAt = Date()
        try? modelContext.save()

        for rally in project.rallies {
            modelContext.delete(rally)
        }
        project.rallies = []

        let ranges = project.gameRanges()
        let progressBox = AnalysisProgressBox()
        let projectRef = project

        let progressTask = Task { @MainActor in
            while !Task.isCancelled {
                projectRef.analysisProgress = progressBox.value
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }

        do {
            let detected = try await RallyDetector.detect(
                sourceURL: url,
                gameRanges: ranges
            ) { progress in
                Task { @MainActor in
                    progressBox.value = progress
                }
            }

            progressTask.cancel()
            project.analysisProgress = 1

            var pointCounters: [Int: Int] = [:]
            for item in detected {
                let next = (pointCounters[item.gameIndex] ?? 0) + 1
                pointCounters[item.gameIndex] = next
                let clip = RallyClip(
                    gameIndex: item.gameIndex,
                    pointIndex: next,
                    startSeconds: item.start,
                    endSeconds: item.end
                )
                clip.project = project
                project.rallies.append(clip)
            }

            project.analysisStatus = .ready
            project.updatedAt = Date()
            try modelContext.save()
        } catch {
            progressTask.cancel()
            project.analysisStatus = .failed
            project.lastErrorMessage = error.localizedDescription
            project.updatedAt = Date()
            try? modelContext.save()
        }
    }
}
