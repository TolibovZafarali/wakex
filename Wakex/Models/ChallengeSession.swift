import Foundation
import SwiftData

enum ChallengeSessionStatus: String, Codable, CaseIterable, Sendable {
    case active
    case completed
    case abandoned
}

enum BackupAlarmState: String, Codable, CaseIterable, Sendable {
    case notScheduled
    case scheduled
    case fired
    case cancelled
    case failed
}

@Model
final class ChallengeSession {
    @Attribute(.unique) var id: UUID
    var sourceAlarmID: UUID
    var backupAlarmID: UUID?
    var equationSeed: Int64
    var equationText: String
    var expectedAnswer: Int
    var startedAt: Date
    var completedAt: Date?
    var statusRawValue: String
    var backupStateRawValue: String
    var wrongAttemptCount: Int
    var lastErrorMessage: String?

    init(
        id: UUID,
        sourceAlarmID: UUID,
        backupAlarmID: UUID? = nil,
        equationSeed: Int64,
        equationText: String,
        expectedAnswer: Int,
        startedAt: Date,
        completedAt: Date? = nil,
        status: ChallengeSessionStatus = .active,
        backupState: BackupAlarmState = .notScheduled,
        wrongAttemptCount: Int = 0,
        lastErrorMessage: String? = nil
    ) {
        self.id = id
        self.sourceAlarmID = sourceAlarmID
        self.backupAlarmID = backupAlarmID
        self.equationSeed = equationSeed
        self.equationText = equationText
        self.expectedAnswer = expectedAnswer
        self.startedAt = startedAt
        self.completedAt = completedAt
        statusRawValue = status.rawValue
        backupStateRawValue = backupState.rawValue
        self.wrongAttemptCount = wrongAttemptCount
        self.lastErrorMessage = lastErrorMessage
    }

    var status: ChallengeSessionStatus {
        get { ChallengeSessionStatus(rawValue: statusRawValue) ?? .abandoned }
        set { statusRawValue = newValue.rawValue }
    }

    var backupState: BackupAlarmState {
        get { BackupAlarmState(rawValue: backupStateRawValue) ?? .failed }
        set { backupStateRawValue = newValue.rawValue }
    }

    var equationLines: [String] {
        equationText.components(separatedBy: "\n")
    }
}
