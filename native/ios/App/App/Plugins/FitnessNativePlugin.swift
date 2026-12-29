import Capacitor
import Foundation
import WidgetKit

/// Capacitor plugin: JS `Capacitor.Plugins.FitnessNative`
/// (wrapped by native-bridge.js). Bridges HealthKit, CloudKit, StoreKit 2,
/// WatchConnectivity and widget data to the web app. Rest timer has its
/// own plugin (RestTimerPlugin) because it is the hot path.
///
/// All methods resolve (never reject for expected states like "no iCloud
/// account") with an `ok` flag + `error` string, so JS can branch without
/// try/catch. Dates cross the bridge as ISO-8601 strings / epoch ms.
@objc(FitnessNativePlugin)
public class FitnessNativePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "FitnessNativePlugin"
    public let jsName = "FitnessNative"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "healthRequestAuthorization", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "healthSaveWorkout", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "healthSaveWeight", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "healthLatestWeight", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "healthRecentWorkouts", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cloudStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cloudSaveBackup", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cloudLoadBackup", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "storeProducts", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "storePurchase", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "storeRestore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "storeEntitlements", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "watchSendState", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "watchStatus", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "updateWidgetData", returnType: CAPPluginReturnPromise),
    ]

    private let iso = ISO8601DateFormatter()

    public override func load() {
        PhoneWatchConnectivityManager.shared.onWatchEvent = { [weak self] event in
            self?.notifyListeners("watchEvent", data: event)
        }
    }

    // MARK: - HealthKit

    @objc func healthRequestAuthorization(_ call: CAPPluginCall) {
        Task { @MainActor in
            do {
                try await HealthKitManager.shared.requestAuthorization()
                call.resolve(["ok": true,
                              "available": HealthKitManager.shared.isAvailable,
                              "canWriteWorkouts": HealthKitManager.shared.canWriteWorkouts()])
            } catch {
                call.resolve(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    /// { startISO, endISO, activity, distanceKm?, activeEnergyKcal? }
    @objc func healthSaveWorkout(_ call: CAPPluginCall) {
        guard let start = call.getString("startISO").flatMap({ iso.date(from: $0) }),
              let end = call.getString("endISO").flatMap({ iso.date(from: $0) }) else {
            call.resolve(["ok": false, "error": "startISO/endISO required (ISO-8601)."])
            return
        }
        let activity = HealthKitManager.Activity(
            rawValue: call.getString("activity") ?? "other") ?? .other
        let distanceKm = call.getDouble("distanceKm")
        let kcal = call.getDouble("activeEnergyKcal")
        Task { @MainActor in
            do {
                let uuid = try await HealthKitManager.shared.saveWorkout(
                    activity: activity, start: start, end: end,
                    distanceKm: distanceKm, activeEnergyKcal: kcal)
                call.resolve(["ok": true, "uuid": uuid])
            } catch {
                call.resolve(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    /// { pounds, dateISO? }
    @objc func healthSaveWeight(_ call: CAPPluginCall) {
        guard let pounds = call.getDouble("pounds"), pounds > 0 else {
            call.resolve(["ok": false, "error": "pounds required."])
            return
        }
        let date = call.getString("dateISO").flatMap { iso.date(from: $0) } ?? Date()
        Task { @MainActor in
            do {
                try await HealthKitManager.shared.saveWeight(pounds: pounds, date: date)
                call.resolve(["ok": true])
            } catch {
                call.resolve(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    @objc func healthLatestWeight(_ call: CAPPluginCall) {
        Task { @MainActor in
            do {
                if let reading = try await HealthKitManager.shared.latestWeight() {
                    call.resolve(["ok": true,
                                  "pounds": reading.pounds,
                                  "dateISO": iso.string(from: reading.date),
                                  "source": reading.source])
                } else {
                    // Also the expected shape when read permission was denied:
                    // iOS does not reveal read-denial. UI must handle "no data".
                    call.resolve(["ok": true, "pounds": NSNull()])
                }
            } catch {
                call.resolve(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    /// { days? }
    @objc func healthRecentWorkouts(_ call: CAPPluginCall) {
        let days = call.getInt("days") ?? 7
        Task { @MainActor in
            do {
                let workouts = try await HealthKitManager.shared.recentWorkouts(days: days)
                let list: [[String: Any]] = workouts.map { w in
                    var dict: [String: Any] = [
                        "uuid": w.uuid,
                        "activityRawValue": Int(w.activityRawValue),
                        "startISO": iso.string(from: w.start),
                        "endISO": iso.string(from: w.end),
                        "durationMinutes": w.durationMinutes,
                        "source": w.source,
                    ]
                    if let km = w.distanceKm { dict["distanceKm"] = km }
                    if let kcal = w.activeEnergyKcal { dict["activeEnergyKcal"] = kcal }
                    return dict
                }
                call.resolve(["ok": true, "workouts": list])
            } catch {
                call.resolve(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    // MARK: - CloudKit

    @objc func cloudStatus(_ call: CAPPluginCall) {
        Task { @MainActor in
            let status = await CloudSyncManager.shared.accountStatusDescription()
            call.resolve(["ok": status == "available", "status": status])
        }
    }

    /// { payload: String (backup JSON), force?: Bool }
    @objc func cloudSaveBackup(_ call: CAPPluginCall) {
        guard let payload = call.getString("payload"), !payload.isEmpty else {
            call.resolve(["ok": false, "error": "payload required."])
            return
        }
        let force = call.getBool("force") ?? false
        Task { @MainActor in
            do {
                try await CloudSyncManager.shared.saveBackup(payload: payload, force: force)
                call.resolve(["ok": true, "savedAtISO": iso.string(from: Date())])
            } catch let error as CloudSyncManager.SyncError {
                if case .conflict(let serverDate) = error {
                    call.resolve(["ok": false, "conflict": true,
                                  "serverUpdatedAtISO": iso.string(from: serverDate),
                                  "error": error.localizedDescription])
                } else {
                    call.resolve(["ok": false, "error": error.localizedDescription])
                }
            } catch {
                call.resolve(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    @objc func cloudLoadBackup(_ call: CAPPluginCall) {
        Task { @MainActor in
            do {
                let backup = try await CloudSyncManager.shared.loadBackup()
                call.resolve(["ok": true,
                              "payload": backup.payload,
                              "updatedAtISO": iso.string(from: backup.updatedAt),
                              "schemaVersion": backup.schemaVersion,
                              "deviceName": backup.deviceName])
            } catch {
                call.resolve(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    // MARK: - StoreKit 2

    @objc func storeProducts(_ call: CAPPluginCall) {
        Task { @MainActor in
            await StoreKitManager.shared.loadProducts()
            let list: [[String: Any]] = StoreKitManager.shared.products.map { product in
                ["id": product.id,
                 "displayName": product.displayName,
                 "description": product.description,
                 "displayPrice": product.displayPrice,
                 "price": NSDecimalNumber(decimal: product.price).doubleValue]
            }
            call.resolve(["ok": true, "products": list,
                          "isPro": StoreKitManager.shared.isPro])
        }
    }

    /// { productId }
    @objc func storePurchase(_ call: CAPPluginCall) {
        guard let productID = call.getString("productId") else {
            call.resolve(["ok": false, "error": "productId required."])
            return
        }
        Task { @MainActor in
            switch await StoreKitManager.shared.purchase(productID: productID) {
            case .purchased:
                call.resolve(["ok": true, "outcome": "purchased",
                              "isPro": StoreKitManager.shared.isPro])
            case .cancelled:
                call.resolve(["ok": false, "outcome": "cancelled"])
            case .pending:
                call.resolve(["ok": false, "outcome": "pending"])
            case .failed(let message):
                call.resolve(["ok": false, "outcome": "failed", "error": message])
            }
        }
    }

    @objc func storeRestore(_ call: CAPPluginCall) {
        Task { @MainActor in
            await StoreKitManager.shared.restorePurchases()
            call.resolve(["ok": true, "isPro": StoreKitManager.shared.isPro,
                          "purchasedProductIDs": Array(StoreKitManager.shared.purchasedProductIDs)])
        }
    }

    @objc func storeEntitlements(_ call: CAPPluginCall) {
        Task { @MainActor in
            await StoreKitManager.shared.refreshEntitlements()
            call.resolve(["ok": true, "isPro": StoreKitManager.shared.isPro,
                          "purchasedProductIDs": Array(StoreKitManager.shared.purchasedProductIDs)])
        }
    }

    // MARK: - Watch + widgets

    /// Arbitrary JSON-safe state dictionary, forwarded as-is to the watch.
    @objc func watchSendState(_ call: CAPPluginCall) {
        var state: [String: Any] = [:]
        for key in ["workoutName", "exerciseName", "setLabel", "nextWorkout"] {
            if let value = call.getString(key) { state[key] = value }
        }
        for key in ["setsDone", "setsTotal", "weeklyMinutes", "weeklyGoalMinutes", "streakDays"] {
            if let value = call.getInt(key) { state[key] = value }
        }
        if let value = call.getDouble("restEndsAtEpochMs") { state["restEndsAtEpochMs"] = value }
        Task { @MainActor in
            PhoneWatchConnectivityManager.shared.sendState(state)
            call.resolve(["ok": true])
        }
    }

    @objc func watchStatus(_ call: CAPPluginCall) {
        Task { @MainActor in
            let manager = PhoneWatchConnectivityManager.shared
            call.resolve(["ok": true,
                          "paired": manager.isWatchPaired,
                          "appInstalled": manager.isWatchAppInstalled,
                          "reachable": manager.isReachable])
        }
    }

    /// { weeklyMinutes, weeklyGoalMinutes, streakDays, nextWorkout }
    /// Writes the App Group values the home/Lock Screen widget reads.
    @objc func updateWidgetData(_ call: CAPPluginCall) {
        let defaults = AppGroup.defaults
        if let value = call.getInt("weeklyMinutes") {
            defaults.set(value, forKey: AppGroup.Key.weeklyMinutes)
        }
        if let value = call.getInt("weeklyGoalMinutes") {
            defaults.set(value, forKey: AppGroup.Key.weeklyGoalMinutes)
        }
        if let value = call.getInt("streakDays") {
            defaults.set(value, forKey: AppGroup.Key.streakDays)
        }
        if let value = call.getString("nextWorkout") {
            defaults.set(value, forKey: AppGroup.Key.nextWorkout)
        }
        // Consume a pending widget action ("startNextWorkout") if present.
        let pending = defaults.string(forKey: AppGroup.Key.pendingAction)
        if pending != nil {
            defaults.removeObject(forKey: AppGroup.Key.pendingAction)
        }
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve(["ok": true, "pendingAction": pending ?? NSNull()])
    }
}
