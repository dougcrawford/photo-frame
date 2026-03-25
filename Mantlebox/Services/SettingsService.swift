import Foundation

// MARK: - SettingsService

/// Handles reading and writing AppSettings from UserDefaults
final class SettingsService {

    static let shared = SettingsService()

    private let key = "app_settings_v1"
    private let defaults = UserDefaults.standard

    private init() {}

    // MARK: - Public API

    func load() -> AppSettings {
        guard
            let data = defaults.data(forKey: key),
            let settings = try? JSONDecoder().decode(AppSettings.self, from: data)
        else {
            return AppSettings()
        }
        return settings
    }

    func save(_ settings: AppSettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: key)
    }
}
