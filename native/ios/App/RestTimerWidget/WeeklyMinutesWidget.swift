import SwiftUI
import WidgetKit

/// Home Screen + Lock Screen widget skeleton: this week's minutes vs goal,
/// streak, next workout. Data comes from the App Group values written by
/// FitnessNativePlugin.updateWidgetData (JS: SameerNative.updateWidgetData).
///
/// Target: RestTimerWidget extension (same extension as the Live Activity;
/// one widget extension can vend both).
struct WeeklyMinutesEntry: TimelineEntry {
    let date: Date
    let weeklyMinutes: Int
    let weeklyGoalMinutes: Int
    let streakDays: Int
    let nextWorkout: String

    var progress: Double {
        guard weeklyGoalMinutes > 0 else { return 0 }
        return min(1, Double(weeklyMinutes) / Double(weeklyGoalMinutes))
    }

    static var placeholder: WeeklyMinutesEntry {
        WeeklyMinutesEntry(date: Date(), weeklyMinutes: 90, weeklyGoalMinutes: 150,
                           streakDays: 3, nextWorkout: "Workout B")
    }

    static func current() -> WeeklyMinutesEntry {
        let defaults = AppGroup.defaults
        return WeeklyMinutesEntry(
            date: Date(),
            weeklyMinutes: defaults.integer(forKey: AppGroup.Key.weeklyMinutes),
            weeklyGoalMinutes: max(1, defaults.integer(forKey: AppGroup.Key.weeklyGoalMinutes)),
            streakDays: defaults.integer(forKey: AppGroup.Key.streakDays),
            nextWorkout: defaults.string(forKey: AppGroup.Key.nextWorkout) ?? "Quick log")
    }
}

struct WeeklyMinutesProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeeklyMinutesEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (WeeklyMinutesEntry) -> Void) {
        completion(context.isPreview ? .placeholder : .current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WeeklyMinutesEntry>) -> Void) {
        // Refresh hourly as a backstop (week rollover Sunday night); the app
        // also calls WidgetCenter.reloadAllTimelines() after every log.
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
        completion(Timeline(entries: [.current()], policy: .after(next)))
    }
}

struct WeeklyMinutesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WeeklyMinutesWidget", provider: WeeklyMinutesProvider()) { entry in
            WeeklyMinutesView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Weekly minutes")
        .description("This week's workout minutes, streak, and next workout.")
        .supportedFamilies([.systemSmall, .systemMedium,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct WeeklyMinutesView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WeeklyMinutesEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: entry.progress) {
                Image(systemName: "figure.strengthtraining.traditional")
            } currentValueLabel: {
                Text("\(entry.weeklyMinutes)")
            }
            .gaugeStyle(.accessoryCircularCapacity)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label("\(entry.weeklyMinutes) / \(entry.weeklyGoalMinutes) min",
                      systemImage: "timer")
                    .font(.headline)
                Text("Next: \(entry.nextWorkout)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .accessoryInline:
            Label("\(entry.weeklyMinutes) min this week", systemImage: "timer")
        case .systemMedium:
            HStack(spacing: 16) {
                ring(size: 84)
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(entry.weeklyMinutes) of \(entry.weeklyGoalMinutes) min")
                        .font(.headline)
                    Label("\(entry.streakDays)-day streak", systemImage: "flame.fill")
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                    Text("Next: \(entry.nextWorkout)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    // iOS 17 interactive widget button: records the action
                    // in the App Group and opens the app.
                    Button(intent: StartNextWorkoutIntent()) {
                        Label("Start \(entry.nextWorkout)", systemImage: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                    .font(.subheadline.weight(.semibold))
                }
                Spacer()
            }
        default: // systemSmall
            VStack(spacing: 8) {
                ring(size: 72)
                Text("Next: \(entry.nextWorkout)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private func ring(size: CGFloat) -> some View {
        ZStack {
            Circle().stroke(Color.teal.opacity(0.25), lineWidth: 8)
            Circle()
                .trim(from: 0, to: entry.progress)
                .stroke(Color.teal, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(entry.weeklyMinutes)")
                    .font(.title3.bold())
                    .monospacedDigit()
                Text("min")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel("\(entry.weeklyMinutes) of \(entry.weeklyGoalMinutes) minutes this week")
    }
}
