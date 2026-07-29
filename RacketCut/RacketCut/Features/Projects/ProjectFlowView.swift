import SwiftUI
import SwiftData

/// Routes a project through mark → analyze → draft → export.
struct ProjectFlowView: View {
    @Bindable var project: EditProject

    var body: some View {
        Group {
            switch project.analysisStatus {
            case .idle, .failed:
                MarkerEditorView(project: project)
            case .analyzing:
                AnalysisProgressView(project: project)
            case .ready:
                DraftView(project: project)
            }
        }
    }
}

struct AnalysisProgressView: View {
    @Bindable var project: EditProject

    var body: some View {
        VStack(spacing: 24) {
            ProgressView(value: project.analysisProgress)
                .padding(.horizontal, 40)
            Text("正在本地分析对打与空档…")
                .font(.headline)
            Text("\(Int(project.analysisProgress * 100))%")
                .foregroundStyle(.secondary)
            Text("视频不会上传，请保持 App 在前台。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .navigationTitle("分析中")
        .navigationBarBackButtonHidden(true)
    }
}
