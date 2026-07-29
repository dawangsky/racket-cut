import SwiftUI
import SwiftData
import AVFoundation

struct MarkerEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: EditProject

    @State private var playerModel: PlayerModel?
    @State private var newLabel: String = "第1局结束"
    @State private var isStartingAnalysis = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            if project.analysisStatus == .failed, let msg = project.lastErrorMessage {
                Text(msg)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(8)
                    .background(Color.red.opacity(0.85))
            }

            if let playerModel {
                VideoPlayerView(player: playerModel.player)
                    .frame(height: 240)
                    .background(Color.black)

                timeline(playerModel: playerModel)
            } else {
                ContentUnavailableView("无法打开视频", systemImage: "video.slash")
            }

            markerList

            Spacer(minLength: 0)
        }
        .navigationTitle("标注局界")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("开始分析") {
                    Task { await startAnalysis() }
                }
                .disabled(playerModel == nil || isStartingAnalysis || project.analysisStatus == .analyzing)
            }
        }
        .onAppear { setupPlayer() }
        .onDisappear {
            playerModel?.tearDown()
        }
        .alert("提示", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var markerList: some View {
        List {
            Section {
                Text("在时间轴上定位到「一局结束」等关键时刻，添加局界。不标注则整场视为一局。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }

            Section("局界") {
                if project.sortedMarkers.isEmpty {
                    Text("暂无局界")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(project.sortedMarkers, id: \.id) { marker in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(marker.label)
                                Text(TimeFormat.clockMs(marker.timeSeconds))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("定位") {
                                playerModel?.seek(to: marker.timeSeconds)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .onDelete(perform: deleteMarkers)
                }
            }

            if let playerModel {
                Section("在当前位置添加") {
                    TextField("标签", text: $newLabel)
                    Button {
                        addMarker(at: playerModel.currentSeconds)
                    } label: {
                        Label("添加局界 \(TimeFormat.clockMs(playerModel.currentSeconds))", systemImage: "flag.fill")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func timeline(playerModel: PlayerModel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(TimeFormat.clockMs(playerModel.currentSeconds))
                    .monospacedDigit()
                Spacer()
                Text(TimeFormat.clock(project.durationSeconds))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .font(.caption)
            .padding(.horizontal)

            Slider(
                value: Binding(
                    get: { playerModel.currentSeconds },
                    set: { playerModel.seek(to: $0) }
                ),
                in: 0...max(project.durationSeconds, 0.1)
            )
            .padding(.horizontal)

            // Marker dots
            GeometryReader { geo in
                let width = geo.size.width
                let duration = max(project.durationSeconds, 0.1)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 6)
                    ForEach(project.sortedMarkers, id: \.id) { marker in
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 12, height: 12)
                            .position(
                                x: CGFloat(marker.timeSeconds / duration) * width,
                                y: 8
                            )
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        let ratio = min(1, max(0, value.location.x / width))
                                        marker.timeSeconds = Double(ratio) * duration
                                        project.updatedAt = Date()
                                    }
                            )
                    }
                }
            }
            .frame(height: 16)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .padding(.top, 8)
        .background(Color(.systemBackground))
    }

    private func setupPlayer() {
        guard playerModel == nil else { return }
        guard let url = project.resolvedSourceURL() else {
            errorMessage = "找不到源视频文件"
            return
        }
        playerModel = PlayerModel(url: url)
    }

    private func addMarker(at time: Double) {
        let marker = GameMarker(timeSeconds: time, label: newLabel.isEmpty ? "局界" : newLabel)
        marker.project = project
        project.markers.append(marker)
        project.updatedAt = Date()
        // Suggest next label
        let count = project.markers.count
        newLabel = "第\(count + 1)局结束"
        try? modelContext.save()
    }

    private func deleteMarkers(at offsets: IndexSet) {
        let sorted = project.sortedMarkers
        for index in offsets {
            modelContext.delete(sorted[index])
        }
        project.updatedAt = Date()
        try? modelContext.save()
    }

    @MainActor
    private func startAnalysis() async {
        isStartingAnalysis = true
        defer { isStartingAnalysis = false }
        await AnalysisController.run(project: project, modelContext: modelContext)
        if project.analysisStatus == .failed {
            errorMessage = project.lastErrorMessage ?? "分析失败"
        }
    }
}
