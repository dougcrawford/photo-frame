import SwiftUI
import Photos

// MARK: - ContentView (Router)

/// Top-level view that routes between the slideshow and settings screens
struct ContentView: View {

    // Start with settings open if no album has been chosen yet, so that
    // pressing Done transitions true→false and triggers a re-render.
    @State private var showSettings: Bool = SettingsService.shared.load().selectedAlbumID == nil
    @State private var authStatus: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)

    private var hasAlbumSelected: Bool {
        SettingsService.shared.load().selectedAlbumID != nil
    }

    var body: some View {
        Group {
            switch authStatus {
            case .denied, .restricted:
                permissionDeniedView

            default:
                if hasAlbumSelected && !showSettings {
                    SlideshowView(showSettings: $showSettings)
                        .ignoresSafeArea()
                } else {
                    SettingsView(showSettings: $showSettings)
                }
            }
        }
        .task { await requestAuthIfNeeded() }
    }

    // MARK: - Permission

    private func requestAuthIfNeeded() async {
        if authStatus == .notDetermined {
            authStatus = await PhotosService.shared.requestAuthorization()
        }
    }

    private var permissionDeniedView: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.fill.on.rectangle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text("Photos Access Required")
                .font(.title2).fontWeight(.semibold)

            Text("This app needs access to your Photos library to display a slideshow.\n\nPlease go to Settings → Privacy & Security → Photos and allow access for Photo Frame.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 40)

            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
