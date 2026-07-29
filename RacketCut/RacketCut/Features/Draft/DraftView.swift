import SwiftUI
import SwiftData
import AVKit

struct DraftView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: EditProject

    @State private var selectedClip: RallyClip?
    @State private var showExport = false

    var body: some View {
        VStack(spacing: 0) {
            Picker("视图", selection: $project.draftViewModeRaw) {
                ForEach(DraftViewMode.allCases) { mode in
                    Text(mode.title).tag(mode.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            if project.sortedRallies.isEmpty {
                ContentUnavailableView(
                    "没有检出对打片段",
                    systemImage: "scissors",
                    description: Text("可以返回重新标注局界并再次分析，或检查录像是否有击球声。")
                )
            } else {
                List {
                    switch project.draftViewMode {
                    case .byPoint:
                        ForEach(project.sortedRallies, id: \.id) { clip in
                            clipRow(clip)
                        }
                    case .byGame:
                        ForEach(gameSections, id: \.gameIndex) { section in
                            Section("第\(section.gameIndex + 1)局（\(section.clips.count) 分）") {
                                ForEach(section.clips, id: \.id) { clip in
                                    clipRow(clip)
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("草稿")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu("更多") {
                    Button("重新标注局界") {
                        project.analysisStatus = .idle
                        project.updatedAt = Date()
                    }
                    Button("重新分析") {
                        Task {
                            await AnalysisController.run(project: project, modelContext: modelContext)
                        }
                    }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("导出") { showExport = true }
                    .disabled(project.sortedRallies.filter(\.isIncluded).isEmpty)
            }
        }
        .sheet(isPresented: Binding(
            get: { selectedClip != nil },
            set: { if !$0 { selectedClip = nil } }
        )) {
            if let selectedClip {
                ClipEditorSheet(project: project, clip: selectedClip)
            }
        }
        .sheet(isPresented: $showExport) {
            ExportView(project: project)
        }
    }

    private var gameSections: [(gameIndex: Int, clips: [RallyClip])] {
        let grouped = Dictionary(grouping: project.sortedRallies, by: \.gameIndex)
        return grouped.keys.sorted().map { idx in
            (idx, grouped[idx]?.sorted(by: { $0.startSeconds < $1.startSeconds }) ?? [])
        }
    }

    private func clipRow(_ clip: RallyClip) -> some View {
        Button {
            selectedClip = clip
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("第\(clip.gameIndex + 1)局 · 第\(clip.pointIndex)分")
                        .foregroundStyle(.primary)
                    Text("\(TimeFormat.clockMs(clip.startSeconds)) – \(TimeFormat.clockMs(clip.endSeconds))（\(String(format: "%.1f", clip.durationSeconds))s）")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { clip.isIncluded },
                    set: {
                        clip.isIncluded = $0
                        project.updatedAt = Date()
                    }
                ))
                .labelsHidden()
            }
        }
    }
}
