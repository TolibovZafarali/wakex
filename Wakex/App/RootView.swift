import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query(sort: \ChallengeSession.startedAt, order: .reverse)
    private var sessions: [ChallengeSession]

    @Query(sort: \AlarmRecord.scheduledAt, order: .forward)
    private var alarms: [AlarmRecord]

    private var activeSession: ChallengeSession? {
        sessions.first { $0.status == .active }
    }

    var body: some View {
        Group {
            if let activeSession {
                ChallengeView(session: activeSession)
            } else {
                HomeView(alarms: alarms)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: activeSession?.id)
        .task {
            reconcileAlarmState()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                reconcileAlarmState()
            }
        }
    }

    private func reconcileAlarmState() {
        guard let activeIDs = try? AlarmKitScheduler.shared.activeAlarmIDs() else {
            return
        }

        let now = Date()
        var changed = false

        for alarm in alarms where alarm.state == .scheduled {
            guard !activeIDs.contains(alarm.id) else {
                continue
            }

            if alarm.scheduledAt <= now {
                alarm.state = .fired
            } else {
                alarm.state = .failed
                alarm.lastErrorMessage = "This alarm is no longer registered with iOS."
            }
            changed = true
        }

        if changed {
            try? modelContext.save()
        }
    }
}
