import Foundation
import SwiftData

enum AlarmRecordState: String, Codable, CaseIterable, Sendable {
    case scheduled
    case fired
    case cancelled
    case failed
}

@Model
final class AlarmRecord {
    @Attribute(.unique) var id: UUID
    var scheduledAt: Date
    var label: String
    var stateRawValue: String
    var createdAt: Date
    var isBackup: Bool
    var sourceAlarmID: UUID?
    var lastErrorMessage: String?

    init(
        id: UUID,
        scheduledAt: Date,
        label: String,
        state: AlarmRecordState,
        createdAt: Date,
        isBackup: Bool = false,
        sourceAlarmID: UUID? = nil,
        lastErrorMessage: String? = nil
    ) {
        self.id = id
        self.scheduledAt = scheduledAt
        self.label = label
        stateRawValue = state.rawValue
        self.createdAt = createdAt
        self.isBackup = isBackup
        self.sourceAlarmID = sourceAlarmID
        self.lastErrorMessage = lastErrorMessage
    }

    var state: AlarmRecordState {
        get { AlarmRecordState(rawValue: stateRawValue) ?? .failed }
        set { stateRawValue = newValue.rawValue }
    }
}
