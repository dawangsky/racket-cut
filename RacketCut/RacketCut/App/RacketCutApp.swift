import SwiftUI
import SwiftData

@main
struct RacketCutApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            EditProject.self,
            GameMarker.self,
            RallyClip.self
        ])
        let config = ModelConfiguration(isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("无法创建 SwiftData 容器: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ProjectListView()
        }
        .modelContainer(sharedModelContainer)
    }
}
