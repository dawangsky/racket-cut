import SwiftUI
import SwiftData
import AVFoundation

struct ClipEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: EditProject
    @Bindable var clip: RallyClip

    @State private var start: Double = 0
    @State private var end: Double = 1
    @State private var previewPlayer: AVPlayer?

    var body: some View {
        NavigationStack {
            Form {
                Section("预览") {
                    if let previewPlayer {
                        VideoPlayerView(player: previewPlayer)
                            .frame(height: 200)
                            .listRowInsets(EdgeInsets())
                    }
                }

                Section("边界微调") {
                    VStack(alignment: .leading) {
                        Text("入点 \(TimeFormat.clockMs(start))")
                        Slider(value: $start, in: 0...max(end - 0.2, 0.1))
                    }
                    VStack(alignment: .leading) {
                        Text("出点 \(TimeFormat.clockMs(end))")
                        Slider(value: $end, in: min(start + 0.2, project.durationSeconds)...project.durationSeconds)
                    }
                }

                Section {
                    Button("保存边界") {
                        clip.startSeconds = start
                        clip.endSeconds = end
                        project.updatedAt = Date()
                        try? modelContext.save()
                        reloadPreview()
                    }
                    Button("与下一分合并") {
                        mergeWithNext()
                    }
                    Button("删除此分", role: .destructive) {
                        modelContext.delete(clip)
                        project.updatedAt = Date()
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
            .navigationTitle("片段编辑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear {
                start = clip.startSeconds
                end = clip.endSeconds
                reloadPreview()
            }
            .onDisappear {
                previewPlayer?.pause()
            }
        }
    }

    private func reloadPreview() {
        guard let url = project.resolvedSourceURL() else { return }
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        let rangeStart = CMTimeBridge.time(start)
        player.seek(to: rangeStart)
        // Simple loop within range via boundary observer would be nicer; keep seek for MVP
        previewPlayer = player
        player.play()
    }

    private func mergeWithNext() {
        let sameGame = project.sortedRallies.filter { $0.gameIndex == clip.gameIndex }
        guard let idx = sameGame.firstIndex(where: { $0.id == clip.id }),
              idx + 1 < sameGame.count else { return }
        let next = sameGame[idx + 1]
        clip.endSeconds = max(clip.endSeconds, next.endSeconds)
        modelContext.delete(next)
        project.updatedAt = Date()
        try? modelContext.save()
        end = clip.endSeconds
        dismiss()
    }
}
