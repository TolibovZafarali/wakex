import AlarmKit
import Foundation
import SwiftUI

struct WakexAlarmMetadata: AlarmMetadata {
    let sourceAlarmID: UUID
    let kind: WakeAlarmKind
}

final class AlarmKitScheduler: AlarmScheduling, @unchecked Sendable {
    static let shared = AlarmKitScheduler()

    private let manager: AlarmManager

    init(manager: AlarmManager = .shared) {
        self.manager = manager
    }

    var authorizationStatus: AlarmAuthorizationStatus {
        switch manager.authorizationState {
        case .notDetermined:
            .notDetermined
        case .denied:
            .denied
        case .authorized:
            .authorized
        @unknown default:
            .denied
        }
    }

    func requestAuthorization() async throws -> AlarmAuthorizationStatus {
        let state = try await manager.requestAuthorization()

        switch state {
        case .notDetermined:
            return .notDetermined
        case .denied:
            return .denied
        case .authorized:
            return .authorized
        @unknown default:
            return .denied
        }
    }

    func schedule(_ request: AlarmScheduleRequest) async throws {
        let stopButton = AlarmButton(
            text: "Start challenge",
            textColor: .white,
            systemImageName: "xmark"
        )
        let alert = AlarmPresentation.Alert(
            title: "Solve your Wakex challenge",
            stopButton: stopButton
        )
        let presentation = AlarmPresentation(alert: alert)
        let metadata = WakexAlarmMetadata(
            sourceAlarmID: request.sourceAlarmID,
            kind: request.kind
        )
        let attributes = AlarmAttributes(
            presentation: presentation,
            metadata: metadata,
            tintColor: .orange
        )
        let intent = WakeChallengeIntent(
            alarmID: request.id,
            sourceAlarmID: request.sourceAlarmID,
            kind: request.kind
        )
        let configuration = AlarmManager.AlarmConfiguration.alarm(
            schedule: .fixed(request.date),
            attributes: attributes,
            stopIntent: intent,
            sound: .default
        )

        _ = try await manager.schedule(id: request.id, configuration: configuration)
    }

    func cancel(id: UUID) throws {
        try manager.cancel(id: id)
    }

    func activeAlarmIDs() throws -> Set<UUID> {
        Set(try manager.alarms.map(\.id))
    }
}
