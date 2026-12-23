import Foundation
import Observation

enum WidgetTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case standby
    case retroMac
    case modernHUD

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standby: return "Apple StandBy"
        case .retroMac: return "레트로 Macintosh"
        case .modernHUD: return "모던 대시보드"
        }
    }

    var shortName: String {
        switch self {
        case .standby: return "StandBy"
        case .retroMac: return "Retro Mac"
        case .modernHUD: return "Modern HUD"
        }
    }

    var iconName: String {
        switch self {
        case .standby: return "clock.badge.checkmark"
        case .retroMac: return "desktopcomputer"
        case .modernHUD: return "gauge.with.dots.needle.67percent"
        }
    }
}

enum LayoutMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case dashboard
    case focus

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dashboard: return "통합 대시보드 (4위젯)"
        case .focus: return "스탠바이 포커스 (2분할)"
        }
    }
}

enum FocusPanel: String, CaseIterable, Identifiable, Codable, Sendable {
    case weather
    case system
    case nowPlaying

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .weather: return "날씨"
        case .system: return "시스템"
        case .nowPlaying: return "Now Playing"
        }
    }
}

enum RetroPalette: String, CaseIterable, Identifiable, Codable, Sendable {
    case classicPlatinum
    case amberCRT
    case greenCRT

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .classicPlatinum: return "System 7 클래식"
        case .amberCRT: return "앰버 CRT"
        case .greenCRT: return "그린 CRT"
        }
    }
}

struct WeatherCity: Codable, Equatable, Identifiable, Hashable, Sendable {
    var id: String { "\(name)_\(latitude)_\(longitude)" }
    let name: String
    let region: String
    let latitude: Double
    let longitude: Double

    static let presets: [WeatherCity] = [
        WeatherCity(name: "서울", region: "대한민국", latitude: 37.5665, longitude: 126.9780),
        WeatherCity(name: "판교 / 성남", region: "경기도", latitude: 37.3948, longitude: 127.1112),
        WeatherCity(name: "인천", region: "대한민국", latitude: 37.4563, longitude: 126.7052),
        WeatherCity(name: "부산", region: "대한민국", latitude: 35.1796, longitude: 129.0756),
        WeatherCity(name: "대구", region: "대한민국", latitude: 35.8714, longitude: 128.6014),
        WeatherCity(name: "대전", region: "대한민국", latitude: 36.3504, longitude: 127.3845),
        WeatherCity(name: "광주", region: "대한민국", latitude: 35.1595, longitude: 126.8526),
        WeatherCity(name: "제주", region: "대한민국", latitude: 33.4996, longitude: 126.5312),
        WeatherCity(name: "도쿄", region: "일본", latitude: 35.6762, longitude: 139.6503),
        WeatherCity(name: "샌프란시스코", region: "미국", latitude: 37.7749, longitude: -122.4194),
        WeatherCity(name: "뉴욕", region: "미국", latitude: 40.7128, longitude: -74.0060),
        WeatherCity(name: "런던", region: "영국", latitude: 51.5072, longitude: -0.1276)
    ]
}

@MainActor
@Observable
final class AppSettings {
    private let defaults = UserDefaults.standard

    var theme: WidgetTheme {
        didSet { defaults.set(theme.rawValue, forKey: Keys.theme) }
    }

    var layoutMode: LayoutMode {
        didSet { defaults.set(layoutMode.rawValue, forKey: Keys.layoutMode) }
    }

    var activeFocusPanel: FocusPanel {
        didSet { defaults.set(activeFocusPanel.rawValue, forKey: Keys.activeFocusPanel) }
    }

    var autoCycleFocus: Bool {
        didSet { defaults.set(autoCycleFocus, forKey: Keys.autoCycleFocus) }
    }

    var smartNowPlayingFocus: Bool {
        didSet { defaults.set(smartNowPlayingFocus, forKey: Keys.smartNowPlayingFocus) }
    }

    var use24HourClock: Bool {
        didSet { defaults.set(use24HourClock, forKey: Keys.use24HourClock) }
    }

    var showSeconds: Bool {
        didSet { defaults.set(showSeconds, forKey: Keys.showSeconds) }
    }

    var standbyNightTint: Bool {
        didSet { defaults.set(standbyNightTint, forKey: Keys.standbyNightTint) }
    }

    var retroPalette: RetroPalette {
        didSet { defaults.set(retroPalette.rawValue, forKey: Keys.retroPalette) }
    }

    var retroScanlines: Bool {
        didSet { defaults.set(retroScanlines, forKey: Keys.retroScanlines) }
    }

    var coverMenuBar: Bool {
        didSet { defaults.set(coverMenuBar, forKey: Keys.coverMenuBar) }
    }

    var scrollToAdjustVolume: Bool {
        didSet { defaults.set(scrollToAdjustVolume, forKey: Keys.scrollToAdjustVolume) }
    }

    var preferredDisplayID: UInt32 {
        didSet { defaults.set(Int(preferredDisplayID), forKey: Keys.preferredDisplayID) }
    }

    var city: WeatherCity {
        didSet {
            if let data = try? JSONEncoder().encode(city) {
                defaults.set(data, forKey: Keys.city)
            }
        }
    }

    var isWidgetVisible: Bool = true

    private enum Keys {
        static let theme = "wokyis.theme"
        static let layoutMode = "wokyis.layoutMode"
        static let activeFocusPanel = "wokyis.activeFocusPanel"
        static let autoCycleFocus = "wokyis.autoCycleFocus"
        static let smartNowPlayingFocus = "wokyis.smartNowPlayingFocus"
        static let use24HourClock = "wokyis.use24HourClock"
        static let showSeconds = "wokyis.showSeconds"
        static let standbyNightTint = "wokyis.standbyNightTint"
        static let retroPalette = "wokyis.retroPalette"
        static let retroScanlines = "wokyis.retroScanlines"
        static let coverMenuBar = "wokyis.coverMenuBar"
        static let scrollToAdjustVolume = "wokyis.scrollToAdjustVolume"
        static let preferredDisplayID = "wokyis.preferredDisplayID"
        static let city = "wokyis.city"
    }

    init() {
        self.theme = WidgetTheme(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .standby
        self.layoutMode = LayoutMode(rawValue: defaults.string(forKey: Keys.layoutMode) ?? "") ?? .dashboard
        self.activeFocusPanel = FocusPanel(rawValue: defaults.string(forKey: Keys.activeFocusPanel) ?? "") ?? .weather
        self.autoCycleFocus = defaults.object(forKey: Keys.autoCycleFocus) as? Bool ?? true
        self.smartNowPlayingFocus = defaults.object(forKey: Keys.smartNowPlayingFocus) as? Bool ?? true
        self.use24HourClock = defaults.object(forKey: Keys.use24HourClock) as? Bool ?? true
        self.showSeconds = defaults.object(forKey: Keys.showSeconds) as? Bool ?? true
        self.standbyNightTint = defaults.object(forKey: Keys.standbyNightTint) as? Bool ?? false
        self.retroPalette = RetroPalette(rawValue: defaults.string(forKey: Keys.retroPalette) ?? "") ?? .classicPlatinum
        self.retroScanlines = defaults.object(forKey: Keys.retroScanlines) as? Bool ?? true
        self.coverMenuBar = defaults.object(forKey: Keys.coverMenuBar) as? Bool ?? true
        self.scrollToAdjustVolume = defaults.object(forKey: Keys.scrollToAdjustVolume) as? Bool ?? true
        self.preferredDisplayID = UInt32(max(0, defaults.integer(forKey: Keys.preferredDisplayID)))

        if let data = defaults.data(forKey: Keys.city),
           let savedCity = try? JSONDecoder().decode(WeatherCity.self, from: data) {
            self.city = savedCity
        } else {
            self.city = WeatherCity.presets[0]
        }
    }

    func cycleTheme() {
        let all = WidgetTheme.allCases
        if let idx = all.firstIndex(of: theme) {
            theme = all[(idx + 1) % all.count]
        }
    }

    func cycleFocusPanel() {
        let all = FocusPanel.allCases
        if let idx = all.firstIndex(of: activeFocusPanel) {
            activeFocusPanel = all[(idx + 1) % all.count]
        }
    }
}
