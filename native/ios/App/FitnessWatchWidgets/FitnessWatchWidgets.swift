import SwiftUI
import WidgetKit

/// Watch face complication skeleton (WidgetKit on watchOS): weekly minutes
/// ring. Reads the watch-side App Group values; WatchConnectivityManager
/// should mirror weeklyMinutes into the group defaults when state arrives
/// (one line — see native/README.md), then reload timelines.
///
/// Xcode: File > New > Target > watchOS > Widget Extension,
/// name "FitnessWatchWidgets", embed in FitnessWatch.
/// Bundle ID: <watch bundle ID>.FitnessWatchWidgets
/// (placeholder: com.example.sameerfitness.watchkitapp.FitnessWatchWidgets).
struct WatchMinutesEntry: TimelineEntry {
    let date: Date
    let weeklyMinutes: Int
    let weeklyGoalMinutes: Int

    var progress: Double {
        guard weeklyGoalMinutes > 0 else { return 0 }
        return min(1, Double(weeklyMinutes) / Double(weeklyGoalMinutes))
    }
}

struct WatchMinutesProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchMinutesEntry {
        WatchMinutesEntry(date: Date(), weeklyMinutes: 90, weeklyGoalMinutes: 150)
    }

    func getSnapshot(in context: Context, completion: @escaping (WatchMinutesEntry) -> Void) {
        completion(current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchMinutesEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
        completion(Timeline(entries: [current()], policy: .after(next)))
    }

    private func current() -> WatchMinutesEntry {
        // Same group ID as the iPhone side; containers are per-device.
        let defaults = UserDefaults(suiteName: "group.com.example.sameerfitness") ?? .standard
        return WatchMinutesEntry(
            date: Date(),
            weeklyMinutes: defaults.integer(forKey: "widget.weeklyMinutes"),
            weeklyGoalMinutes: max(1, defaults.integer(forKey: "widget.weeklyGoalMinutes")))
    }
}

struct FitnessWatchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FitnessWatchWidget", provider: WatchMinutesProvider()) { entry in
            WatchMinutesView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Weekly minutes")
        .description("This week's workout minutes.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner,
                            .accessoryRectangular, .accessoryInline])
    }
}

struct WatchMinutesView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchMinutesEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label("\(entry.weeklyMinutes) / \(entry.weeklyGoalMinutes) min",
                      systemImage: "timer")
                    .font(.headline)
                ProgressView(value: entry.progress)
                    .tint(.teal)
            }
        case .accessoryInline:
            Label("\(entry.weeklyMinutes) min this week", systemImage: "timer")
        default: // circular / corner
            Gauge(value: entry.progress) {
                Image(systemName: "figure.strengthtraining.traditional")
            } currentValueLabel: {
                Text("\(entry.weeklyMinutes)")
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(.teal)
        }
    }
}

@main
struct FitnessWatchWidgetsBundle: WidgetBundle {
    var body: some Widget {
        FitnessWatchWidget()
    }
}
