import Foundation

protocol WakexClock: Sendable {
    var now: Date { get }
}

struct SystemWakexClock: WakexClock {
    var now: Date {
        Date()
    }
}
