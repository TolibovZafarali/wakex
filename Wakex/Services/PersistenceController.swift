import Foundation
import SwiftData

enum PersistenceController {
    static let shared: ModelContainer = {
        let schema = Schema([
            AlarmRecord.self,
            ChallengeSession.self
        ])

        do {
            return try ModelContainer(for: schema)
        } catch {
            fatalError("Unable to create Wakex data store: \(error.localizedDescription)")
        }
    }()

    static func inMemory() throws -> ModelContainer {
        let schema = Schema([
            AlarmRecord.self,
            ChallengeSession.self
        ])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
