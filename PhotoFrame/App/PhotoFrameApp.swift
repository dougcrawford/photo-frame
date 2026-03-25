import SwiftUI

// MARK: - PhotoFrameApp

@main
struct PhotoFrameApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)   // always dark; slideshow is black-background
        }
    }
}
