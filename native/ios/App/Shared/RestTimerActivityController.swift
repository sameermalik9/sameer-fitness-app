import ActivityKit
import Foundation
#if !WIDGET_EXTENSION
import UserNotifications
#endif

/// Update/end helpers for an already-running Live Activity. Compiled into
/// BOTH the App and widget targets: Activity.request (starting) is
/// app-only and lives in RestTimerManager; update/end are used by the
/// interactive intents, whose perform() runs in the app process but whose
/// code must also compile inside the widget extension.
///
/// Xcode setup: add "WIDGET_EXTENSION" to the widget target's
/// SWIFT_ACTIVE_COMPILATION_CONDITIONS so notification scheduling (an
/// app-only API) is compiled out of the extension.
enum RestTimerActivityController {
    static let notificationID = "rest-timer-done"

    /// Push a snapshot to every running rest activity (normally exactly one)
    /// and keep the audible "rest done" notification in sync. Live
    /// Activities are silent by design, so the notification is what beeps /
    /// buzzes when the rest ends with the phone locked.
    static func apply(_ snapshot: RestTimerSnapshot) async {
        RestTimerStateStore.save(snapshot)
        let stale = snapshot.isPaused ? nil : snapshot.endsAt.addingTimeInterval(30)
        let content = ActivityContent(state: snapshot.contentState,
                                      staleDate: stale,
                                      relevanceScore: 100)
        for activity in Activity<RestTimerAttributes>.activities {
            await activity.update(content)
        }
        scheduleRestDoneNotification(for: snapshot)
    }

    static func endAll(dismissImmediately: Bool = false) async {
        RestTimerStateStore.clear()
        cancelRestDoneNotification()
        let policy: ActivityUIDismissalPolicy = dismissImmediately
            ? .immediate
            : .after(Date().addingTimeInterval(4)) // brief "done" linger
        for activity in Activity<RestTimerAttributes>.activities {
            await activity.end(nil, dismissalPolicy: policy)
        }
    }

    // MARK: - Rest-done local notification

    static func scheduleRestDoneNotification(for snapshot: RestTimerSnapshot) {
        #if !WIDGET_EXTENSION
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        guard !snapshot.isPaused else { return }
        let interval = snapshot.endsAt.timeIntervalSinceNow
        guard interval > 0.5 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Rest done"
        content.body = "Next: \(snapshot.exerciseName) · \(snapshot.setLabel)"
        content.sound = .default
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger)
        center.add(request)
        #endif
    }

    static func cancelRestDoneNotification() {
        #if !WIDGET_EXTENSION
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notificationID])
        #endif
    }

    /// Ask once, from a user action (e.g. first set checked off), never at
    /// cold launch. Returns whether notifications are authorized.
    static func requestNotificationAuthorization() async -> Bool {
        #if !WIDGET_EXTENSION
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        default:
            return false
        }
        #else
        return false
        #endif
    }
}
