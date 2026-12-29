import Foundation
import WatchConnectivity

/// iPhone side of WatchConnectivity.
///
/// Sends: current workout / rest-timer state to the Watch app
/// (applicationContext = latest-state-wins, delivered even if the watch
/// app was not running; sendMessage = immediate when reachable).
/// Receives: setDone / addRestTime / endRest events from the wrist,
/// forwarded to `onWatchEvent` (the Capacitor plugin turns them into JS
/// "watchEvent" events; RestTimerManager can also be driven directly).
///
/// The Watch companion bundle ID must be "<app bundle ID>.watchkitapp"
/// (placeholder: com.example.sameerfitness.watchkitapp).
@MainActor
final class PhoneWatchConnectivityManager: NSObject, ObservableObject {
    static let shared = PhoneWatchConnectivityManager()

    @Published private(set) var isWatchPaired = false
    @Published private(set) var isWatchAppInstalled = false
    @Published private(set) var isReachable = false

    /// Called on the main actor for every event from the watch.
    var onWatchEvent: (([String: Any]) -> Void)?

    private override init() { super.init() }

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Latest-state sync: workout name, current exercise/set, rest end time
    /// (epoch ms, 0 = no rest), weekly minutes. Safe to call often.
    func sendState(_ state: [String: Any]) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        var payload = state
        payload["sentAtEpochMs"] = Date().timeIntervalSince1970 * 1000
        try? session.updateApplicationContext(payload)
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
    }

    /// Convenience for the rest timer so the watch can buzz on the wrist.
    func sendRestState(snapshot: RestTimerSnapshot?) {
        guard let snapshot else {
            sendState(["restEndsAtEpochMs": 0, "restIsPaused": false])
            return
        }
        sendState([
            "workoutName": snapshot.workoutName,
            "exerciseName": snapshot.exerciseName,
            "setLabel": snapshot.setLabel,
            "restEndsAtEpochMs": snapshot.endsAt.timeIntervalSince1970 * 1000,
            "restIsPaused": snapshot.isPaused,
            "restRemainingSeconds": snapshot.remaining,
        ])
    }

    private func handle(event: [String: Any]) {
        // Drive the Live Activity directly for rest controls so they work
        // even if the web view has not loaded yet.
        switch event["event"] as? String {
        case "addRestTime":
            let seconds = (event["seconds"] as? NSNumber)?.doubleValue ?? 15
            Task { await RestTimerManager.shared.addTime(seconds) }
        case "endRest":
            Task { await RestTimerManager.shared.endRest() }
        case "togglePauseRest":
            Task { await RestTimerManager.shared.togglePause() }
        default:
            break // setDone etc. are handled by the web app via onWatchEvent
        }
        onWatchEvent?(event)
    }
}

extension PhoneWatchConnectivityManager: WCSessionDelegate {
    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor in
            self.isWatchPaired = session.isPaired
            self.isWatchAppInstalled = session.isWatchAppInstalled
            self.isReachable = session.isReachable
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // Required when the user switches watches: reactivate for the new one.
        WCSession.default.activate()
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.isReachable = session.isReachable }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in self.handle(event: message) }
    }

    nonisolated func session(_ session: WCSession,
                             didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        Task { @MainActor in
            self.handle(event: message)
            replyHandler(["ok": true])
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        // Queued transfers (e.g. setDone while the phone app was closed).
        Task { @MainActor in self.handle(event: userInfo) }
    }
}
