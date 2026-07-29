# Wakex product and engineering foundation

## Product promise

Wakex helps a person become mentally alert after an alarm fires by asking
them to solve a short sequence of generated equations.

The product should not claim that an iPhone alarm is impossible to silence.
On iOS 26 and later, AlarmKit supplies a system Stop control. Wakex can open
the challenge, track whether it was completed, and schedule an escalation
alarm when it was not, but it cannot remove every system escape hatch.

## MVP platform

- iPhone running iOS 26 or later
- SwiftUI application
- AlarmKit for one-time and weekly alarms
- SwiftData for alarm settings and completion history
- App Intents for actions launched from the system alarm presentation

Supporting older iOS versions would require a degraded notification-based
experience that cannot reliably break through silent mode or Focus. That
should be evaluated after the AlarmKit version works end to end.

## First vertical slice

Build and test one complete path on a physical iPhone:

1. The person creates a one-time alarm two minutes in the future.
2. Wakex requests AlarmKit authorization and schedules the alarm.
3. The system alarm fires while the app is suspended and the phone is locked.
4. An action opens Wakex directly into a challenge.
5. Wakex presents one generated, multi-step linear equation with an integer answer.
6. A correct answer completes the session and stops any scheduled escalation.
7. Leaving the challenge incomplete schedules a short follow-up alarm.

Do not start with visual polish, subscriptions, accounts, cloud sync, or a
large set of equation types. Alarm reliability and challenge handoff are the
highest-risk assumptions.

## Suggested code boundaries

```text
Wakex
├── App
├── Features
│   ├── AlarmList
│   ├── AlarmEditor
│   └── WakeChallenge
├── Models
│   ├── Alarm
│   └── ChallengeSession
├── Services
│   ├── AlarmScheduling
│   ├── ChallengeGenerating
│   └── ChallengeTracking
└── Resources
```

Keep AlarmKit behind an `AlarmScheduling` protocol. Keep equation generation
pure and deterministic when given a random seed so it can be unit tested
without launching the app.

## Equation progression

Start with one equation that has variables on both sides, nested parentheses,
mixed signs, and fractions with different denominators. It should require
roughly 6–10 written steps while always having one unambiguous integer
solution between −20 and 20.

Generate the answer first, then generate coefficients and derive the constant
term. This guarantees a valid solution and avoids a general-purpose expression
evaluator. A challenge should reject empty or malformed input, provide clear
feedback, and generate a new equation after repeated failures.

## Definition of done for the spike

- Scheduling and firing work on a locked physical iPhone.
- Authorization denial has a clear recovery path to Settings.
- App relaunch restores the active challenge.
- Generated equations pass property tests for solution correctness.
- Time-zone changes and daylight-saving transitions are covered.
- The system Stop-control limitation is reflected honestly in onboarding.
