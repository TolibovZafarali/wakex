import Foundation

struct AlarmAuthorizationCoordinator: Sendable {
    private let scheduler: any AlarmScheduling

    init(scheduler: any AlarmScheduling = AlarmKitScheduler.shared) {
        self.scheduler = scheduler
    }

    func ensureAuthorized() async throws -> AlarmAuthorizationStatus {
        switch scheduler.authorizationStatus {
        case .authorized:
            return .authorized
        case .denied:
            return .denied
        case .notDetermined:
            return try await scheduler.requestAuthorization()
        }
    }
}
