import ActivityKit
import Foundation

/// App-target side: start / update / end the rest Live Activity.
/// Call startRest() the moment a set is checked off.
@MainActor
final class RestTimerManager {
    static let shared = RestTimerManager()
    private var activity: Activity<RestTimerAttributes>?

    var areActivitiesEnabled: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    func startRest(seconds: TimeInterval = 60, workout: String, exercise: String, setLabel: String) {
        guard areActivitiesEnabled else { return } // user disabled Live Activities: fall back to local notification
        endRest(dismissImmediately: true)
        let state = RestTimerAttributes.ContentState(
            endsAt: Date().addingTimeInterval(seconds),
            isPaused: false, remainingWhenPaused: seconds,
            exerciseName: exercise, setLabel: setLabel)
        let content = ActivityContent(state: state, staleDate: state.endsAt.addingTimeInterval(30), relevanceScore: 100)
        activity = try? Activity.request(attributes: RestTimerAttributes(workoutName: workout),
                                         content: content, pushType: nil) // .token if you add APNs updates later
    }

    func addTime(_ seconds: TimeInterval) {
        guard let activity else { return }
        var s = activity.content.state
        if s.isPaused { s.remainingWhenPaused += seconds } else { s.endsAt = s.endsAt.addingTimeInterval(seconds) }
        Task { await activity.update(ActivityContent(state: s, staleDate: s.endsAt.addingTimeInterval(30))) }
    }

    func togglePause() {
        guard let activity else { return }
        var s = activity.content.state
        if s.isPaused { s.isPaused = false; s.endsAt = Date().addingTimeInterval(s.remainingWhenPaused) }
        else { s.remainingWhenPaused = max(0, s.endsAt.timeIntervalSinceNow); s.isPaused = true }
        Task { await activity.update(ActivityContent(state: s, staleDate: nil)) }
    }

    func endRest(dismissImmediately: Bool = false) {
        guard let activity else { return }
        let policy: ActivityUIDismissalPolicy = dismissImmediately ? .immediate : .after(Date().addingTimeInterval(4))
        Task { await activity.end(nil, dismissalPolicy: policy) }
        self.activity = nil
    }
    // Also schedule a UNUserNotificationCenter local notification at endsAt as
    // the audible/haptic "rest done" alert — Live Activities are silent by design.
}
