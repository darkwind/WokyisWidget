import AppKit
import SwiftUI

final class NonActivatingWidgetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class WidgetHostingView<Content: View>: NSHostingView<Content> {
    var onScrollWheel: ((NSEvent) -> Void)?

    override func scrollWheel(with event: NSEvent) {
        onScrollWheel?(event)
    }
}

@MainActor
final class WidgetWindowController {
    private var panel: NonActivatingWidgetPanel?
    private var settingsWindow: NSWindow?
    private let overlayState = RootOverlayState()
    private let citySearchState = CitySearchState()
    private let coordinator: AppCoordinator

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    func showWidgetWindow() {
        guard let targetScreen = coordinator.displayManager.resolveTargetScreen(
            preferredID: coordinator.settings.preferredDisplayID
        ) else {
            return
        }

        let targetFrame = coordinator.settings.coverMenuBar ? targetScreen.frame : targetScreen.visibleFrame

        if panel == nil {
            let p = NonActivatingWidgetPanel(
                contentRect: targetFrame,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = true
            p.backgroundColor = .black
            p.hasShadow = false
            p.hidesOnDeactivate = false
            p.isReleasedWhenClosed = false
            p.ignoresMouseEvents = false
            p.acceptsMouseMovedEvents = true
            p.collectionBehavior = [
                .canJoinAllSpaces,
                .stationary,
                .ignoresCycle,
                .fullScreenAuxiliary
            ]
            let hostingView = WidgetHostingView(rootView: RootWidgetView(coordinator: coordinator, overlayState: overlayState))
            hostingView.onScrollWheel = { [weak self] event in
                self?.coordinator.handleScrollWheel(event)
            }
            p.contentView = hostingView
            self.panel = p
        }

        applyWindowPlacement(for: targetScreen)
        panel?.orderFrontRegardless()
        coordinator.settings.isWidgetVisible = true
    }

    func hideWidgetWindow() {
        panel?.orderOut(nil)
        coordinator.settings.isWidgetVisible = false
    }

    func toggleWidgetWindow() {
        if coordinator.settings.isWidgetVisible {
            hideWidgetWindow()
        } else {
            showWidgetWindow()
        }
    }

    func repositionWidgetWindow() {
        guard let targetScreen = coordinator.displayManager.resolveTargetScreen(
            preferredID: coordinator.settings.preferredDisplayID
        ) else {
            return
        }
        applyWindowPlacement(for: targetScreen)
        if coordinator.settings.isWidgetVisible {
            panel?.orderFrontRegardless()
        }
    }

    private func applyWindowPlacement(for screen: NSScreen) {
        guard let panel else { return }
        if coordinator.settings.coverMenuBar {
            let levelAboveMenu = Int(CGWindowLevelForKey(.mainMenuWindow)) + 1
            panel.level = NSWindow.Level(rawValue: levelAboveMenu)
            panel.setFrame(screen.frame, display: true, animate: false)
        } else {
            panel.level = .normal
            panel.setFrame(screen.visibleFrame, display: true, animate: false)
        }
    }

    func openSettingsWindow() {
        if let existing = settingsWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 560),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "WokyisWidget 설정"
        win.isReleasedWhenClosed = false
        win.center()
        win.contentView = NSHostingView(rootView: SettingsWindowView(coordinator: coordinator, searchState: citySearchState))
        self.settingsWindow = win
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
