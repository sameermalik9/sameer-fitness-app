import ActivityKit
import AppIntents
import Foundation

/// Interactive Live Activity buttons (iOS 17+).
///
/// These intents are referenced by Button(intent:) in the widget extension,
/// so this file must be a member of BOTH the App and RestTimerWidget
/// targets. LiveActivityIntent.perform() is executed by the system in the
/// APP's process, which is why updating the activity and scheduling the
/// notification from here works even though the button lives in the
/// Dynamic Island / Lock Screen.
///
/// State is read from the App Group store (RestTimerStateStore) rather than
/// from the activity, so the buttons still do the right thing if the app
/// was killed and relaunched by the intent.

struct PauseResumeRestIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Pause or resume rest"
    static var description = IntentDescription("Pauses the rest countdown, or resumes it if paused.")

    func perform() async throws -> some IntentResult {
        guard var snapshot = RestTimerStateStore.load() else { return .result() }
        if snapshot.isPaused {
            snapshot.resume()
        } else if snapshot.remaining > 0 {
            snapshot.pause()
        } else {
            return .result() // already finished; nothing to pause
        }
        await RestTimerActivityController.apply(snapshot)
        return .result()
    }
}

struct Add15SecondsRestIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Add 15 seconds of rest"
    static var description = IntentDescription("Adds 15 seconds to the rest countdown.")

    func perform() async throws -> some IntentResult {
        guard var snapshot = RestTimerStateStore.load() else { return .result() }
        snapshot.addTime(15)
        await RestTimerActivityController.apply(snapshot)
        return .result()
    }
}

struct EndRestIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "End rest"
    static var description = IntentDescription("Ends the rest timer and dismisses the Live Activity.")

    func perform() async throws -> some IntentResult {
        await RestTimerActivityController.endAll(dismissImmediately: true)
        return .result()
    }
}

/// Home-screen widget button (iOS 17 interactive widgets). Runs in the
/// widget extension process, so it only records the intent in the App
/// Group; the app consumes it on next launch/foreground (see
/// FitnessNativePlugin "pendingAction" handling note in native/README.md).
struct StartNextWorkoutIntent: AppIntent {
    static var title: LocalizedStringResource = "Start next workout"
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        AppGroup.defaults.set("startNextWorkout", forKey: AppGroup.Key.pendingAction)
        return .result()
    }
}
