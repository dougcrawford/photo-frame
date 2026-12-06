import SwiftUI
import Photos

// MARK: - PhotoDisplayView

/// Loads PHAsset images and cross-dissolves between them.
/// Supports three display modes: smart fill (subject-aware), fill (centred), and fit (letterboxed).
struct PhotoDisplayView: View {

    let asset: PHAsset
    let targetSize: CGSize
    let displayMode: DisplayMode

    // Two image layers for cross-dissolve: outgoing sits below, incoming fades in on top
    @State private var bottomImage: UIImage?
    @State private var bottomFocalPoint: CGPoint = CGPoint(x: 0.5, y: 0.5)
    @State private var topImage: UIImage?
    @State private var topFocalPoint: CGPoint = CGPoint(x: 0.5, y: 0.5)
    @State private var topOpacity: Double = 1.0

    private let transitionDuration: Double = 1.5

    var body: some View {
        ZStack {
            if let bottom = bottomImage {
                imageView(bottom, focalPoint: bottomFocalPoint)
            }
            if let top = topImage {
                imageView(top, focalPoint: topFocalPoint)
                    .opacity(topOpacity)
            }
        }
        .onAppear   { loadImage(for: asset, initial: true)  }
        .onChange(of: asset.localIdentifier) { _ in loadImage(for: asset, initial: false) }
    }

    // MARK: - Image Rendering

    @ViewBuilder
    private func imageView(_ uiImage: UIImage, focalPoint: CGPoint) -> some View {
        switch displayMode {
        case .fit:
            fitView(uiImage)
        case .fill:
            fillView(uiImage, focalPoint: CGPoint(x: 0.5, y: 0.5))
        case .smartFill:
            fillView(uiImage, focalPoint: focalPoint)
        }
    }

    /// Shows the full photo, letterboxed with black bars if aspect ratios don't match
    private func fitView(_ uiImage: UIImage) -> some View {
        Image(uiImage: uiImage)
            .resizable()
            .scaledToFit()
            .frame(width: targetSize.width, height: targetSize.height)
            .background(Color.black)  // covers letterbox areas on both layers, keeping bars black during cross-dissolve
    }

    /// Fills the container, offset so the focal point stays visible
    private func fillView(_ uiImage: UIImage, focalPoint: CGPoint) -> some View {
        let imageSize = uiImage.size
        let scale = max(
            targetSize.width / imageSize.width,
            targetSize.height / imageSize.height
        )
        let scaledW = imageSize.width * scale
        let scaledH = imageSize.height * scale
        let overflowX = scaledW - targetSize.width
        let overflowY = scaledH - targetSize.height

        // Shift so the focal point moves toward the container centre, clamped to image edges
        let rawOffsetX = (0.5 - focalPoint.x) * overflowX
        let rawOffsetY = (0.5 - focalPoint.y) * overflowY
        let offsetX = min(max(rawOffsetX, -overflowX / 2), overflowX / 2)
        let offsetY = min(max(rawOffsetY, -overflowY / 2), overflowY / 2)

        return Image(uiImage: uiImage)
            .resizable()
            .scaledToFill()
            .frame(width: targetSize.width, height: targetSize.height)
            .offset(x: offsetX, y: offsetY)
            .clipped()
    }

    // MARK: - Image Loading

    private func loadImage(for asset: PHAsset, initial: Bool) {
        let assetID = asset.localIdentifier
        let scale = UIScreen.main.scale
        let pixelSize = CGSize(
            width: targetSize.width * scale,
            height: targetSize.height * scale
        )

        Task {
            guard let loaded = await PhotosService.shared.loadImage(for: asset, targetSize: pixelSize) else { return }
            guard asset.localIdentifier == assetID else { return }

            // Analyse focal point for smart fill (runs on background actor, ~20-100ms)
            var focal = CGPoint(x: 0.5, y: 0.5)
            if displayMode == .smartFill, let cgImage = loaded.cgImage {
                // Use a downscaled copy for faster Vision analysis
                let analysisImage = downscale(cgImage, maxDimension: 1024)
                focal = await PhotoAnalysisService.shared.focalPoint(for: assetID, image: analysisImage)
            }

            if initial || topImage == nil {
                topImage = loaded
                topFocalPoint = focal
                topOpacity = 1.0
            } else {
                bottomImage = topImage
                bottomFocalPoint = topFocalPoint
                topImage = loaded
                topFocalPoint = focal
                topOpacity = 0.0
                withAnimation(.easeInOut(duration: transitionDuration)) {
                    topOpacity = 1.0
                }
            }
        }
    }

    /// Downscales a CGImage so the longest edge is at most `maxDimension` pixels.
    /// Vision analysis doesn't need full resolution and this speeds up detection.
    private func downscale(_ image: CGImage, maxDimension: Int) -> CGImage {
        let w = image.width
        let h = image.height
        guard max(w, h) > maxDimension else { return image }

        let ratio = CGFloat(maxDimension) / CGFloat(max(w, h))
        let newW = Int(CGFloat(w) * ratio)
        let newH = Int(CGFloat(h) * ratio)

        guard let ctx = CGContext(
            data: nil,
            width: newW,
            height: newH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }

        ctx.interpolationQuality = .medium
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: newW, height: newH))
        return ctx.makeImage() ?? image
    }
}
