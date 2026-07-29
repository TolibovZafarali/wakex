import Foundation
import SwiftData
import XCTest
@testable import Wakex

@MainActor
final class WakeChallengeHandoffTests: XCTestCase {
    func testPrimaryStopCreatesOneSessionAndOneBackupIdempotently() async throws {
        let container = try PersistenceController.inMemory()
        let scheduler = FakeAlarmScheduler()
        let clock = FixedClock(now: Date(timeIntervalSince1970: 1_000))
        let ids = UUIDSequence([
            UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!,
            UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!,
            UUID(uuidString: "CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC")!
        ])
        let sourceID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        let context = ModelContext(container)
        context.insert(
            AlarmRecord(
                id: sourceID,
                scheduledAt: clock.now,
                label: "Wake up",
                state: .scheduled,
                createdAt: clock.now
            )
        )
        try context.save()

        let handoff = WakeChallengeHandoff(
            modelContainer: container,
            scheduler: scheduler,
            equationGenerator: EquationGenerator(),
            clock: clock,
            makeUUID: { ids.next() }
        )

        let firstSessionID = try await handoff.handle(
            alarmID: sourceID,
            sourceAlarmID: sourceID,
            kind: .primary
        )
        let secondSessionID = try await handoff.handle(
            alarmID: sourceID,
            sourceAlarmID: sourceID,
            kind: .primary
        )

        XCTAssertEqual(firstSessionID, secondSessionID)
        XCTAssertEqual(scheduler.scheduledRequests.count, 1)
        XCTAssertEqual(scheduler.scheduledRequests[0].sourceAlarmID, sourceID)
        XCTAssertEqual(scheduler.scheduledRequests[0].kind, .backup)
        XCTAssertEqual(
            scheduler.scheduledRequests[0].date,
            clock.now.addingTimeInterval(120)
        )

        let verificationContext = ModelContext(container)
        let sessions = try verificationContext.fetch(FetchDescriptor<ChallengeSession>())
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sessions[0].backupState, .scheduled)

        let alarms = try verificationContext.fetch(FetchDescriptor<AlarmRecord>())
        XCTAssertEqual(alarms.count, 2)
        XCTAssertEqual(alarms.first(where: { $0.id == sourceID })?.state, .fired)
    }

    func testBackupStopReusesSessionWithoutChainingAnotherAlarm() async throws {
        let container = try PersistenceController.inMemory()
        let scheduler = FakeAlarmScheduler()
        let clock = FixedClock(now: Date(timeIntervalSince1970: 2_000))
        let sourceID = UUID()
        let backupID = UUID()
        let context = ModelContext(container)
        let session = ChallengeSession(
            id: UUID(),
            sourceAlarmID: sourceID,
            backupAlarmID: backupID,
            equationSeed: 5,
            equationText: "x + 1\n=\n2",
            expectedAnswer: 1,
            startedAt: clock.now,
            backupState: .scheduled
        )
        context.insert(session)
        context.insert(
            AlarmRecord(
                id: backupID,
                scheduledAt: clock.now,
                label: "Backup",
                state: .scheduled,
                createdAt: clock.now,
                isBackup: true,
                sourceAlarmID: sourceID
            )
        )
        try context.save()

        let handoff = WakeChallengeHandoff(
            modelContainer: container,
            scheduler: scheduler,
            equationGenerator: EquationGenerator(),
            clock: clock
        )
        let returnedID = try await handoff.handle(
            alarmID: backupID,
            sourceAlarmID: sourceID,
            kind: .backup
        )

        XCTAssertEqual(returnedID, session.id)
        XCTAssertTrue(scheduler.scheduledRequests.isEmpty)

        let verificationContext = ModelContext(container)
        let sessions = try verificationContext.fetch(FetchDescriptor<ChallengeSession>())
        XCTAssertEqual(sessions.first?.backupState, .fired)
    }

    func testCompletedSessionIsNotRecreatedByDuplicateStop() async throws {
        let container = try PersistenceController.inMemory()
        let scheduler = FakeAlarmScheduler()
        let clock = FixedClock(now: Date(timeIntervalSince1970: 3_000))
        let sourceID = UUID()
        let context = ModelContext(container)
        let session = ChallengeSession(
            id: UUID(),
            sourceAlarmID: sourceID,
            equationSeed: 7,
            equationText: "x + 1\n=\n2",
            expectedAnswer: 1,
            startedAt: clock.now,
            completedAt: clock.now,
            status: .completed
        )
        context.insert(session)
        try context.save()

        let handoff = WakeChallengeHandoff(
            modelContainer: container,
            scheduler: scheduler,
            equationGenerator: EquationGenerator(),
            clock: clock
        )
        let returnedID = try await handoff.handle(
            alarmID: sourceID,
            sourceAlarmID: sourceID,
            kind: .primary
        )

        XCTAssertEqual(returnedID, session.id)
        XCTAssertTrue(scheduler.scheduledRequests.isEmpty)

        let verificationContext = ModelContext(container)
        let sessions = try verificationContext.fetch(FetchDescriptor<ChallengeSession>())
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sessions.first?.status, .completed)
    }

    func testLifecycleCancelsBackupAndCompletesSession() throws {
        let container = try PersistenceController.inMemory()
        let scheduler = FakeAlarmScheduler()
        let clock = FixedClock(now: Date(timeIntervalSince1970: 4_000))
        let backupID = UUID()
        let sourceID = UUID()
        let context = ModelContext(container)
        let session = ChallengeSession(
            id: UUID(),
            sourceAlarmID: sourceID,
            backupAlarmID: backupID,
            equationSeed: 9,
            equationText: "x + 1\n=\n2",
            expectedAnswer: 1,
            startedAt: clock.now.addingTimeInterval(-30),
            backupState: .scheduled
        )
        let backup = AlarmRecord(
            id: backupID,
            scheduledAt: clock.now.addingTimeInterval(90),
            label: "Backup",
            state: .scheduled,
            createdAt: clock.now,
            isBackup: true,
            sourceAlarmID: sourceID
        )
        context.insert(session)
        context.insert(backup)
        try context.save()

        let lifecycle = ChallengeLifecycleCoordinator(
            scheduler: scheduler,
            clock: clock
        )
        lifecycle.cancelBackupIfNeeded(for: session, in: context)
        lifecycle.markCompleted(session, in: context)

        XCTAssertEqual(scheduler.cancelledIDs, [backupID])
        XCTAssertEqual(session.backupState, .cancelled)
        XCTAssertEqual(backup.state, .cancelled)
        XCTAssertEqual(session.status, .completed)
        XCTAssertEqual(session.completedAt, clock.now)
    }

    func testBackupSchedulingFailureKeepsChallengeActiveAndRecordsWarning() async throws {
        let container = try PersistenceController.inMemory()
        let scheduler = FakeAlarmScheduler(scheduleError: TestError.schedulingFailed)
        let clock = FixedClock(now: Date(timeIntervalSince1970: 5_000))
        let sourceID = UUID()
        let handoff = WakeChallengeHandoff(
            modelContainer: container,
            scheduler: scheduler,
            equationGenerator: EquationGenerator(),
            clock: clock
        )

        _ = try await handoff.handle(
            alarmID: sourceID,
            sourceAlarmID: sourceID,
            kind: .primary
        )

        let verificationContext = ModelContext(container)
        let session = try XCTUnwrap(
            verificationContext.fetch(FetchDescriptor<ChallengeSession>()).first
        )
        XCTAssertEqual(session.status, .active)
        XCTAssertEqual(session.backupState, .failed)
        XCTAssertNotNil(session.lastErrorMessage)
        XCTAssertEqual(scheduler.scheduledRequests.count, 1)
    }
}

private enum TestError: Error {
    case schedulingFailed
}

private struct FixedClock: WakexClock {
    let now: Date
}

private final class UUIDSequence: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [UUID]

    init(_ values: [UUID]) {
        self.values = values
    }

    func next() -> UUID {
        lock.withLock {
            values.removeFirst()
        }
    }
}

private final class FakeAlarmScheduler: AlarmScheduling, @unchecked Sendable {
    private let lock = NSLock()
    private var requests: [AlarmScheduleRequest] = []
    private var cancellations: [UUID] = []
    private let scheduleError: (any Error)?

    init(scheduleError: (any Error)? = nil) {
        self.scheduleError = scheduleError
    }

    var authorizationStatus: AlarmAuthorizationStatus {
        .authorized
    }

    var scheduledRequests: [AlarmScheduleRequest] {
        lock.withLock { requests }
    }

    var cancelledIDs: [UUID] {
        lock.withLock { cancellations }
    }

    func requestAuthorization() async throws -> AlarmAuthorizationStatus {
        .authorized
    }

    func schedule(_ request: AlarmScheduleRequest) async throws {
        lock.withLock {
            requests.append(request)
        }
        if let scheduleError {
            throw scheduleError
        }
    }

    func cancel(id: UUID) throws {
        lock.withLock {
            cancellations.append(id)
        }
    }

    func activeAlarmIDs() throws -> Set<UUID> {
        Set(scheduledRequests.map(\.id))
    }
}
