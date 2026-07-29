import SwiftUI
import SwiftData
import PhotosUI
import AVFoundation
import UniformTypeIdentifiers

struct ProjectListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \EditProject.updatedAt, order: .reverse) private var projects: [EditProject]

    @State private var pickerItem: PhotosPickerItem?
    @State private var isImporting = false
    @State private var importError: String?

    var body: some View {
        NavigationStack {
            Group {
                if projects.isEmpty {
                    ContentUnavailableView(
                        "还没有剪辑项目",
                        systemImage: "sportscourt",
                        description: Text("从相册导入球馆长视频，标注局界后自动去掉捡球空档。")
                    )
                } else {
                    List {
                        ForEach(projects, id: \.id) { project in
                            NavigationLink(value: project.id) {
                                ProjectRowView(project: project)
                            }
                        }
                        .onDelete(perform: deleteProjects)
                    }
                }
            }
            .navigationTitle("RacketCut")
            .navigationDestination(for: UUID.self) { projectId in
                if let project = projects.first(where: { $0.id == projectId }) {
                    ProjectFlowView(project: project)
                } else {
                    ContentUnavailableView("项目不存在", systemImage: "questionmark.folder")
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    PhotosPicker(
                        selection: $pickerItem,
                        matching: .videos,
                        photoLibrary: .shared()
                    ) {
                        if isImporting {
                            ProgressView()
                        } else {
                            Label("导入视频", systemImage: "plus")
                        }
                    }
                    .disabled(isImporting)
                }
            }
            .onChange(of: pickerItem) { _, newItem in
                guard let newItem else { return }
                Task { await importVideo(from: newItem) }
            }
            .alert("导入失败", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(importError ?? "")
            }
        }
    }

    private func deleteProjects(at offsets: IndexSet) {
        for index in offsets {
            let project = projects[index]
            if let path = project.sourceRelativePath,
               let url = VideoSourceStore.resolveURL(relativePath: path) {
                try? FileManager.default.removeItem(at: url)
            }
            modelContext.delete(project)
        }
    }

    @MainActor
    private func importVideo(from item: PhotosPickerItem) async {
        isImporting = true
        defer {
            isImporting = false
            pickerItem = nil
        }
        do {
            guard let movie = try await item.loadTransferable(type: VideoFileTransferable.self) else {
                importError = "无法读取所选视频"
                return
            }
            let projectId = UUID()
            let imported = try await VideoSourceStore.importVideo(from: movie.url, projectId: projectId)
            let project = EditProject(
                id: projectId,
                title: imported.title,
                durationSeconds: imported.duration,
                sourceRelativePath: imported.relativePath
            )
            modelContext.insert(project)
            try modelContext.save()
        } catch {
            importError = error.localizedDescription
        }
    }
}

struct ProjectRowView: View {
    let project: EditProject

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(project.title)
                .font(.headline)
            HStack {
                Text(TimeFormat.clock(project.durationSeconds))
                Text("·")
                Text(statusText)
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if project.analysisStatus == .analyzing {
                ProgressView(value: project.analysisProgress)
            } else if project.exportStatus == .exporting {
                ProgressView(value: project.exportProgress)
            }
        }
        .padding(.vertical, 4)
    }

    private var statusText: String {
        if project.analysisStatus == .analyzing { return "分析中…" }
        if project.exportStatus == .exporting { return "导出中…" }
        if project.analysisStatus == .failed { return "分析失败" }
        if project.analysisStatus == .ready {
            return "\(project.rallies.count) 个片段"
        }
        return "待标注 / 分析"
    }
}

struct VideoFileTransferable: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { video in
            SentTransferredFile(video.url)
        } importing: { received in
            VideoFileTransferable(url: received.file)
        }
    }
}
