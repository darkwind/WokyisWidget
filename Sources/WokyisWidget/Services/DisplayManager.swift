import AppKit
import CoreGraphics
import Foundation
import Observation

struct DisplayInfo: Identifiable, Equatable, Sendable {
    let id: UInt32
    let name: String
    let width: Int
    let height: Int
    let isMain: Bool
    let isWokyisLikely: Bool

    var label: String {
        let tag = isWokyisLikely ? " ★" : (isMain ? " (메인)" : "")
        return "\(name) (\(width)×\(height))\(tag)"
    }
}

@MainActor
@Observable
final class DisplayManager {
    var displays: [DisplayInfo] = []
    var activeDisplayID: UInt32 = 0

    func refreshDisplays() {
        let mainID = Self.displayID(for: NSScreen.main)
        self.displays = NSScreen.screens.map { screen in
            let id = Self.displayID(for: screen)
            let name = screen.localizedName
            let w = Int(screen.frame.width.rounded())
            let h = Int(screen.frame.height.rounded())
            let wokyisMatch = name.localizedCaseInsensitiveContains("wokyis")
                || (w == 1280 && h == 720 && id != mainID)
            return DisplayInfo(
                id: id,
                name: name,
                width: w,
                height: h,
                isMain: id == mainID,
                isWokyisLikely: wokyisMatch
            )
        }
    }

    func resolveTargetScreen(preferredID: UInt32) -> NSScreen? {
        refreshDisplays()
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return nil }

        // 1. User-selected display if still connected
        if preferredID != 0,
           let matched = screens.first(where: { Self.displayID(for: $0) == preferredID }) {
            activeDisplayID = preferredID
            return matched
        }

        // 2. Auto-detect Wokyis by name
        if let wokyisNamed = screens.first(where: { $0.localizedName.localizedCaseInsensitiveContains("wokyis") }) {
            activeDisplayID = Self.displayID(for: wokyisNamed)
            return wokyisNamed
        }

        // 3. Auto-detect 1280x720 secondary display
        if let hdSecondary = screens.first(where: {
            Int($0.frame.width.rounded()) == 1280 && Int($0.frame.height.rounded()) == 720
        }) {
            activeDisplayID = Self.displayID(for: hdSecondary)
            return hdSecondary
        }

        // 4. Any non-main screen, or main screen as last resort
        let mainID = Self.displayID(for: NSScreen.main)
        let fallback = screens.first(where: { Self.displayID(for: $0) != mainID }) ?? screens[0]
        activeDisplayID = Self.displayID(for: fallback)
        return fallback
    }

    static func displayID(for screen: NSScreen?) -> UInt32 {
        guard let screen,
              let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return 0
        }
        return number.uint32Value
    }
}
