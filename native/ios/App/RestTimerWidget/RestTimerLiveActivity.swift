import ActivityKit
import SwiftUI
import WidgetKit

/// Rest-timer Live Activity: Lock Screen banner + Dynamic Island
/// (compact / expanded / minimal) + StandBy, with iOS 17 interactive
/// Pause-Resume / +15s / End buttons.
///
/// Target: RestTimerWidget extension ONLY (this file renders UI; the
/// intents it references are shared with the App target).
/// The countdown is system-rendered from the absolute endsAt date, so it
/// stays correct while locked with zero app wake-ups.
struct RestTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerAttributes.self) { context in
            // MARK: Lock Screen / banner / StandBy presentation
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(Color.teal.opacity(0.25), lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: context.state.progress)
                            .stroke(Color.teal, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: context.state.isPaused ? "pause.fill" : "timer")
                            .font(.headline)
                            .foregroundStyle(.teal)
                    }
                    .frame(width: 48, height: 48)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.isFinished
                             ? "Rest done — go!"
                             : "Rest · \(context.attributes.workoutName)")
                            .font(.headline)
                        Text("\(context.state.exerciseName) · \(context.state.setLabel)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    countdown(context.state)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(context.state.isFinished ? .green : .primary)
                }

                // Interactive buttons (iOS 17+). perform() runs in the app
                // process; see Shared/RestTimerIntents.swift.
                HStack(spacing: 10) {
                    Button(intent: PauseResumeRestIntent()) {
                        Label(context.state.isPaused ? "Resume" : "Pause",
                              systemImage: context.state.isPaused ? "play.fill" : "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.teal)

                    Button(intent: Add15SecondsRestIntent()) {
                        Label("+15s", systemImage: "goforward.15")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.teal)

                    Button(intent: EndRestIntent()) {
                        Label("Done", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                }
                .font(.subheadline.weight(.semibold))
            }
            .padding()
            .activityBackgroundTint(Color.black.opacity(0.85))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                // MARK: Expanded (long-press)
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.workoutName, systemImage: "dumbbell.fill")
                        .font(.caption.bold())
                        .foregroundStyle(.teal)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    countdown(context.state)
                        .font(.title3.bold())
                        .monospacedDigit()
                        .foregroundStyle(context.state.isFinished ? .green : .teal)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text("\(context.state.exerciseName) · \(context.state.setLabel)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 10) {
                        Button(intent: PauseResumeRestIntent()) {
                            Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.teal)
                        .accessibilityLabel(context.state.isPaused ? "Resume rest" : "Pause rest")

                        Button(intent: Add15SecondsRestIntent()) {
                            Text("+15s").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.teal)
                        .accessibilityLabel("Add 15 seconds")

                        Button(intent: EndRestIntent()) {
                            Image(systemName: "checkmark")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)
                        .accessibilityLabel("End rest")
                    }
                    .font(.subheadline.weight(.semibold))
                }
            } compactLeading: {
                Image(systemName: context.state.isPaused ? "pause.fill" : "timer")
                    .foregroundStyle(.teal)
            } compactTrailing: {
                countdown(context.state)
                    .monospacedDigit()
                    .foregroundStyle(context.state.isFinished ? .green : .teal)
                    .frame(width: 46)
            } minimal: {
                // Shown when another Live Activity is also active.
                Image(systemName: "timer")
                    .foregroundStyle(.teal)
            }
            .keylineTint(.teal)
            .widgetURL(URL(string: "sameerfitness://rest"))
        }
    }

    @ViewBuilder
    private func countdown(_ state: RestTimerAttributes.ContentState) -> some View {
        if state.isPaused {
            Text(Self.timerText(state.remainingWhenPaused))
        } else if state.isFinished {
            Text("0:00")
        } else {
            // System-rendered countdown: correct while locked/suspended.
            Text(timerInterval: Date.now...state.endsAt, countsDown: true)
        }
    }

    private static func timerText(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return "\(total / 60):\(String(format: "%02d", total % 60))"
    }
}
