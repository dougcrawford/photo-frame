import UIKit

// MARK: - AppDelegate

/// Minimal AppDelegate; screen-on management is handled in SlideshowViewModel
final class AppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Restore screen-on preference from saved settings on launch
        let settings = SettingsService.shared.load()
        application.isIdleTimerDisabled = settings.keepDisplayOn && !settings.isBlackout()
        return true
    }
}
