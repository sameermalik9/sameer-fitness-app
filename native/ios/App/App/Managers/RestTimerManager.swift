import ActivityKit
import Foundation

/// App-target side of the rest Live Activity: start / pause / +15 / end.
/// Starting an activity is app-only (Activity.request); updates and the
/// interactive buttons go through RestTimerActivityController so the
/// Dynamic Island buttons and the JS bridge share one code path.
///
/// Requires Info.plist: NSSupportsLiveActivities = YES.
@MainActor
final class RestTimerManager {
    static let shared = RestTimerManager()
    private init() {}

    var areActivitiesEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// Whether the user allows frequent Live Activity updates. A 60-second
    /// rest timer does not need push updates (the countdown is rendered by
    /// iOS from endsAt), so this is informational only.
    var frequentPushesEnabled: Bool {
        ActivityAuthorizationInfo().frequentPushesEnabled
    }

    var currentSnapshot: RestTimerSnapshot? { RestTimerStateStore.load() }

    /// Start a rest. Returns false if Live Activities are disabled for the
    /// app (Settings > Sameer Fitness > Live Activities) — the caller
    /// should then fall back to the rest-done notification only, which is
    /// still scheduled here.
    @discardableResult
    func startRest(seconds: TimeInterval = 60,
                   workout: String,
                   exercise: String,
                   setLabel: String) async -> Bool {
        let snapshot = RestTimerSnapshot(
            workoutName: workout,
            exerciseName: exercise,
            setLabel: setLabel,
            endsAt: Date().addingTimeInterval(seconds),
            isPaused: false,
            remainingWhenPaused: seconds,
            totalSeconds: seconds,
            updatedAt: Date())

        // One rest at a time: replace any previous activity.
        await RestTimerActivityController.endAll(dismissImmediately: true)
        RestTimerStateStore.save(snapshot)
        RestTimerActivityController.scheduleRestDoneNotification(for: snapshot)

        guard areActivitiesEnabled else { return false }
        let content = ActivityContent(state: snapshot.contentState,
                                      staleDate: snapshot.endsAt.addingTimeInterval(30),
                                      relevanceScore: 100)
        do {
            // pushType: nil = local updates only. No APNs server needed for
            // a rest timer; use .token only if you later add a push server.
            _ = try Activity.request(attributes: RestTimerAttributes(workoutName: workout),
                                     content: content,
                                     pushType: nil)
            return true
        } catch {
            // e.g. user disabled Live Activities, or the per-app activity
            // limit was hit. Notification fallback above still fires.
            return false
        }
    }

    func pause() async {
        guard var snapshot = currentSnapshot, !snapshot.isPaused, snapshot.remaining > 0 else { return }
        snapshot.pause()
        await RestTimerActivityController.apply(snapshot)
    }

    func resume() async {
        guard var snapshot = currentSnapshot, snapshot.isPaused else { return }
        snapshot.resume()
        await RestTimerActivityController.apply(snapshot)
    }

    func togglePause() async {
        guard let snapshot = currentSnapshot else { return }
        if snapshot.isPaused { await resume() } else { await pause() }
    }

    func addTime(_ seconds: TimeInterval) async {
        guard var snapshot = currentSnapshot else { return }
        snapshot.addTime(seconds)
        await RestTimerActivityController.apply(snapshot)
    }

    func endRest(dismissImmediately: Bool = false) async {
        await RestTimerActivityController.endAll(dismissImmediately: dismissImmediately)
    }
}
