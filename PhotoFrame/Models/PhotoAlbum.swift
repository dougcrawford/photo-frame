import Photos

// MARK: - PhotoAlbum Model

/// Represents an Apple Photos album with its assets
struct PhotoAlbum: Identifiable, Equatable {
    let id: String           // PHAssetCollection localIdentifier
    let name: String
    var assets: [PHAsset]

    static func == (lhs: PhotoAlbum, rhs: PhotoAlbum) -> Bool {
        lhs.id == rhs.id
    }
}
