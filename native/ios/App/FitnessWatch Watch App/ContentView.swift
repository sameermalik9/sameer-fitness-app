import SwiftUI

/// Watch UI skeleton: current exercise/set, rest countdown with +15 / Done,
/// set check-off, heart rate, weekly minutes. State comes from the iPhone
/// via WatchConnectivityManager; buttons send events back.
struct ContentView: View {
    @EnvironmentObject private var connectivity: WatchConnectivityManager
    @EnvironmentObject private var workout: WatchWorkoutManager

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text(connectivity.workoutName)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(connectivity.exerciseName)
                    .font(.headline)
                    .multilineTextAlignment(.center)

                if !connectivity.setLabel.isEmpty {
                    Text(connectivity.setLabel)
                        .font(.subheadline)
                        .foregroundStyle(.teal)
                }

                if connectivity.setsTotal > 0 {
                    ProgressView(value: Double(connectivity.setsDone),
                                 total: Double(connectivity.setsTotal))
                        .tint(.teal)
                    Text("\(connectivity.setsDone) of \(connectivity.setsTotal) done")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                if let endsAt = connectivity.restEndsAt, endsAt > Date() || connectivity.restIsPaused {
                    restSection(endsAt: endsAt)
                } else {
                    Button {
                        connectivity.sendSetDone()
                    } label: {
                        Label("Set done", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                }

                if workout.isRunning {
                    HStack(spacing: 12) {
                        Label("\(Int(workout.heartRateBpm))", systemImage: "heart.fill")
                            .foregroundStyle(.red)
                        Label("\(Int(workout.activeEnergyKcal)) kcal", systemImage: "flame.fill")
                            .foregroundStyle(.orange)
                    }
                    .font(.caption)

                    Button("End workout", role: .destructive) {
                        Task { await workout.end() }
                    }
                    .font(.caption)
                } else {
                    Button {
                        Task { try? await workout.start() }
                    } label: {
                        Label("Start workout", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.teal)
                }

                Text("\(connectivity.weeklyMinutes) min this week")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                if !connectivity.isReachable {
                    Text("iPhone not reachable — events will sync later")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle("Fitness")
    }

    @ViewBuilder
    private func restSection(endsAt: Date) -> some View {
        VStack(spacing: 8) {
            Text("Rest")
                .font(.caption)
                .foregroundStyle(.secondary)
            if connectivity.restIsPaused {
                Text(timerText(connectivity.restRemainingSeconds))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
            } else {
                // System-rendered countdown, same trick as the Live Activity.
                Text(timerInterval: Date.now...endsAt, countsDown: true)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.teal)
            }
            HStack(spacing: 8) {
                Button("+15s") { connectivity.sendAddRestTime() }
                    .buttonStyle(.bordered)
                    .tint(.teal)
                Button(connectivity.restIsPaused ? "Resume" : "Pause") {
                    connectivity.sendTogglePauseRest()
                }
                .buttonStyle(.bordered)
                .tint(.teal)
                Button("Done") { connectivity.sendEndRest() }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
            }
            .font(.caption.weight(.semibold))
        }
    }

    private func timerText(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return "\(total / 60):\(String(format: "%02d", total % 60))"
    }
}

#Preview {
    ContentView()
        .environmentObject(WatchConnectivityManager.shared)
        .environmentObject(WatchWorkoutManager.shared)
}
