import SwiftUI
import Photos

// MARK: - SlideshowView

struct SlideshowView: View {

    @StateObject private var viewModel = SlideshowViewModel()
    @Binding var showSettings: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()

                if viewModel.isBlackout {
                    // Black screen during blackout hours — nothing rendered
                    Color.black.ignoresSafeArea()
                } else {
                    photoContent(geo: geo)
                }

                // Tap-to-reveal settings button
                if viewModel.showControls {
                    settingsOverlay
                }
            }
            .contentShape(Rectangle())   // make entire area tappable
            .onTapGesture { viewModel.handleTap() }
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
    }

    // MARK: - Photo Content

    @ViewBuilder
    private func photoContent(geo: GeometryProxy) -> some View {
        if let current = viewModel.currentAsset {
            PhotoDisplayView(asset: current, targetSize: geo.size)
                .frame(width: geo.size.width, height: geo.size.height)
                .transition(.opacity)
                .id(current.localIdentifier)
                .animation(.easeInOut(duration: 1.0), value: current.localIdentifier)
        }
    }

    // MARK: - Settings Overlay

    private var settingsOverlay: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Button {
                    showSettings = true
                } label: {
                    Label("Settings", systemImage: "gearshape.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
                .padding(.trailing, 24)
                .padding(.bottom, 36)
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.3), value: viewModel.showControls)
    }
}
