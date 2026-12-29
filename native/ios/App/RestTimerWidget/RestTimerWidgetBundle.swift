import SwiftUI
import WidgetKit

/// Entry point of the RestTimerWidget extension target.
/// Xcode: File > New > Target > Widget Extension, name it RestTimerWidget,
/// tick "Include Live Activity", then replace the generated bundle file
/// with this one and add the Shared/ files to the target.
@main
struct RestTimerWidgetBundle: WidgetBundle {
    var body: some Widget {
        RestTimerLiveActivity()
        WeeklyMinutesWidget()
    }
}
