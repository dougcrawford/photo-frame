import SwiftUI
import Photos

// MARK: - PhotoDisplayView

/// Loads and displays a single PHAsset image, scaled to fill available space
struct PhotoDisplayView: View {

    let asset: PHAsset
    let targetSize: CGSize

    @State private var image: UIImage?
    @State private var loadedAssetID: String?

    var body: some View {
        GeometryReader { geo in
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    Color.black   // placeholder while loading
                }
            }
            .onAppear { loadIfNeeded(size: geo.size) }
            .onChange(of: asset.localIdentifier) { loadIfNeeded(size: geo.size) }
        }
    }

    // MARK: - Private

    private func loadIfNeeded(size: CGSize) {
        guard asset.localIdentifier != loadedAssetID else { return }
        loadedAssetID = asset.localIdentifier
        image = nil

        let scale = UIScreen.main.scale
        let pixelSize = CGSize(
            width: size.width * scale,
            height: size.height * scale
        )

        Task {
            let loaded = await PhotosService.shared.loadImage(for: asset, targetSize: pixelSize)
            // Only apply if the asset hasn't changed while we were loading
            if asset.localIdentifier == loadedAssetID {
                image = loaded
            }
        }
    }
}
