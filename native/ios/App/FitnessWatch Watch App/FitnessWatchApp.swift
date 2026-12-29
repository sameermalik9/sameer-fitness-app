import SwiftUI

/// Apple Watch companion app entry point (watchOS 10+ SwiftUI lifecycle,
/// single-target watch app — no separate WatchKit extension).
///
/// Xcode: File > New > Target > watchOS > App, name "FitnessWatch",
/// companion = App. Bundle ID must be "<app bundle ID>.watchkitapp"
/// (placeholder: com.example.sameerfitness.watchkitapp).
@main
struct FitnessWatchApp: App {
    @StateObject private var connectivity = WatchConnectivityManager.shared
    @StateObject private var workout = WatchWorkoutManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(connectivity)
                .environmentObject(workout)
                .onAppear {
                    connectivity.activate()
                }
        }
    }
}
