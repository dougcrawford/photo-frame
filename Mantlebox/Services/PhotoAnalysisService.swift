import Vision
import UIKit

// MARK: - PhotoAnalysisService

/// Detects the focal point (subject) of a photo using Vision framework.
/// Tries face detection first (fast, ~20ms), falls back to attention saliency (~100ms),
/// then defaults to center if neither yields results.
actor PhotoAnalysisService {

    static let shared = PhotoAnalysisService()
    private init() {}

    // Session-level cache keyed by PHAsset localIdentifier
    private var cache: [String: CGPoint] = [:]

    /// Returns the focal point for an image in normalised UIKit coordinates (0…1, top-left origin).
    /// Results are cached per asset ID for the lifetime of the app session.
    func focalPoint(for assetID: String, image: CGImage) -> CGPoint {
        if let cached = cache[assetID] {
            return cached
        }
        let point = computeFocalPoint(image: image)
        cache[assetID] = point
        return point
    }

    func clearCache() {
        cache.removeAll()
    }

    // MARK: - Private

    private func computeFocalPoint(image: CGImage) -> CGPoint {
        // Try faces first — fast and high-confidence
        if let faceCenter = detectFacesCenter(in: image) {
            return faceCenter
        }
        // Fall back to attention saliency — works on any content
        if let salientCenter = detectSalientCenter(in: image) {
            return salientCenter
        }
        // Default: center of image
        return CGPoint(x: 0.5, y: 0.5)
    }

    private func detectFacesCenter(in image: CGImage) -> CGPoint? {
        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
        try? handler.perform([request])
        guard let faces = request.results, !faces.isEmpty else { return nil }

        // Weighted average of face centres, larger faces weighted more (closer = more important)
        var weightedX: CGFloat = 0
        var weightedY: CGFloat = 0
        var totalWeight: CGFloat = 0
        for face in faces {
            let box = face.boundingBox
            let weight = box.width * box.height
            weightedX += box.midX * weight
            weightedY += box.midY * weight
            totalWeight += weight
        }
        guard totalWeight > 0 else { return nil }
        let visionPt = CGPoint(x: weightedX / totalWeight, y: weightedY / totalWeight)
        // Vision uses bottom-left origin; convert to UIKit top-left origin
        return CGPoint(x: visionPt.x, y: 1.0 - visionPt.y)
    }

    private func detectSalientCenter(in image: CGImage) -> CGPoint? {
        let request = VNGenerateAttentionBasedSaliencyImageRequest()
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
        try? handler.perform([request])
        guard let observation = request.results?.first,
              let rect = observation.salientObjects?.first?.boundingBox else {
            return nil
        }
        return CGPoint(x: rect.midX, y: 1.0 - rect.midY)
    }
}
