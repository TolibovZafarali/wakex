import Foundation
import XCTest
@testable import Wakex

final class AlarmAuthorizationCoordinatorTests: XCTestCase {
    func testAuthorizedStateDoesNotRequestAgain() async throws {
        let scheduler = AuthorizationScheduler(
            initialStatus: .authorized,
            requestedStatus: .denied
        )

        let status = try await AlarmAuthorizationCoordinator(
            scheduler: scheduler
        ).ensureAuthorized()

        XCTAssertEqual(status, .authorized)
        XCTAssertEqual(scheduler.requestCount, 0)
    }

    func testNotDeterminedRequestsAndReturnsResult() async throws {
        let scheduler = AuthorizationScheduler(
            initialStatus: .notDetermined,
            requestedStatus: .denied
        )

        let status = try await AlarmAuthorizationCoordinator(
            scheduler: scheduler
        ).ensureAuthorized()

        XCTAssertEqual(status, .denied)
        XCTAssertEqual(scheduler.requestCount, 1)
    }

    func testDeniedStateDoesNotPromptAgain() async throws {
        let scheduler = AuthorizationScheduler(
            initialStatus: .denied,
            requestedStatus: .authorized
        )

        let status = try await AlarmAuthorizationCoordinator(
            scheduler: scheduler
        ).ensureAuthorized()

        XCTAssertEqual(status, .denied)
        XCTAssertEqual(scheduler.requestCount, 0)
    }
}

private final class AuthorizationScheduler: AlarmScheduling, @unchecked Sendable {
    let authorizationStatus: AlarmAuthorizationStatus
    private let requestedStatus: AlarmAuthorizationStatus
    private let lock = NSLock()
    private var requests = 0

    init(
        initialStatus: AlarmAuthorizationStatus,
        requestedStatus: AlarmAuthorizationStatus
    ) {
        authorizationStatus = initialStatus
        self.requestedStatus = requestedStatus
    }

    var requestCount: Int {
        lock.withLock { requests }
    }

    func requestAuthorization() async throws -> AlarmAuthorizationStatus {
        lock.withLock {
            requests += 1
        }
        return requestedStatus
    }

    func schedule(_ request: AlarmScheduleRequest) async throws {}
    func cancel(id: UUID) throws {}
    func activeAlarmIDs() throws -> Set<UUID> { [] }
}
