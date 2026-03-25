import SwiftUI
import Photos

// MARK: - SlideshowView

struct SlideshowView: View {

    @StateObject private var viewModel = SlideshowViewModel()
    @Binding var showSettings: Bool

    // Cross-dissolve state: outgoing image sits below; incoming fades in on top
    @State private var bottomAsset: PHAsset?
    @State private var topAsset: PHAsset?
    @State private var topOpacity: Double = 1.0

    private let transitionDuration: Double = 1.5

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
        .onChange(of: viewModel.currentAsset) { _, newAsset in
            crossDissolve(to: newAsset)
        }
    }

    // MARK: - Photo Content

    @ViewBuilder
    private func photoContent(geo: GeometryProxy) -> some View {
        ZStack {
            // Outgoing image sits underneath and becomes visible as the top fades in
            if let bottom = bottomAsset {
                PhotoDisplayView(asset: bottom, targetSize: geo.size)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            // Incoming image fades in on top
            if let top = topAsset {
                PhotoDisplayView(asset: top, targetSize: geo.size)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .opacity(topOpacity)
            }
        }
    }

    // MARK: - Cross-Dissolve

    private func crossDissolve(to newAsset: PHAsset?) {
        guard let newAsset else { return }

        // Place the current visible image as the bottom layer
        bottomAsset = topAsset ?? newAsset
        // Put the incoming image on top, fully transparent
        topAsset = newAsset
        topOpacity = 0.0

        // Animate the top layer to fully opaque — produces a true cross-dissolve
        withAnimation(.easeInOut(duration: transitionDuration)) {
            topOpacity = 1.0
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
