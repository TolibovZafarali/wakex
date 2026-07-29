import SwiftData
import SwiftUI

@main
struct WakexApp: App {
    private let modelContainer = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}
