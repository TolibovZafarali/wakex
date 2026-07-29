# Wakex

Wakex is an iOS alarm clock app for heavy sleepers who need more than a
simple snooze button. After the system alarm fires, Wakex starts a wake-up
flow built around challenging, randomly generated “solve for x” equations
and can escalate when the challenge is left incomplete.

## Current status

The repository contains a compilable iOS 26+ technical vertical slice:

- One-time AlarmKit scheduling and authorization
- A Stop intent that opens Wakex and schedules one two-minute backup
- A persisted, complex equation challenge with an exact integer solution
- Backup cancellation after a correct answer
- Deterministic equation and lifecycle tests
- The supplied vector logo as `WakexLogo` and the initial app icon

## Run it

1. Open `Wakex.xcodeproj` in Xcode 26 or later.
2. Select the Wakex target, choose your Apple Developer team, and confirm the
   bundle identifier is available to that team.
3. Connect an iPhone running iOS 26 or later.
4. Build and run, grant alarm access, and schedule an alarm at least one
   minute in the future.
5. Lock the phone. When the alarm fires, use the system Stop control to open
   the equation challenge.

AlarmKit behavior must be validated on a physical iPhone. iOS always exposes
a system Stop control, so Wakex cannot make an alarm literally impossible to
silence.

## Project notes

- [Product and engineering foundation](docs/FOUNDATION.md)
- Deployment target: iOS 26.0
- Bundle identifier: `com.zafaralitolibov.wakex`
- External dependencies: none
