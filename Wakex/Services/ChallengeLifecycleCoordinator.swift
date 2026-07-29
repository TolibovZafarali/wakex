import Foundation
import SwiftData

@MainActor
struct ChallengeLifecycleCoordinator {
    private let scheduler: any AlarmScheduling
    private let clock: any WakexClock

    init(
        scheduler: any AlarmScheduling = AlarmKitScheduler.shared,
        clock: any WakexClock = SystemWakexClock()
    ) {
        self.scheduler = scheduler
        self.clock = clock
    }

    func cancelBackupIfNeeded(
        for session: ChallengeSession,
        in context: ModelContext
    ) {
        guard let backupID = session.backupAlarmID,
              session.backupState == .scheduled
        else {
            return
        }

        do {
            try scheduler.cancel(id: backupID)
            session.backupState = .cancelled
            updateAlarmRecord(id: backupID, state: .cancelled, in: context)
        } catch {
            session.lastErrorMessage = "The answer is correct, but iOS reported that the backup alarm was already unavailable."
        }

        try? context.save()
    }

    func markCompleted(
        _ session: ChallengeSession,
        in context: ModelContext
    ) {
        session.status = .completed
        session.completedAt = clock.now
        try? context.save()
    }

    private func updateAlarmRecord(
        id: UUID,
        state: AlarmRecordState,
        in context: ModelContext
    ) {
        let descriptor = FetchDescriptor<AlarmRecord>(
            predicate: #Predicate { $0.id == id }
        )
        guard let alarm = try? context.fetch(descriptor).first else {
            return
        }
        alarm.state = state
    }
}
