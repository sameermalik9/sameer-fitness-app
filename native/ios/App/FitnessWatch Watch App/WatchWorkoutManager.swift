import Foundation
import HealthKit

/// Watch workout session skeleton: HKWorkoutSession + HKLiveWorkoutBuilder
/// for heart rate / active energy, saved to Apple Health on finish (the
/// iPhone then reads it back via HealthKitManager.recentWorkouts).
///
/// Xcode: FitnessWatch target > Signing & Capabilities > + HealthKit.
/// Info.plist needs NSHealthShareUsageDescription /
/// NSHealthUpdateUsageDescription and WKBackgroundModes = workout-processing
/// (see Info.plist in this folder). Without the background mode the session
/// is suspended when the wrist drops.
@MainActor
final class WatchWorkoutManager: NSObject, ObservableObject {
    static let shared = WatchWorkoutManager()

    @Published private(set) var isRunning = false
    @Published private(set) var heartRateBpm: Double = 0
    @Published private(set) var activeEnergyKcal: Double = 0
    @Published private(set) var elapsedSeconds: TimeInterval = 0

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var startDate: Date?

    private override init() { super.init() }

    func requestAuthorization() async throws {
        let share: Set<HKSampleType> = [HKObjectType.workoutType()]
        let read: Set<HKObjectType> = [
            HKQuantityType(.heartRate),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.distanceWalkingRunning),
        ]
        try await store.requestAuthorization(toShare: share, read: read)
    }

    func start(activity: HKWorkoutActivityType = .traditionalStrengthTraining) async throws {
        guard !isRunning else { return }
        try await requestAuthorization()

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activity
        configuration.locationType = .indoor

        let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
        let builder = session.associatedWorkoutBuilder()
        builder.dataSource = HKLiveWorkoutDataSource(healthStore: store,
                                                     workoutConfiguration: configuration)
        session.delegate = self
        builder.delegate = self
        self.session = session
        self.builder = builder
        startDate = Date()

        session.startActivity(with: Date())
        try await builder.beginCollection(at: Date())
        isRunning = true
    }

    func pause() { session?.pause() }
    func resume() { session?.resume() }

    /// Ends the session and saves the workout to Apple Health.
    func end() async {
        guard let session, let builder else { return }
        session.end()
        do {
            try await builder.endCollection(at: Date())
            _ = try await builder.finishWorkout()
        } catch {
            // Workout discarded; the phone-side log remains the record.
        }
        self.session = nil
        self.builder = nil
        isRunning = false
        heartRateBpm = 0
    }
}

extension WatchWorkoutManager: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession,
                                    didChangeTo toState: HKWorkoutSessionState,
                                    from fromState: HKWorkoutSessionState,
                                    date: Date) {
        Task { @MainActor in
            if toState == .ended || toState == .stopped {
                self.isRunning = false
            }
            if let startDate = self.startDate {
                self.elapsedSeconds = date.timeIntervalSince(startDate)
            }
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession,
                                    didFailWithError error: Error) {
        Task { @MainActor in self.isRunning = false }
    }
}

extension WatchWorkoutManager: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder,
                                    didCollectDataOf collectedTypes: Set<HKSampleType>) {
        Task { @MainActor in
            for type in collectedTypes {
                guard let quantityType = type as? HKQuantityType,
                      let statistics = workoutBuilder.statistics(for: quantityType) else { continue }
                switch quantityType {
                case HKQuantityType(.heartRate):
                    if let bpm = statistics.mostRecentQuantity()?
                        .doubleValue(for: HKUnit.count().unitDivided(by: .minute())) {
                        self.heartRateBpm = bpm
                    }
                case HKQuantityType(.activeEnergyBurned):
                    if let kcal = statistics.sumQuantity()?.doubleValue(for: .kilocalorie()) {
                        self.activeEnergyKcal = kcal
                    }
                default:
                    break
                }
            }
            self.elapsedSeconds = workoutBuilder.elapsedTime
        }
    }
}
