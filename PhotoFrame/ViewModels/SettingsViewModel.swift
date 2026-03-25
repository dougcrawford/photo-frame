import Foundation
import Photos
import SwiftUI

// MARK: - SettingsViewModel

@MainActor
final class SettingsViewModel: ObservableObject {

    // MARK: - Published State

    @Published var settings: AppSettings
    @Published var albums: [PhotoAlbum] = []
    @Published var authorizationStatus: PHAuthorizationStatus = .notDetermined
    @Published var isLoadingAlbums = false

    // MARK: - Private

    private let photosService = PhotosService.shared
    private let settingsService = SettingsService.shared

    // MARK: - Init

    init() {
        self.settings = settingsService.load()
        self.authorizationStatus = photosService.authorizationStatus
    }

    // MARK: - Public API

    /// Request Photos access and load albums
    func loadAlbums() async {
        isLoadingAlbums = true
        defer { isLoadingAlbums = false }

        let status = await photosService.requestAuthorization()
        authorizationStatus = status

        guard status == .authorized || status == .limited else { return }

        albums = photosService.fetchAlbums()
    }

    /// Persist current settings
    func saveSettings() {
        settingsService.save(settings)
    }

    /// Select an album from the list
    func selectAlbum(_ album: PhotoAlbum) {
        settings.selectedAlbumID = album.id
        settings.selectedAlbumName = album.name
        saveSettings()
    }

    // MARK: - Blackout time helpers

    var blackoutStartDate: Date {
        get { dateFrom(hour: settings.blackoutStartHour, minute: settings.blackoutStartMinute) }
        set {
            let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            settings.blackoutStartHour = comps.hour ?? 22
            settings.blackoutStartMinute = comps.minute ?? 0
        }
    }

    var blackoutEndDate: Date {
        get { dateFrom(hour: settings.blackoutEndHour, minute: settings.blackoutEndMinute) }
        set {
            let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            settings.blackoutEndHour = comps.hour ?? 6
            settings.blackoutEndMinute = comps.minute ?? 0
        }
    }

    private func dateFrom(hour: Int, minute: Int) -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = hour
        comps.minute = minute
        return Calendar.current.date(from: comps) ?? Date()
    }
}
