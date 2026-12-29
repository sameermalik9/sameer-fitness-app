import ActivityKit
import Foundation

/// Shared between the App target and the RestTimerWidget extension target.
/// In Xcode: select this file -> File Inspector -> Target Membership ->
/// tick BOTH "App" and "RestTimerWidget". Same for RestTimerStateStore.swift,
/// RestTimerIntents.swift and RestTimerActivityController.swift.
///
/// Supersedes ../../../../ios-live-activity/RestTimerAttributes.swift
/// (adds totalSeconds so the UI can draw a progress ring).
struct RestTimerAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Absolute end time. iOS renders the countdown itself
        /// (Text(timerInterval:countsDown:)), so it stays correct on the
        /// Lock Screen / Dynamic Island while the app is suspended.
        var endsAt: Date
        var isPaused: Bool
        /// Seconds left at the moment of pausing; used when isPaused.
        var remainingWhenPaused: TimeInterval
        /// Original rest length, for progress ring / bar.
        var totalSeconds: TimeInterval
        var exerciseName: String
        var setLabel: String // e.g. "Set 2 of 2"

        var remaining: TimeInterval {
            isPaused ? remainingWhenPaused : max(0, endsAt.timeIntervalSinceNow)
        }
        var isFinished: Bool { !isPaused && endsAt <= Date() }
        var progress: Double {
            guard totalSeconds > 0 else { return 0 }
            return min(1, max(0, 1 - remaining / totalSeconds))
        }
    }

    /// Fixed for the life of the activity, e.g. "Workout A".
    var workoutName: String
}
