import SwiftUI
import SwiftData

struct ExportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: EditProject

    @State private var mode: ExportMode = .merged
    @State private var statusText = "选择导出方式"
    @State private var isExporting = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("导出方式") {
                    ForEach(ExportMode.allCases) { item in
                        Button {
                            mode = item
                        } label: {
                            HStack(alignment: .top) {
                                Image(systemName: mode == item ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(mode == item ? Color.accentColor : .secondary)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .foregroundStyle(.primary)
                                    Text(item.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section("进度") {
                    Text(statusText)
                    if isExporting {
                        ProgressView(value: project.exportProgress)
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }

                Section {
                    Button {
                        Task { await runExport() }
                    } label: {
                        Text(isExporting ? "导出中…" : "开始导出到相册")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(isExporting || project.sortedRallies.filter(\.isIncluded).isEmpty)
                }
            }
            .navigationTitle("导出")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                        .disabled(isExporting)
                }
            }
        }
    }

    @MainActor
    private func runExport() async {
        guard let url = project.resolvedSourceURL() else {
            errorMessage = ExportError.missingSource.localizedDescription
            return
        }

        let jobs = MediaExporter.buildJobs(mode: mode, project: project)
        guard !jobs.isEmpty else {
            errorMessage = ExportError.noClips.localizedDescription
            return
        }

        isExporting = true
        errorMessage = nil
        project.exportStatus = .exporting
        project.exportProgress = 0
        try? modelContext.save()

        do {
            for (index, job) in jobs.enumerated() {
                let base = Double(index) / Double(jobs.count)
                let span = 1.0 / Double(jobs.count)
                statusText = "正在导出 \(index + 1)/\(jobs.count)…"
                let out = try await MediaExporter.export(sourceURL: url, job: job) { p in
                    Task { @MainActor in
                        project.exportProgress = base + p * span
                    }
                }
                try await MediaExporter.saveToPhotoLibrary(fileURL: out)
                try? FileManager.default.removeItem(at: out)
            }
            project.exportStatus = .succeeded
            project.exportProgress = 1
            statusText = "已保存到相册"
            try? modelContext.save()
        } catch {
            project.exportStatus = .failed
            errorMessage = error.localizedDescription
            statusText = "导出失败，可重试"
            try? modelContext.save()
        }

        isExporting = false
    }
}
