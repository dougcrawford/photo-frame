import SwiftUI
import Photos

// MARK: - PhotoDisplayView

/// Loads PHAsset images and cross-dissolves between them.
/// Holds UIImage values directly so the outgoing image is always
/// available in memory — no reload flash during transitions.
struct PhotoDisplayView: View {

    let asset: PHAsset
    let targetSize: CGSize

    // Two image layers for cross-dissolve: outgoing sits below, incoming fades in on top
    @State private var bottomImage: UIImage?
    @State private var topImage: UIImage?
    @State private var topOpacity: Double = 1.0

    private let transitionDuration: Double = 1.5

    var body: some View {
        ZStack {
            if let bottom = bottomImage {
                imageView(bottom)
            }
            if let top = topImage {
                imageView(top)
                    .opacity(topOpacity)
            }
        }
        .onAppear   { loadImage(for: asset, initial: true)  }
        .onChange(of: asset.localIdentifier) { loadImage(for: asset, initial: false) }
    }

    // MARK: - Private

    @ViewBuilder
    private func imageView(_ uiImage: UIImage) -> some View {
        Image(uiImage: uiImage)
            .resizable()
            .scaledToFill()
            .frame(width: targetSize.width, height: targetSize.height)
            .clipped()
    }

    private func loadImage(for asset: PHAsset, initial: Bool) {
        let assetID = asset.localIdentifier
        let scale = UIScreen.main.scale
        let pixelSize = CGSize(
            width: targetSize.width * scale,
            height: targetSize.height * scale
        )

        Task {
            guard let loaded = await PhotosService.shared.loadImage(for: asset, targetSize: pixelSize) else { return }
            // Discard result if the asset changed while we were loading
            guard asset.localIdentifier == assetID else { return }

            if initial || topImage == nil {
                // First image: show immediately, no transition
                topImage = loaded
                topOpacity = 1.0
            } else {
                // Subsequent images: cross-dissolve using already-in-memory UIImages
                bottomImage = topImage   // outgoing — no reload needed
                topImage = loaded        // incoming — start transparent
                topOpacity = 0.0
                withAnimation(.easeInOut(duration: transitionDuration)) {
                    topOpacity = 1.0
                }
            }
        }
    }
}
