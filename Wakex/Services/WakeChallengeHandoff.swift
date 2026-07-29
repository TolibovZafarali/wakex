import Foundation
import SwiftData

@MainActor
struct WakeChallengeHandoff {
    private let modelContainer: ModelContainer
    private let scheduler: any AlarmScheduling
    private let equationGenerator: any EquationGenerating
    private let clock: any WakexClock
    private let makeUUID: @Sendable () -> UUID

    init(
        modelContainer: ModelContainer = PersistenceController.shared,
        scheduler: any AlarmScheduling = AlarmKitScheduler.shared,
        equationGenerator: any EquationGenerating = EquationGenerator(),
        clock: any WakexClock = SystemWakexClock(),
        makeUUID: @escaping @Sendable () -> UUID = UUID.init
    ) {
        self.modelContainer = modelContainer
        self.scheduler = scheduler
        self.equationGenerator = equationGenerator
        self.clock = clock
        self.makeUUID = makeUUID
    }

    @discardableResult
    func handle(
        alarmID: UUID,
        sourceAlarmID: UUID,
        kind: WakeAlarmKind
    ) async throws -> UUID {
        let context = ModelContext(modelContainer)
        let session = try latestSession(sourceAlarmID: sourceAlarmID, in: context)
            ?? createSession(sourceAlarmID: sourceAlarmID, in: context)

        updateAlarmRecord(id: alarmID, state: .fired, in: context)

        guard session.status == .active else {
            try context.save()
            return session.id
        }

        if kind == .backup {
            session.backupState = .fired
            try context.save()
            return session.id
        }

        try context.save()
        await scheduleBackupIfNeeded(for: session, in: context)
        try context.save()
        return session.id
    }

    private func latestSession(
        sourceAlarmID: UUID,
        in context: ModelContext
    ) throws -> ChallengeSession? {
        let descriptor = FetchDescriptor<ChallengeSession>(
            predicate: #Predicate { $0.sourceAlarmID == sourceAlarmID },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )

        return try context.fetch(descriptor).first
    }

    private func createSession(
        sourceAlarmID: UUID,
        in context: ModelContext
    ) throws -> ChallengeSession {
        let seed = UInt64.random(in: UInt64.min...UInt64.max)
        let equation = try equationGenerator.generate(seed: seed)
        let session = ChallengeSession(
            id: makeUUID(),
            sourceAlarmID: sourceAlarmID,
            equationSeed: Int64(bitPattern: seed),
            equationText: equation.displayText,
            expectedAnswer: equation.solution,
            startedAt: clock.now
        )
        context.insert(session)
        return session
    }

    private func scheduleBackupIfNeeded(
        for session: ChallengeSession,
        in context: ModelContext
    ) async {
        guard session.backupState == .notScheduled,
              session.backupAlarmID == nil
        else {
            return
        }

        let backupID = makeUUID()
        let backupDate = clock.now.addingTimeInterval(120)
        let request = AlarmScheduleRequest(
            id: backupID,
            sourceAlarmID: session.sourceAlarmID,
            date: backupDate,
            label: "Wakex backup",
            kind: .backup
        )

        do {
            try await scheduler.schedule(request)
            session.backupAlarmID = backupID
            session.backupState = .scheduled
            context.insert(
                AlarmRecord(
                    id: backupID,
                    scheduledAt: backupDate,
                    label: request.label,
                    state: .scheduled,
                    createdAt: clock.now,
                    isBackup: true,
                    sourceAlarmID: session.sourceAlarmID
                )
            )
        } catch {
            session.backupState = .failed
            session.lastErrorMessage = "The backup alarm could not be scheduled: \(error.localizedDescription)"
        }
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
