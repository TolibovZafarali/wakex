import SwiftData
import SwiftUI
import UIKit

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    let alarms: [AlarmRecord]

    @State private var selectedDate = Date().addingTimeInterval(120)
    @State private var permissionStatus = AlarmKitScheduler.shared.authorizationStatus
    @State private var isWorking = false
    @State private var errorMessage: String?

    private var scheduledPrimaryAlarm: AlarmRecord? {
        alarms.first {
            !$0.isBackup && $0.state == .scheduled
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    brandHeader

                    if let alarm = scheduledPrimaryAlarm {
                        scheduledCard(alarm)
                    } else {
                        scheduleCard
                    }

                    limitationNote
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Wakex")
            .navigationBarTitleDisplayMode(.inline)
        }
        .alert(
            "Couldn’t schedule alarm",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .onAppear {
            permissionStatus = AlarmKitScheduler.shared.authorizationStatus
            ensureFutureSelection()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                permissionStatus = AlarmKitScheduler.shared.authorizationStatus
                ensureFutureSelection()
            }
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 16) {
            Image("WakexLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 104, height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .accessibilityLabel("Wakex logo")

            VStack(spacing: 6) {
                Text("Wake your brain")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)

                Text("An alarm followed by one equation that demands your full attention.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var scheduleCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Label("Test alarm", systemImage: "alarm.fill")
                .font(.headline)

            DatePicker(
                "Alarm time",
                selection: $selectedDate,
                in: Date().addingTimeInterval(30)...,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.graphical)

            if permissionStatus == .denied {
                deniedPermissionView
            }

            Button {
                Task {
                    await scheduleAlarm()
                }
            } label: {
                HStack {
                    if isWorking {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(isWorking ? "Scheduling…" : "Schedule alarm")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(.orange)
            .disabled(isWorking || permissionStatus == .denied)
        }
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func scheduledCard(_ alarm: AlarmRecord) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label("Alarm scheduled", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.green)
                Spacer()
            }

            Text(alarm.scheduledAt, format: .dateTime.weekday(.wide).month().day())
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(alarm.scheduledAt, format: .dateTime.hour().minute())
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .monospacedDigit()

            Text("When it fires, tap the system Stop control. Wakex will open your challenge and schedule one two-minute backup.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Cancel alarm", role: .destructive) {
                cancelAlarm(alarm)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(isWorking)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var deniedPermissionView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Alarm access is off")
                .font(.headline)
            Text("Enable alarm access in Settings before Wakex can schedule a wake-up alarm.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Open Settings") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else {
                    return
                }
                UIApplication.shared.open(url)
            }
        }
        .padding()
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
    }

    private var limitationNote: some View {
        Label {
            Text("iOS always provides a system Stop control. Wakex uses a backup alarm when the challenge is left unfinished, but it cannot remove every system escape hatch.")
        } icon: {
            Image(systemName: "info.circle")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
    }

    @MainActor
    private func scheduleAlarm() async {
        isWorking = true
        defer { isWorking = false }
        ensureFutureSelection()

        do {
            let status = try await AlarmAuthorizationCoordinator().ensureAuthorized()
            permissionStatus = status

            guard status == .authorized else {
                return
            }

            let alarmID = UUID()
            let request = AlarmScheduleRequest(
                id: alarmID,
                sourceAlarmID: alarmID,
                date: selectedDate,
                label: "Wake up",
                kind: .primary
            )
            try await AlarmKitScheduler.shared.schedule(request)

            modelContext.insert(
                AlarmRecord(
                    id: alarmID,
                    scheduledAt: selectedDate,
                    label: request.label,
                    state: .scheduled,
                    createdAt: Date()
                )
            )
            try modelContext.save()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func cancelAlarm(_ alarm: AlarmRecord) {
        isWorking = true
        defer { isWorking = false }

        do {
            try AlarmKitScheduler.shared.cancel(id: alarm.id)
            alarm.state = .cancelled
            try modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func ensureFutureSelection() {
        let minimumDate = Date().addingTimeInterval(60)
        if selectedDate < minimumDate {
            selectedDate = minimumDate
        }
    }
}
