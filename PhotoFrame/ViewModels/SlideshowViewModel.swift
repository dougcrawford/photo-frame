import Foundation
import Photos
import SwiftUI
import Combine

// MARK: - SlideshowViewModel

@MainActor
final class SlideshowViewModel: ObservableObject {

    // MARK: - Published State

    @Published var currentAsset: PHAsset?
    @Published var nextAsset: PHAsset?       // pre-loaded for side-by-side layout
    @Published var isBlackout = false
    @Published var showControls = false      // tap-to-reveal settings button

    // MARK: - Private

    private var assets: [PHAsset] = []
    private var currentIndex = 0
    private var slideshowTimer: Task<Void, Never>?
    private var blackoutCheckTimer: Task<Void, Never>?
    private var controlHideTask: Task<Void, Never>?
    private var settings: AppSettings

    private let photosService = PhotosService.shared
    private let settingsService = SettingsService.shared

    // MARK: - Init / Lifecycle

    init() {
        self.settings = settingsService.load()
    }

    /// Call when the slideshow view appears
    func start() {
        reloadSettings()
        loadAlbum()
        startBlackoutMonitor()
    }

    /// Call when the slideshow view disappears or app backgrounds
    func stop() {
        slideshowTimer?.cancel()
        blackoutCheckTimer?.cancel()
        controlHideTask?.cancel()
    }

    // MARK: - Settings Reload

    func reloadSettings() {
        settings = settingsService.load()
        applyScreenOnSetting()
    }

    // MARK: - Album Loading

    private func loadAlbum() {
        guard let albumID = settings.selectedAlbumID else { return }
        assets = photosService.fetchAssets(forAlbumID: albumID)
            .filter { $0.pixelWidth > 0 }   // skip any corrupt/inaccessible assets
        guard !assets.isEmpty else { return }
        currentIndex = 0
        advanceSlideshow()
    }

    // MARK: - Slideshow Loop

    private func advanceSlideshow() {
        slideshowTimer?.cancel()
        slideshowTimer = Task {
            while !Task.isCancelled {
                // Check blackout before showing each photo
                let inBlackout = settings.isBlackout()
                isBlackout = inBlackout
                applyScreenOnSetting()

                if inBlackout {
                    // During blackout: check again in 30 seconds
                    try? await Task.sleep(for: .seconds(30))
                    continue
                }

                // Pick current and next asset
                guard !assets.isEmpty else {
                    try? await Task.sleep(for: .seconds(5))
                    continue
                }

                currentAsset = assets[currentIndex]
                // Peek at next asset for potential side-by-side use
                let nextIndex = (currentIndex + 1) % assets.count
                nextAsset = assets.count > 1 ? assets[nextIndex] : nil

                // Wait for the configured interval
                let interval = settings.resolvedInterval
                try? await Task.sleep(for: .seconds(interval))

                if Task.isCancelled { break }

                // Advance index, wrapping around
                currentIndex = nextIndex
            }
        }
    }

    // MARK: - Blackout Monitor

    /// Independently checks blackout state every minute so we catch window boundaries
    private func startBlackoutMonitor() {
        blackoutCheckTimer?.cancel()
        blackoutCheckTimer = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                guard !Task.isCancelled else { break }
                let inBlackout = settings.isBlackout()
                if inBlackout != isBlackout {
                    isBlackout = inBlackout
                    applyScreenOnSetting()
                    // If coming out of blackout, restart slideshow from current position
                    if !inBlackout {
                        advanceSlideshow()
                    }
                }
            }
        }
    }

    // MARK: - Screen-On

    private func applyScreenOnSetting() {
        let keepOn = settings.keepDisplayOn && !isBlackout
        UIApplication.shared.isIdleTimerDisabled = keepOn
    }

    // MARK: - Controls Visibility

    /// Called when user taps the screen
    func handleTap() {
        showControls = true
        scheduleControlHide()
    }

    private func scheduleControlHide() {
        controlHideTask?.cancel()
        controlHideTask = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            showControls = false
        }
    }

    // MARK: - Layout Helpers

    /// Returns true when we should show two photos side-by-side.
    /// Condition: device is landscape AND the current photo is portrait.
    func shouldShowSideBySide(deviceIsLandscape: Bool) -> Bool {
        guard let asset = currentAsset else { return false }
        let photoIsPortrait = asset.pixelHeight > asset.pixelWidth
        return deviceIsLandscape && photoIsPortrait
    }
}
