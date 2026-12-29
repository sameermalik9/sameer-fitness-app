import ActivityKit
import SwiftUI
import WidgetKit

/// Widget Extension target. Register in the widget bundle:
///   var body: some Widget { RestTimerLiveActivity() }
struct RestTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerAttributes.self) { context in
            // Lock Screen / banner presentation
            HStack(spacing: 12) {
                Image(systemName: "timer").font(.title2).foregroundStyle(.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Rest · \(context.attributes.workoutName)").font(.headline)
                    Text("\(context.state.exerciseName) · \(context.state.setLabel)")
                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                countdown(context.state).font(.system(size: 34, weight: .bold, design: .rounded)).monospacedDigit()
            }
            .padding()
            .activityBackgroundTint(Color.black.opacity(0.85))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded (long-press / tap)
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.workoutName, systemImage: "dumbbell.fill").font(.caption.bold())
                }
                DynamicIslandExpandedRegion(.trailing) {
                    countdown(context.state).font(.title3.bold()).monospacedDigit().foregroundStyle(.teal)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.state.exerciseName) · \(context.state.setLabel) — next set when it hits 0:00")
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(.teal)
            } compactTrailing: {
                countdown(context.state).monospacedDigit().foregroundStyle(.teal).frame(width: 44)
            } minimal: {
                Image(systemName: "timer").foregroundStyle(.teal)
            }
            .keylineTint(.teal)
        }
    }

    @ViewBuilder private func countdown(_ state: RestTimerAttributes.ContentState) -> some View {
        if state.isPaused {
            Text(timerText(state.remainingWhenPaused))
        } else {
            // System-rendered countdown: correct while locked, no app wake-ups needed.
            Text(timerInterval: Date.now...state.endsAt, countsDown: true)
        }
    }
    private func timerText(_ s: TimeInterval) -> String {
        let t = max(0, Int(s.rounded())); return "\(t / 60):\(String(format: "%02d", t % 60))"
    }
}
