import SwiftData
import SwiftUI
import UIKit

struct ChallengeView: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var session: ChallengeSession

    @State private var answer = ""
    @State private var feedbackMessage: String?
    @State private var isSolved = false
    @State private var isSubmitting = false

    private let keypadRows = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["−", "0", "⌫"]
    ]

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            if isSolved {
                successView
                    .transition(.scale.combined(with: .opacity))
            } else {
                challengeContent
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isSolved)
    }

    private var challengeContent: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                equationCard
                answerDisplay
                keypad

                if let warning = session.lastErrorMessage {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image("WakexLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 54, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("Solve for x")
                    .font(.title.bold())
                Text("One equation. No shortcuts.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    private var equationCard: some View {
        VStack(spacing: 10) {
            ForEach(Array(session.equationLines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(
                        line == "="
                            ? .system(size: 28, weight: .bold, design: .monospaced)
                            : .system(size: 19, weight: .semibold, design: .monospaced)
                    )
                    .minimumScaleFactor(0.65)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
            }

            Divider()
                .overlay(.white.opacity(0.18))
                .padding(.vertical, 4)

            Label("Use paper. Expect 6–10 algebra steps.", systemImage: "pencil.and.outline")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Equation: \(session.equationText)")
    }

    private var answerDisplay: some View {
        VStack(spacing: 8) {
            HStack {
                Text("x =")
                    .font(.title2.bold())
                    .foregroundStyle(.secondary)

                Text(answer.isEmpty ? "?" : answer)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(answer.isEmpty ? .secondary : .primary)

                Spacer()
            }
            .padding(.horizontal, 20)
            .frame(height: 72)
            .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))

            if let feedbackMessage {
                Text(feedbackMessage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(answer.isEmpty ? "Answer is empty" : "Answer x equals \(answer)")
    }

    private var keypad: some View {
        VStack(spacing: 12) {
            ForEach(keypadRows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            handleKey(key)
                        } label: {
                            Text(key)
                                .font(.title2.bold())
                                .frame(maxWidth: .infinity)
                                .frame(height: 58)
                        }
                        .buttonStyle(.plain)
                        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                        .accessibilityLabel(accessibilityLabel(for: key))
                    }
                }
            }

            Button {
                submit()
            } label: {
                HStack {
                    if isSubmitting {
                        ProgressView()
                            .tint(.black)
                    }
                    Text("Submit answer")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .frame(height: 58)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.black)
            .background(.white, in: RoundedRectangle(cornerRadius: 16))
            .disabled(answer.isEmpty || isSubmitting)
            .opacity(answer.isEmpty ? 0.45 : 1)
        }
    }

    private var successView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 88))
                .foregroundStyle(.green)

            Text("You’re awake")
                .font(.largeTitle.bold())

            Text("Challenge complete. The backup alarm is off.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }

    private func handleKey(_ key: String) {
        feedbackMessage = nil

        switch key {
        case "⌫":
            if !answer.isEmpty {
                answer.removeLast()
            }
        case "−":
            if answer.hasPrefix("-") {
                answer.removeFirst()
            } else {
                answer = "-" + answer
            }
        default:
            guard answer.filter(\.isNumber).count < 3 else {
                return
            }

            if answer == "0" {
                answer = key
            } else if answer == "-0" {
                answer = "-" + key
            } else {
                answer.append(key)
            }
        }
    }

    private func submit() {
        guard let parsedAnswer = AnswerParser.parse(answer) else {
            feedbackMessage = "Enter a valid whole number."
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return
        }

        guard parsedAnswer == session.expectedAnswer else {
            session.wrongAttemptCount += 1
            try? modelContext.save()
            feedbackMessage = "Not quite. Check every sign and denominator."
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return
        }

        isSubmitting = true
        completeChallenge()
    }

    private func completeChallenge() {
        let lifecycle = ChallengeLifecycleCoordinator()
        lifecycle.cancelBackupIfNeeded(for: session, in: modelContext)

        isSolved = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.4))
            lifecycle.markCompleted(session, in: modelContext)
        }
    }

    private func accessibilityLabel(for key: String) -> String {
        switch key {
        case "−":
            "Toggle negative"
        case "⌫":
            "Delete"
        default:
            key
        }
    }
}
