import Capacitor
import Foundation

/// Capacitor plugin: JS `Capacitor.Plugins.RestTimer`
/// (wrapped by native-bridge.js as SameerNative.startRest(...) etc.).
///
/// Local plugin registration: MainViewController.capacitorDidLoad() calls
/// bridge?.registerPluginInstance(RestTimerPlugin()). No .m file needed
/// with the CAPBridgedPlugin conformance below (Capacitor 6+).
@objc(RestTimerPlugin)
public class RestTimerPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "RestTimerPlugin"
    public let jsName = "RestTimer"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "start", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "pause", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "resume", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "togglePause", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "addTime", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "end", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "status", returnType: CAPPluginReturnPromise),
    ]

    /// { seconds, workoutName, exerciseName, setLabel }
    /// Resolves { started: Bool, activitiesEnabled: Bool, endsAtEpochMs }
    /// started=false means Live Activities are off; the rest-done
    /// notification is still scheduled as the fallback.
    @objc func start(_ call: CAPPluginCall) {
        let seconds = call.getDouble("seconds") ?? 60
        let workout = call.getString("workoutName") ?? "Workout"
        let exercise = call.getString("exerciseName") ?? "Next exercise"
        let setLabel = call.getString("setLabel") ?? ""
        Task { @MainActor in
            _ = await RestTimerActivityController.requestNotificationAuthorization()
            let started = await RestTimerManager.shared.startRest(
                seconds: seconds, workout: workout, exercise: exercise, setLabel: setLabel)
            if let snapshot = RestTimerManager.shared.currentSnapshot {
                PhoneWatchConnectivityManager.shared.sendRestState(snapshot: snapshot)
            }
            self.emitState()
            call.resolve([
                "started": started,
                "activitiesEnabled": RestTimerManager.shared.areActivitiesEnabled,
                "endsAtEpochMs": Date().addingTimeInterval(seconds).timeIntervalSince1970 * 1000,
            ])
        }
    }

    @objc func pause(_ call: CAPPluginCall) {
        Task { @MainActor in
            await RestTimerManager.shared.pause()
            self.afterChange(call)
        }
    }

    @objc func resume(_ call: CAPPluginCall) {
        Task { @MainActor in
            await RestTimerManager.shared.resume()
            self.afterChange(call)
        }
    }

    @objc func togglePause(_ call: CAPPluginCall) {
        Task { @MainActor in
            await RestTimerManager.shared.togglePause()
            self.afterChange(call)
        }
    }

    /// { seconds } — may be negative to shorten, clamped by the snapshot.
    @objc func addTime(_ call: CAPPluginCall) {
        let seconds = call.getDouble("seconds") ?? 15
        Task { @MainActor in
            await RestTimerManager.shared.addTime(seconds)
            self.afterChange(call)
        }
    }

    @objc func end(_ call: CAPPluginCall) {
        Task { @MainActor in
            await RestTimerManager.shared.endRest()
            PhoneWatchConnectivityManager.shared.sendRestState(snapshot: nil)
            self.emitState()
            call.resolve(["ended": true])
        }
    }

    @objc func status(_ call: CAPPluginCall) {
        Task { @MainActor in
            call.resolve(self.stateDictionary())
        }
    }

    // MARK: - Helpers

    @MainActor
    private func afterChange(_ call: CAPPluginCall) {
        PhoneWatchConnectivityManager.shared.sendRestState(
            snapshot: RestTimerManager.shared.currentSnapshot)
        emitState()
        call.resolve(stateDictionary())
    }

    @MainActor
    private func stateDictionary() -> [String: Any] {
        let manager = RestTimerManager.shared
        guard let snapshot = manager.currentSnapshot else {
            return ["active": false, "activitiesEnabled": manager.areActivitiesEnabled]
        }
        return [
            "active": true,
            "activitiesEnabled": manager.areActivitiesEnabled,
            "workoutName": snapshot.workoutName,
            "exerciseName": snapshot.exerciseName,
            "setLabel": snapshot.setLabel,
            "isPaused": snapshot.isPaused,
            "remainingSeconds": snapshot.remaining,
            "endsAtEpochMs": snapshot.endsAt.timeIntervalSince1970 * 1000,
        ]
    }

    @MainActor
    private func emitState() {
        notifyListeners("restTimerStateChanged", data: stateDictionary())
    }
}
