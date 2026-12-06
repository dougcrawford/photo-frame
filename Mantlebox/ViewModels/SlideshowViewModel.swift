import Foundation
import Photos
import SwiftUI
import Combine

// MARK: - SlideshowViewModel

@MainActor
final class SlideshowViewModel: ObservableObject {

    // MARK: - Published State

    @Published var currentAsset: PHAsset?
    @Published var isBlackout = false
    @Published var showControls = false      // tap-to-reveal settings button
    @Published var showClockOverlay = false
    @Published var displayMode: DisplayMode = .smartFill

    // MARK: - Private

    private var assets: [PHAsset] = []          // original fetched order
    private var shuffledAssets: [PHAsset] = []  // randomised copy for current loop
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
        showClockOverlay = settings.showClockOverlay
        displayMode = settings.displayMode
        applyScreenOnSetting()
    }

    // MARK: - Album Loading

    private func loadAlbum() {
        guard let albumID = settings.selectedAlbumID else { return }
        assets = photosService.fetchAssets(forAlbumID: albumID)
            .filter { $0.pixelWidth > 0 }   // skip any corrupt/inaccessible assets
        guard !assets.isEmpty else { return }
        beginNewLoop()
        advanceSlideshow()
    }

    /// Shuffles assets into a fresh random order for a new loop pass
    private func beginNewLoop() {
        shuffledAssets = assets.shuffled()
        currentIndex = 0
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
                    try? await Task.sleep(nanoseconds: UInt64(30 * 1_000_000_000))
                    continue
                }

                guard !shuffledAssets.isEmpty else {
                    try? await Task.sleep(nanoseconds: UInt64(5 * 1_000_000_000))
                    continue
                }

                currentAsset = shuffledAssets[currentIndex]

                // Wait for the configured interval
                let interval = settings.resolvedInterval
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))

                if Task.isCancelled { break }

                // Advance index; reshuffle when a full loop completes
                let nextIndex = currentIndex + 1
                if nextIndex >= shuffledAssets.count {
                    beginNewLoop()  // re-randomise for the next pass
                } else {
                    currentIndex = nextIndex
                }
            }
        }
    }

    // MARK: - Blackout Monitor

    /// Independently checks blackout state every minute so we catch window boundaries
    private func startBlackoutMonitor() {
        blackoutCheckTimer?.cancel()
        blackoutCheckTimer = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(60 * 1_000_000_000))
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

    /// Called when user taps the screen — reveals the settings button only
    func handleTap() {
        showControls = true
        scheduleControlHide()
    }

    /// Skips forward to the next image immediately, resetting the interval timer
    func skipToNext() {
        guard !shuffledAssets.isEmpty, !isBlackout else { return }
        let nextIndex = currentIndex + 1
        if nextIndex >= shuffledAssets.count {
            beginNewLoop()
        } else {
            currentIndex = nextIndex
        }
        advanceSlideshow()
    }

    /// Steps back to the previous image, resetting the interval timer
    func skipToPrevious() {
        guard !shuffledAssets.isEmpty, !isBlackout else { return }
        if currentIndex == 0 {
            // Wrap to end of current shuffled loop
            currentIndex = shuffledAssets.count - 1
        } else {
            currentIndex -= 1
        }
        advanceSlideshow()
    }

    private func scheduleControlHide() {
        controlHideTask?.cancel()
        controlHideTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(3 * 1_000_000_000))
            guard !Task.isCancelled else { return }
            showControls = false
        }
    }

}
