import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class AppCoordinator {
    let settings: AppSettings
    let displayManager: DisplayManager
    let clock: ClockService
    let systemMonitor: SystemMonitorService
    let weather: WeatherService
    let nowPlaying: NowPlayingService
    let audioVolume: AudioVolumeService

    private(set) var windowController: WidgetWindowController!
    private var focusCycleTask: Task<Void, Never>?
    private var screenObserver: NSObjectProtocol?

    init() {
        let settings = AppSettings()
        self.settings = settings
        self.displayManager = DisplayManager()
        self.clock = ClockService()
        self.systemMonitor = SystemMonitorService()
        self.weather = WeatherService(city: settings.city)
        self.nowPlaying = NowPlayingService()
        self.audioVolume = AudioVolumeService()
        self.windowController = WidgetWindowController(coordinator: self)
    }

    func start() {
        clock.start()
        systemMonitor.start()
        weather.start()
        nowPlaying.start()
        audioVolume.start()
        displayManager.refreshDisplays()
        windowController.showWidgetWindow()
        startFocusAutoCycle()

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.windowController.repositionWidgetWindow()
            }
        }
    }

    func stop() {
        focusCycleTask?.cancel()
        clock.stop()
        systemMonitor.stop()
        weather.stop()
        nowPlaying.stop()
        audioVolume.stop()
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
    }

    func handleScrollWheel(_ event: NSEvent) {
        guard settings.scrollToAdjustVolume else { return }
        // Ignore inertial momentum tail so volume stops accurately where user stops scrolling
        guard event.momentumPhase == [] else { return }
        guard abs(event.scrollingDeltaY) >= abs(event.scrollingDeltaX) else { return }

        let upwardDelta = event.isDirectionInvertedFromDevice ? -event.scrollingDeltaY : event.scrollingDeltaY
        guard abs(upwardDelta) > 0.01 else { return }

        if event.hasPreciseScrollingDeltas {
            guard abs(upwardDelta) > 0.25 else { return }
            let delta = Double(upwardDelta) * 0.003
            audioVolume.adjustVolume(by: delta, showToast: true)
        } else {
            let notches = min(3.0, max(1.0, abs(Double(upwardDelta))))
            let delta = (upwardDelta > 0 ? 1.0 : -1.0) * notches * 0.04
            audioVolume.adjustVolume(by: delta, showToast: true)
        }
    }

    func selectCity(_ city: WeatherCity) {
        settings.city = city
        weather.updateCity(city)
    }

    func selectDisplay(id: UInt32) {
        settings.preferredDisplayID = id
        windowController.repositionWidgetWindow()
        if !settings.isWidgetVisible {
            windowController.showWidgetWindow()
        }
    }

    func setCoverMenuBar(_ enabled: Bool) {
        settings.coverMenuBar = enabled
        windowController.repositionWidgetWindow()
    }

    var effectiveFocusPanel: FocusPanel {
        if settings.smartNowPlayingFocus && nowPlaying.isPlaying {
            return .nowPlaying
        }
        return settings.activeFocusPanel
    }

    private func startFocusAutoCycle() {
        focusCycleTask?.cancel()
        focusCycleTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                guard let self else { break }
                if self.settings.layoutMode == .focus && self.settings.autoCycleFocus {
                    if !(self.settings.smartNowPlayingFocus && self.nowPlaying.isPlaying) {
                        self.settings.cycleFocusPanel()
                    }
                }
            }
        }
    }
}
