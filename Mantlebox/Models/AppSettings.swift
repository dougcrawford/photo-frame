import Foundation

// MARK: - Display Mode

enum DisplayMode: String, CaseIterable, Codable {
    case smartFill = "smartFill"
    case fill = "fill"
    case fit = "fit"

    var displayName: String {
        switch self {
        case .smartFill: return "Smart Fill"
        case .fill: return "Fill"
        case .fit: return "Fit"
        }
    }

    var description: String {
        switch self {
        case .smartFill: return "Fills screen, keeps faces/subjects visible"
        case .fill: return "Fills screen, centred crop"
        case .fit: return "Shows full photo, black bars if needed"
        }
    }
}

// MARK: - Interval Type

enum IntervalType: String, CaseIterable, Codable {
    case fixed = "fixed"
    case random = "random"

    var displayName: String {
        switch self {
        case .fixed: return "Fixed"
        case .random: return "Random"
        }
    }
}

// MARK: - AppSettings Model

/// All user-configurable settings, persisted via UserDefaults
struct AppSettings: Codable, Equatable {
    // Album
    var selectedAlbumID: String?
    var selectedAlbumName: String?

    // Interval
    var intervalType: IntervalType = .fixed
    var fixedInterval: Double = 30.0         // seconds
    var randomIntervalMin: Double = 30.0     // seconds
    var randomIntervalMax: Double = 180.0    // seconds

    // Blackout hours
    var blackoutEnabled: Bool = false
    var blackoutStartHour: Int = 22          // 10 PM
    var blackoutStartMinute: Int = 0
    var blackoutEndHour: Int = 6             // 6 AM
    var blackoutEndMinute: Int = 0

    // Screen-on
    var keepDisplayOn: Bool = true

    // Clock overlay
    var showClockOverlay: Bool = false

    // Display mode
    var displayMode: DisplayMode = .smartFill

    // MARK: - Migration-safe Decodable
    //
    // Uses decodeIfPresent for every field so that missing keys (e.g. after
    // a schema change that adds a new field) fall back to the default value
    // instead of throwing and wiping all existing settings.

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        selectedAlbumID      = try c.decodeIfPresent(String.self,      forKey: .selectedAlbumID)
        selectedAlbumName    = try c.decodeIfPresent(String.self,      forKey: .selectedAlbumName)
        intervalType         = try c.decodeIfPresent(IntervalType.self, forKey: .intervalType)      ?? .fixed
        fixedInterval        = try c.decodeIfPresent(Double.self,       forKey: .fixedInterval)     ?? 30.0
        randomIntervalMin    = try c.decodeIfPresent(Double.self,       forKey: .randomIntervalMin) ?? 30.0
        randomIntervalMax    = try c.decodeIfPresent(Double.self,       forKey: .randomIntervalMax) ?? 180.0
        blackoutEnabled      = try c.decodeIfPresent(Bool.self,         forKey: .blackoutEnabled)   ?? false
        blackoutStartHour    = try c.decodeIfPresent(Int.self,          forKey: .blackoutStartHour)    ?? 22
        blackoutStartMinute  = try c.decodeIfPresent(Int.self,          forKey: .blackoutStartMinute)  ?? 0
        blackoutEndHour      = try c.decodeIfPresent(Int.self,          forKey: .blackoutEndHour)      ?? 6
        blackoutEndMinute    = try c.decodeIfPresent(Int.self,          forKey: .blackoutEndMinute)    ?? 0
        keepDisplayOn        = try c.decodeIfPresent(Bool.self,         forKey: .keepDisplayOn)     ?? true
        showClockOverlay     = try c.decodeIfPresent(Bool.self,         forKey: .showClockOverlay)  ?? false
        displayMode          = try c.decodeIfPresent(DisplayMode.self,  forKey: .displayMode)       ?? .smartFill
    }

    // MARK: Computed helpers

    /// Returns the display interval in seconds for the current settings
    var resolvedInterval: Double {
        switch intervalType {
        case .fixed:
            return max(1.0, fixedInterval)
        case .random:
            let lo = max(1.0, randomIntervalMin)
            let hi = max(lo + 1.0, randomIntervalMax)
            return Double.random(in: lo...hi)
        }
    }

    /// Whether a specific Date falls inside the blackout window
    func isBlackout(at date: Date = Date()) -> Bool {
        guard blackoutEnabled else { return false }
        let cal = Calendar.current
        let h = cal.component(.hour, from: date)
        let m = cal.component(.minute, from: date)
        let totalMinutes = h * 60 + m
        let startTotal = blackoutStartHour * 60 + blackoutStartMinute
        let endTotal = blackoutEndHour * 60 + blackoutEndMinute

        if startTotal < endTotal {
            // Same-day window (e.g., 02:00–06:00)
            return totalMinutes >= startTotal && totalMinutes < endTotal
        } else {
            // Overnight window (e.g., 22:00–06:00)
            return totalMinutes >= startTotal || totalMinutes < endTotal
        }
    }
}
