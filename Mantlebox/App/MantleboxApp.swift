import SwiftUI

// MARK: - MantleboxApp

@main
struct MantleboxApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)   // always dark; slideshow is black-background
        }
    }
}
