import Photos
import UIKit

// MARK: - PhotosService

/// Wraps the Photos framework for album listing and image fetching
final class PhotosService {

    static let shared = PhotosService()
    private init() {}

    // MARK: - Authorization

    var authorizationStatus: PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    /// Requests read/write access to the Photos library
    func requestAuthorization() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    // MARK: - Albums

    /// Returns all user-created albums and smart albums that contain photos, sorted alphabetically
    func fetchAlbums() -> [PhotoAlbum] {
        var albums: [PhotoAlbum] = []

        // User albums
        let userCollections = PHAssetCollection.fetchAssetCollections(
            with: .album, subtype: .any, options: nil
        )
        userCollections.enumerateObjects { collection, _, _ in
            if let album = self.albumFrom(collection: collection) {
                albums.append(album)
            }
        }

        // Smart albums (Recents, Favourites, etc.)
        let smartCollections = PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum, subtype: .any, options: nil
        )
        smartCollections.enumerateObjects { collection, _, _ in
            if let album = self.albumFrom(collection: collection) {
                albums.append(album)
            }
        }

        // Sort the combined list alphabetically, locale-aware
        return albums.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Fetches assets for a specific album ID
    func fetchAssets(forAlbumID albumID: String) -> [PHAsset] {
        guard
            let collection = PHAssetCollection.fetchAssetCollections(
                withLocalIdentifiers: [albumID], options: nil
            ).firstObject
        else { return [] }

        return assetsFrom(collection: collection)
    }

    // MARK: - Image Loading

    /// Asynchronously loads a UIImage for a PHAsset at the given target size
    func loadImage(for asset: PHAsset, targetSize: CGSize) async -> UIImage? {
        await withCheckedContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = true
            options.isSynchronous = false

            PHImageManager.default().requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFill,
                options: options
            ) { image, info in
                // Skip degraded intermediate results
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if !isDegraded {
                    continuation.resume(returning: image)
                }
            }
        }
    }

    // MARK: - Helpers

    private func albumFrom(collection: PHAssetCollection) -> PhotoAlbum? {
        let assets = assetsFrom(collection: collection)
        guard !assets.isEmpty else { return nil }
        let name = collection.localizedTitle ?? "Untitled"
        return PhotoAlbum(id: collection.localIdentifier, name: name, assets: assets)
    }

    private func assetsFrom(collection: PHAssetCollection) -> [PHAsset] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)

        var assets: [PHAsset] = []
        let result = PHAsset.fetchAssets(in: collection, options: options)
        result.enumerateObjects { asset, _, _ in assets.append(asset) }
        return assets
    }
}
