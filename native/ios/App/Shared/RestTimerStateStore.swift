import Foundation

/// App Group shared state. The App, the widget extension (Live Activity
/// buttons) and the home-screen widget all read/write through here, because
/// each runs in its own process.
///
/// TODO: replace the placeholder group ID everywhere (this file, all
/// .entitlements files) with the App Group registered for your team,
/// e.g. "group.com.yourteam.sameerfitness".
enum AppGroup {
    static let identifier = "group.com.example.sameerfitness"
    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }

    enum Key {
        static let restSnapshot = "rest.snapshot.v1"
        static let weeklyMinutes = "widget.weeklyMinutes"
        static let weeklyGoalMinutes = "widget.weeklyGoalMinutes"
        static let streakDays = "widget.streakDays"
        static let nextWorkout = "widget.nextWorkout"
        static let pendingAction = "widget.pendingAction"
    }
}

/// Codable mirror of the running rest timer, persisted so interactive
/// Live Activity intents (pause / +15 / end) can mutate the correct state
/// even if the app was killed while the activity was on screen.
struct RestTimerSnapshot: Codable, Equatable {
    var workoutName: String
    var exerciseName: String
    var setLabel: String
    var endsAt: Date
    var isPaused: Bool
    var remainingWhenPaused: TimeInterval
    var totalSeconds: TimeInterval
    var updatedAt: Date

    var remaining: TimeInterval {
        isPaused ? remainingWhenPaused : max(0, endsAt.timeIntervalSinceNow)
    }

    var contentState: RestTimerAttributes.ContentState {
        .init(endsAt: endsAt,
              isPaused: isPaused,
              remainingWhenPaused: remainingWhenPaused,
              totalSeconds: totalSeconds,
              exerciseName: exerciseName,
              setLabel: setLabel)
    }

    mutating func pause(now: Date = Date()) {
        guard !isPaused else { return }
        remainingWhenPaused = max(0, endsAt.timeIntervalSince(now))
        isPaused = true
        updatedAt = now
    }

    mutating func resume(now: Date = Date()) {
        guard isPaused else { return }
        endsAt = now.addingTimeInterval(remainingWhenPaused)
        isPaused = false
        updatedAt = now
    }

    mutating func addTime(_ seconds: TimeInterval, now: Date = Date()) {
        if isPaused {
            remainingWhenPaused += seconds
        } else if endsAt <= now {
            // Already finished: +15 restarts a short rest from now.
            endsAt = now.addingTimeInterval(seconds)
            totalSeconds = seconds
        } else {
            endsAt = endsAt.addingTimeInterval(seconds)
            totalSeconds += seconds
        }
        updatedAt = now
    }
}

enum RestTimerStateStore {
    static func save(_ snapshot: RestTimerSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            AppGroup.defaults.set(data, forKey: AppGroup.Key.restSnapshot)
        }
    }

    static func load() -> RestTimerSnapshot? {
        guard let data = AppGroup.defaults.data(forKey: AppGroup.Key.restSnapshot) else { return nil }
        return try? JSONDecoder().decode(RestTimerSnapshot.self, from: data)
    }

    static func clear() {
        AppGroup.defaults.removeObject(forKey: AppGroup.Key.restSnapshot)
    }
}
