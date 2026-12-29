import Capacitor
import UIKit

/// Capacitor bridge view controller with the local plugins registered.
///
/// Xcode setup: in Main.storyboard, set the view controller's Custom Class
/// to MainViewController (Module: App), OR delete Main.storyboard and make
/// this the window root in AppDelegate. The generated Capacitor project
/// uses the storyboard route.
class MainViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(RestTimerPlugin())
        bridge?.registerPluginInstance(FitnessNativePlugin())
    }
}
