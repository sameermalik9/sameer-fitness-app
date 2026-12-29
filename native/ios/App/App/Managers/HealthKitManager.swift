import Foundation
import HealthKit

/// HealthKit read/write skeleton.
///
/// Capabilities (Xcode > App target > Signing & Capabilities):
///   + HealthKit (tick "Clinical Health Records" only if you ever need it —
///     this app does not).
/// Info.plist strings required or the app crashes on request:
///   NSHealthShareUsageDescription, NSHealthUpdateUsageDescription.
///
/// Privacy/App Review notes:
///  - Ask only for the types below, only after explaining why in-app.
///  - Health data must never go to analytics/ads, and must not be sold or
///    shared. CloudKit sync of the app's own backup is the user's private
///    iCloud; do not upload HealthKit samples to any other server.
///  - Read authorization status is intentionally not exposed by iOS:
///    a denied read looks like "no data". Design the UI for that.
@MainActor
final class HealthKitManager {
    static let shared = HealthKitManager()
    private let store = HKHealthStore()
    private init() {}

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private var workoutType: HKWorkoutType { HKObjectType.workoutType() }
    private var bodyMassType: HKQuantityType { HKQuantityType(.bodyMass) }
    private var heartRateType: HKQuantityType { HKQuantityType(.heartRate) }
    private var activeEnergyType: HKQuantityType { HKQuantityType(.activeEnergyBurned) }
    private var distanceType: HKQuantityType { HKQuantityType(.distanceWalkingRunning) }

    /// Types the app writes: finished workouts + body weight.
    private var shareTypes: Set<HKSampleType> {
        [workoutType, bodyMassType, activeEnergyType, distanceType]
    }

    /// Types the app reads: Apple Watch workouts, RENPHO/scale weight via
    /// Apple Health, heart rate and energy for summaries.
    private var readTypes: Set<HKObjectType> {
        [workoutType, bodyMassType, heartRateType, activeEnergyType, distanceType]
    }

    func requestAuthorization() async throws {
        guard isAvailable else { throw HealthKitError.unavailable }
        try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
    }

    /// Write-side status only (read status is private by design).
    func canWriteWorkouts() -> Bool {
        store.authorizationStatus(for: workoutType) == .sharingAuthorized
    }

    // MARK: - Write

    enum Activity: String {
        case strength, walk, run, cycle, swim, other
        var hkType: HKWorkoutActivityType {
            switch self {
            case .strength: return .traditionalStrengthTraining
            case .walk: return .walking
            case .run: return .running
            case .cycle: return .cycling
            case .swim: return .swimming
            case .other: return .other
            }
        }
    }

    /// Save a finished workout (e.g. a completed A/B/C session or Quick log
    /// cardio) so it appears in Apple Health / Fitness rings.
    @discardableResult
    func saveWorkout(activity: Activity,
                     start: Date,
                     end: Date,
                     distanceKm: Double? = nil,
                     activeEnergyKcal: Double? = nil) async throws -> String {
        guard isAvailable else { throw HealthKitError.unavailable }
        guard end > start else { throw HealthKitError.invalidRange }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activity.hkType
        configuration.locationType = (activity == .walk || activity == .run) ? .outdoor : .indoor

        let builder = HKWorkoutBuilder(healthStore: store,
                                       configuration: configuration,
                                       device: .local())
        try await builder.beginCollection(at: start)

        var samples: [HKSample] = []
        if let kcal = activeEnergyKcal, kcal > 0 {
            samples.append(HKQuantitySample(
                type: activeEnergyType,
                quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kcal),
                start: start, end: end))
        }
        if let km = distanceKm, km > 0 {
            samples.append(HKQuantitySample(
                type: distanceType,
                quantity: HKQuantity(unit: .meterUnit(with: .kilo), doubleValue: km),
                start: start, end: end))
        }
        if !samples.isEmpty {
            try await builder.addSamples(samples)
        }
        try await builder.addMetadata([HKMetadataKeyWorkoutBrandName: "Sameer Fitness"])
        try await builder.endCollection(at: end)
        guard let workout = try await builder.finishWorkout() else {
            throw HealthKitError.saveFailed
        }
        return workout.uuid.uuidString
    }

    /// Save a weigh-in. The web app tracks pounds; HealthKit stores kg
    /// internally and Apple Health displays in the user's locale units.
    func saveWeight(pounds: Double, date: Date = Date()) async throws {
        guard isAvailable else { throw HealthKitError.unavailable }
        let sample = HKQuantitySample(
            type: bodyMassType,
            quantity: HKQuantity(unit: .pound(), doubleValue: pounds),
            start: date, end: date)
        try await store.save(sample)
    }

    // MARK: - Read

    struct WeightReading {
        let pounds: Double
        let date: Date
        let source: String
    }

    /// Most recent body-mass sample from any source (scale, Watch, manual).
    func latestWeight() async throws -> WeightReading? {
        guard isAvailable else { throw HealthKitError.unavailable }
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: bodyMassType)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1)
        guard let sample = try await descriptor.result(for: store).first else { return nil }
        return WeightReading(
            pounds: sample.quantity.doubleValue(for: .pound()),
            date: sample.endDate,
            source: sample.sourceRevision.source.name)
    }

    struct WorkoutSummary {
        let uuid: String
        let activityRawValue: UInt
        let start: Date
        let end: Date
        let durationMinutes: Double
        let distanceKm: Double?
        let activeEnergyKcal: Double?
        let source: String
    }

    /// Workouts from the last N days (e.g. recorded on Apple Watch), for
    /// importing into Quick log / History instead of the manual sync file.
    func recentWorkouts(days: Int = 7) async throws -> [WorkoutSummary] {
        guard isAvailable else { throw HealthKitError.unavailable }
        let start = Calendar.current.date(byAdding: .day, value: -max(1, days), to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(),
                                                    options: .strictStartDate)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)],
            limit: 200)
        let workouts = try await descriptor.result(for: store)
        return workouts.map { workout in
            WorkoutSummary(
                uuid: workout.uuid.uuidString,
                activityRawValue: workout.workoutActivityType.rawValue,
                start: workout.startDate,
                end: workout.endDate,
                durationMinutes: workout.duration / 60,
                distanceKm: workout.statistics(for: distanceType)?
                    .sumQuantity()?.doubleValue(for: .meterUnit(with: .kilo)),
                activeEnergyKcal: workout.statistics(for: activeEnergyType)?
                    .sumQuantity()?.doubleValue(for: .kilocalorie()),
                source: workout.sourceRevision.source.name)
        }
    }

    enum HealthKitError: LocalizedError {
        case unavailable, invalidRange, saveFailed
        var errorDescription: String? {
            switch self {
            case .unavailable: return "Health data is not available on this device."
            case .invalidRange: return "Workout end must be after its start."
            case .saveFailed: return "HealthKit could not save the workout."
            }
        }
    }
}
