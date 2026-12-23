import AppKit

@MainActor
final class WokyisAppDelegate: NSObject, NSApplicationDelegate {
    private var coordinator: AppCoordinator?
    private var statusBarController: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let coordinator = AppCoordinator()

        // Optional CLI flags for quick theme/layout override on launch
        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "--theme"), idx + 1 < args.count,
           let theme = WidgetTheme(rawValue: args[idx + 1]) {
            coordinator.settings.theme = theme
        }
        if let idx = args.firstIndex(of: "--layout"), idx + 1 < args.count,
           let layout = LayoutMode(rawValue: args[idx + 1]) {
            coordinator.settings.layoutMode = layout
        }

        self.coordinator = coordinator
        self.statusBarController = StatusBarController(coordinator: coordinator)
        coordinator.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        coordinator?.stop()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = WokyisAppDelegate()
app.delegate = delegate
app.run()
