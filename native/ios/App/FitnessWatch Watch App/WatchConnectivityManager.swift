import Foundation
import WatchConnectivity
import WatchKit

/// Watch side of WatchConnectivity. Receives workout/rest state from the
/// iPhone (applicationContext + live messages), sends setDone / rest
/// controls back, and buzzes the wrist when rest ends.
@MainActor
final class WatchConnectivityManager: NSObject, ObservableObject {
    static let shared = WatchConnectivityManager()

    @Published private(set) var workoutName = "Workout"
    @Published private(set) var exerciseName = "Open the iPhone app"
    @Published private(set) var setLabel = ""
    @Published private(set) var setsDone = 0
    @Published private(set) var setsTotal = 0
    @Published private(set) var weeklyMinutes = 0
    @Published private(set) var restEndsAt: Date?
    @Published private(set) var restIsPaused = false
    @Published private(set) var restRemainingSeconds: TimeInterval = 0
    @Published private(set) var isReachable = false

    private var restEndTimer: Timer?
    private override init() { super.init() }

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
        // State sent while the watch app was closed:
        apply(session.receivedApplicationContext)
    }

    // MARK: - Sending to iPhone

    /// Immediate if reachable, otherwise queued (transferUserInfo) so a
    /// set checked off in a dead zone still lands in History later.
    func sendEvent(_ event: [String: Any]) {
        let session = WCSession.default
        var payload = event
        payload["sentAtEpochMs"] = Date().timeIntervalSince1970 * 1000
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil) { _ in
                session.transferUserInfo(payload)
            }
        } else {
            session.transferUserInfo(payload)
        }
    }

    func sendSetDone() {
        WKInterfaceDevice.current().play(.success)
        sendEvent(["event": "setDone",
                   "exerciseName": exerciseName,
                   "setLabel": setLabel])
    }

    func sendAddRestTime(seconds: Int = 15) {
        sendEvent(["event": "addRestTime", "seconds": seconds])
        // Optimistic local update; phone confirms with fresh state.
        if let endsAt = restEndsAt, !restIsPaused {
            restEndsAt = endsAt.addingTimeInterval(TimeInterval(seconds))
            scheduleRestEndHaptic()
        } else if restIsPaused {
            restRemainingSeconds += TimeInterval(seconds)
        }
    }

    func sendEndRest() {
        sendEvent(["event": "endRest"])
        restEndsAt = nil
        restEndTimer?.invalidate()
    }

    func sendTogglePauseRest() {
        sendEvent(["event": "togglePauseRest"])
    }

    // MARK: - Receiving from iPhone

    private func apply(_ state: [String: Any]) {
        if let value = state["workoutName"] as? String { workoutName = value }
        if let value = state["exerciseName"] as? String { exerciseName = value }
        if let value = state["setLabel"] as? String { setLabel = value }
        if let value = (state["setsDone"] as? NSNumber)?.intValue { setsDone = value }
        if let value = (state["setsTotal"] as? NSNumber)?.intValue { setsTotal = value }
        if let value = (state["weeklyMinutes"] as? NSNumber)?.intValue { weeklyMinutes = value }
        if let value = state["restIsPaused"] as? Bool { restIsPaused = value }
        if let value = (state["restRemainingSeconds"] as? NSNumber)?.doubleValue {
            restRemainingSeconds = value
        }
        if let epochMs = (state["restEndsAtEpochMs"] as? NSNumber)?.doubleValue {
            restEndsAt = epochMs > 0 ? Date(timeIntervalSince1970: epochMs / 1000) : nil
            scheduleRestEndHaptic()
        }
    }

    /// Wrist buzz at rest end. Only fires while the watch app is running /
    /// in a workout session; for guaranteed delivery the phone's local
    /// notification remains the source of truth.
    private func scheduleRestEndHaptic() {
        restEndTimer?.invalidate()
        guard let endsAt = restEndsAt, !restIsPaused else { return }
        let interval = endsAt.timeIntervalSinceNow
        guard interval > 0 else { return }
        restEndTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { _ in
            Task { @MainActor in
                WKInterfaceDevice.current().play(.notification)
            }
        }
    }
}

extension WatchConnectivityManager: WCSessionDelegate {
    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor in
            self.isReachable = session.isReachable
            self.apply(session.receivedApplicationContext)
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.isReachable = session.isReachable }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in self.apply(message) }
    }

    nonisolated func session(_ session: WCSession,
                             didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in self.apply(applicationContext) }
    }
}
