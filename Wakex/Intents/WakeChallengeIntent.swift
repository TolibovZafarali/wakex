import AppIntents
import Foundation

struct WakeChallengeIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Start Wakex Challenge"
    static let description = IntentDescription(
        "Opens the equation required to complete a Wakex alarm."
    )
    static let supportedModes: IntentModes = [.foreground(.immediate)]
    static let isDiscoverable = false

    @Parameter(title: "Alarm ID")
    var alarmID: String

    @Parameter(title: "Source alarm ID")
    var sourceAlarmID: String

    @Parameter(title: "Alarm kind")
    var kindRawValue: String

    init() {
        alarmID = ""
        sourceAlarmID = ""
        kindRawValue = WakeAlarmKind.primary.rawValue
    }

    init(alarmID: UUID, sourceAlarmID: UUID, kind: WakeAlarmKind) {
        self.alarmID = alarmID.uuidString
        self.sourceAlarmID = sourceAlarmID.uuidString
        kindRawValue = kind.rawValue
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let alarmID = UUID(uuidString: alarmID),
              let sourceAlarmID = UUID(uuidString: sourceAlarmID),
              let kind = WakeAlarmKind(rawValue: kindRawValue)
        else {
            return .result()
        }

        _ = try await WakeChallengeHandoff().handle(
            alarmID: alarmID,
            sourceAlarmID: sourceAlarmID,
            kind: kind
        )
        return .result()
    }
}
