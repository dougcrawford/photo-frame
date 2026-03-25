import SwiftUI
import Photos

// MARK: - ContentView (Router)

/// Top-level view that routes between the slideshow and settings screens
struct ContentView: View {

    @State private var hasAlbumSelected: Bool
    @State private var showSettings: Bool
    @State private var authStatus: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)

    init() {
        let albumPicked = SettingsService.shared.load().selectedAlbumID != nil
        // On first launch (no album), open settings immediately so that
        // pressing Done is a real true→false transition on showSettings.
        _hasAlbumSelected = State(initialValue: albumPicked)
        _showSettings     = State(initialValue: !albumPicked)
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
        // Re-read album state whenever settings closes, so the router
        // picks up any album selection made during that session.
        .onChange(of: showSettings) { _, isShowing in
            if !isShowing {
                hasAlbumSelected = SettingsService.shared.load().selectedAlbumID != nil
            }
        }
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
