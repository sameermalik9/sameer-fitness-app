import CloudKit
import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// iCloud / CloudKit sync skeleton.
///
/// Model: ONE record in the user's PRIVATE CloudKit database holding the
/// app's existing single-file backup JSON as a CKAsset. This matches the
/// web app's export/import format, needs no server and no account system,
/// and survives a lost phone. Conflict policy is last-write-wins with an
/// explicit conflict error so the UI can ask before overwriting a newer
/// backup from another device.
///
/// Xcode setup:
///   Signing & Capabilities > + iCloud > tick "CloudKit" and select/create
///   the container (placeholder: iCloud.com.example.sameerfitness — replace
///   in App.entitlements and below). Also tick "Key-value storage" if you
///   use the settings helpers at the bottom.
///   + Background Modes > Remote notifications (for subscription pushes).
/// CloudKit Console: deploy the schema (record type FitnessBackup with
/// fields payloadAsset/updatedAt/schemaVersion/deviceName) to Production
/// before App Store release, or sync silently fails for real users.
@MainActor
final class CloudSyncManager {
    static let shared = CloudSyncManager()

    /// TODO: replace with your real iCloud container identifier.
    static let containerIdentifier = "iCloud.com.example.sameerfitness"

    private let container: CKContainer
    private var database: CKDatabase { container.privateCloudDatabase }

    private let recordType = "FitnessBackup"
    private let recordID = CKRecord.ID(recordName: "primary-fitness-backup")

    private init() {
        container = CKContainer(identifier: Self.containerIdentifier)
    }

    enum SyncError: LocalizedError {
        case iCloudUnavailable(String)
        case noBackup
        case conflict(serverUpdatedAt: Date)
        case payloadTooLarge

        var errorDescription: String? {
            switch self {
            case .iCloudUnavailable(let why): return "iCloud unavailable: \(why)"
            case .noBackup: return "No iCloud backup found yet."
            case .conflict(let date):
                return "A newer backup from another device exists (\(date))."
            case .payloadTooLarge:
                return "Backup is too large for a single CloudKit record asset."
            }
        }
    }

    struct BackupInfo {
        let payload: String
        let updatedAt: Date
        let schemaVersion: Int
        let deviceName: String
    }

    /// "available", or a human-readable reason (not signed in, restricted…).
    func accountStatusDescription() async -> String {
        do {
            switch try await container.accountStatus() {
            case .available: return "available"
            case .noAccount: return "not signed in to iCloud"
            case .restricted: return "iCloud restricted on this device"
            case .couldNotDetermine: return "could not determine iCloud status"
            case .temporarilyUnavailable: return "iCloud temporarily unavailable"
            @unknown default: return "unknown iCloud status"
            }
        } catch {
            return "iCloud status error: \(error.localizedDescription)"
        }
    }

    private func requireAccount() async throws {
        let status = try await container.accountStatus()
        guard status == .available else {
            throw SyncError.iCloudUnavailable(await accountStatusDescription())
        }
    }

    /// Upload the backup JSON. Throws .conflict if the server copy is newer
    /// than `clientUpdatedAt` and `force` is false.
    func saveBackup(payload: String,
                    schemaVersion: Int = 1,
                    clientUpdatedAt: Date = Date(),
                    force: Bool = false) async throws {
        try await requireAccount()
        let data = Data(payload.utf8)
        // CKAsset ceiling is ~250 MB; a fitness backup should be far under
        // 10 MB. Guard anyway so a corrupt export cannot wedge sync.
        guard data.count < 50_000_000 else { throw SyncError.payloadTooLarge }

        let record: CKRecord
        if let existing = try? await database.record(for: recordID) {
            if !force,
               let serverUpdatedAt = existing["updatedAt"] as? Date,
               serverUpdatedAt > clientUpdatedAt {
                throw SyncError.conflict(serverUpdatedAt: serverUpdatedAt)
            }
            record = existing
        } else {
            record = CKRecord(recordType: recordType, recordID: recordID)
        }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("fitness-backup-\(UUID().uuidString).json")
        try data.write(to: tempURL, options: .atomic)
        defer { try? FileManager.default.removeItem(at: tempURL) }

        record["payloadAsset"] = CKAsset(fileURL: tempURL)
        record["updatedAt"] = clientUpdatedAt as CKRecordValue
        record["schemaVersion"] = schemaVersion as CKRecordValue
        record["deviceName"] = deviceName() as CKRecordValue

        _ = try await database.save(record)
    }

    func loadBackup() async throws -> BackupInfo {
        try await requireAccount()
        let record: CKRecord
        do {
            record = try await database.record(for: recordID)
        } catch let error as CKError where error.code == .unknownItem {
            throw SyncError.noBackup
        }
        guard let asset = record["payloadAsset"] as? CKAsset,
              let fileURL = asset.fileURL,
              let data = try? Data(contentsOf: fileURL),
              let payload = String(data: data, encoding: .utf8) else {
            throw SyncError.noBackup
        }
        return BackupInfo(
            payload: payload,
            updatedAt: (record["updatedAt"] as? Date) ?? .distantPast,
            schemaVersion: (record["schemaVersion"] as? Int) ?? 1,
            deviceName: (record["deviceName"] as? String) ?? "unknown device")
    }

    /// Optional: silent-push subscription so other devices learn about a new
    /// backup. Requires Background Modes > Remote notifications and push
    /// handling in AppDelegate. Safe to skip for v1 (sync on launch).
    func registerBackupSubscription() async throws {
        try await requireAccount()
        let subscription = CKQuerySubscription(
            recordType: recordType,
            predicate: NSPredicate(value: true),
            subscriptionID: "fitness-backup-changes",
            options: [.firesOnRecordCreation, .firesOnRecordUpdate])
        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true // silent push, no alert
        subscription.notificationInfo = info
        _ = try await database.save(subscription)
    }

    private func deviceName() -> String {
        #if canImport(UIKit)
        return UIDevice.current.name
        #else
        return "iPhone"
        #endif
    }

    // MARK: - Small settings via iCloud key-value store (<= 1 MB total)

    /// For tiny preferences only (units, rest seconds, theme) — never the
    /// workout history. Needs the ubiquity-kvstore entitlement.
    func saveSetting(_ value: String, forKey key: String) {
        NSUbiquitousKeyValueStore.default.set(value, forKey: key)
        NSUbiquitousKeyValueStore.default.synchronize()
    }

    func setting(forKey key: String) -> String? {
        NSUbiquitousKeyValueStore.default.string(forKey: key)
    }
}
