import Foundation

/// Mirrors the snapshot core.js's pushWatch() sends over WatchConnectivity.
/// The watch holds no workout logic of its own — this struct is the whole
/// contract, and every field here has a matching key in pushWatch()/core.js.
struct PlayerState: Codable, Equatable {
    var active: Bool = false
    var exercise: String = ""
    var setNum: Int = 0
    var setTotal: Int = 0
    var reps: Double = 0
    var weight: Double = 0
    var resting: Bool = false
    var restLeft: Int = 0
    var restTotal: Int = 0
    var elapsed: Int = 0
    var doneCount: Int = 0
    var totalCount: Int = 0

    static let idle = PlayerState()
}

enum WatchAction {
    static let logSet = "logSet"
    static let skipRest = "skipRest"
    static let addRest = "addRest"
    static let endWorkout = "endWorkout"
}

extension Double {
    /// "135" instead of "135.0", "22.5" kept as-is — matches how the phone shows weight.
    var trimmed: String {
        self == self.rounded() ? String(Int(self)) : String(format: "%.1f", self)
    }
}
