import ActivityKit
import Foundation

/// Shared between the app target and the Widget Extension target.
/// Add this file to BOTH targets in Xcode.
struct RestTimerAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Absolute end time — iOS renders the countdown itself,
        /// so it stays correct on Lock Screen / Dynamic Island
        /// even while the app is suspended or the phone is locked.
        var endsAt: Date
        var isPaused: Bool
        var remainingWhenPaused: TimeInterval // seconds, used when isPaused
        var exerciseName: String
        var setLabel: String // e.g. "Set 2 of 2"
    }
    var workoutName: String // e.g. "Workout A"
}
