import Foundation

enum AlarmAuthorizationStatus: String, Codable, Sendable {
    case notDetermined
    case denied
    case authorized
}

enum WakeAlarmKind: String, Codable, Sendable {
    case primary
    case backup
}

struct AlarmScheduleRequest: Sendable, Equatable {
    let id: UUID
    let sourceAlarmID: UUID
    let date: Date
    let label: String
    let kind: WakeAlarmKind
}

protocol AlarmScheduling: Sendable {
    var authorizationStatus: AlarmAuthorizationStatus { get }

    func requestAuthorization() async throws -> AlarmAuthorizationStatus
    func schedule(_ request: AlarmScheduleRequest) async throws
    func cancel(id: UUID) throws
    func activeAlarmIDs() throws -> Set<UUID>
}
