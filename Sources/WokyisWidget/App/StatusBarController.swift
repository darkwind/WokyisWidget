import AppKit

@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let menu: NSMenu
    private let coordinator: AppCoordinator

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.menu = NSMenu()
        super.init()

        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "display", accessibilityDescription: "WokyisWidget")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "WokyisWidget"
        }

        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        coordinator.displayManager.refreshDisplays()

        // Title header
        let header = NSMenuItem(title: "WokyisWidget", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        // Show / Hide
        let toggleItem = NSMenuItem(
            title: coordinator.settings.isWidgetVisible ? "위젯 숨기기" : "위젯 표시하기",
            action: #selector(toggleVisible),
            keyEquivalent: "w"
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        menu.addItem(.separator())

        // Theme submenu
        let themeRoot = NSMenuItem(title: "테마 (\(coordinator.settings.theme.shortName))", action: nil, keyEquivalent: "")
        let themeMenu = NSMenu()
        for theme in WidgetTheme.allCases {
            let item = NSMenuItem(title: theme.displayName, action: #selector(selectTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = theme.rawValue
            item.state = coordinator.settings.theme == theme ? .on : .off
            themeMenu.addItem(item)
        }
        themeMenu.addItem(.separator())
        // Theme-specific quick options
        let nightItem = NSMenuItem(title: "StandBy 야간 레드 틴트", action: #selector(toggleNightTint), keyEquivalent: "")
        nightItem.target = self
        nightItem.state = coordinator.settings.standbyNightTint ? .on : .off
        themeMenu.addItem(nightItem)

        for pal in RetroPalette.allCases {
            let item = NSMenuItem(title: "레트로 · \(pal.displayName)", action: #selector(selectRetroPalette(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = pal.rawValue
            item.state = (coordinator.settings.theme == .retroMac && coordinator.settings.retroPalette == pal) ? .on : .off
            themeMenu.addItem(item)
        }
        themeRoot.submenu = themeMenu
        menu.addItem(themeRoot)

        // Layout submenu
        let layoutRoot = NSMenuItem(title: "레이아웃", action: nil, keyEquivalent: "")
        let layoutMenu = NSMenu()
        for mode in LayoutMode.allCases {
            let item = NSMenuItem(title: mode.displayName, action: #selector(selectLayout(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = mode.rawValue
            item.state = coordinator.settings.layoutMode == mode ? .on : .off
            layoutMenu.addItem(item)
        }
        layoutMenu.addItem(.separator())
        for panel in FocusPanel.allCases {
            let item = NSMenuItem(title: "포커스 보조: \(panel.displayName)", action: #selector(selectFocusPanel(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = panel.rawValue
            item.state = (coordinator.settings.layoutMode == .focus && coordinator.settings.activeFocusPanel == panel) ? .on : .off
            layoutMenu.addItem(item)
        }
        layoutRoot.submenu = layoutMenu
        menu.addItem(layoutRoot)

        // Display submenu
        let displayRoot = NSMenuItem(title: "출력 디스플레이", action: nil, keyEquivalent: "")
        let displayMenu = NSMenu()
        let autoItem = NSMenuItem(title: "자동 감지 (Wokyis 우선)", action: #selector(selectDisplay(_:)), keyEquivalent: "")
        autoItem.target = self
        autoItem.representedObject = NSNumber(value: UInt32(0))
        autoItem.state = coordinator.settings.preferredDisplayID == 0 ? .on : .off
        displayMenu.addItem(autoItem)
        displayMenu.addItem(.separator())

        for display in coordinator.displayManager.displays {
            let item = NSMenuItem(title: display.label, action: #selector(selectDisplay(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: display.id)
            item.state = coordinator.settings.preferredDisplayID == display.id ? .on : .off
            displayMenu.addItem(item)
        }

        displayMenu.addItem(.separator())
        let coverMenuBarItem = NSMenuItem(title: "메뉴바 덮기 (완전 전체화면)", action: #selector(toggleCoverMenuBar), keyEquivalent: "")
        coverMenuBarItem.target = self
        coverMenuBarItem.state = coordinator.settings.coverMenuBar ? .on : .off
        displayMenu.addItem(coverMenuBarItem)

        displayRoot.submenu = displayMenu
        menu.addItem(displayRoot)

        // Weather City quick submenu
        let cityRoot = NSMenuItem(title: "날씨 지역 (\(coordinator.settings.city.name))", action: nil, keyEquivalent: "")
        let cityMenu = NSMenu()
        for preset in WeatherCity.presets {
            let item = NSMenuItem(title: "\(preset.name) · \(preset.region)", action: #selector(selectPresetCity(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = preset.id
            item.state = coordinator.settings.city == preset ? .on : .off
            cityMenu.addItem(item)
        }
        cityMenu.addItem(.separator())
        let refreshWeather = NSMenuItem(title: "날씨 지금 새로고침", action: #selector(refreshWeatherNow), keyEquivalent: "r")
        refreshWeather.target = self
        cityMenu.addItem(refreshWeather)
        cityRoot.submenu = cityMenu
        menu.addItem(cityRoot)

        // Volume submenu
        let audio = coordinator.audioVolume
        let volTitle = audio.isMuted
            ? "볼륨 (음소거 · \(audio.outputDeviceName))"
            : "볼륨 (\(audio.percentage)% · \(audio.outputDeviceName))"
        let volRoot = NSMenuItem(title: volTitle, action: nil, keyEquivalent: "")
        let volMenu = NSMenu()

        let volUp = NSMenuItem(title: "볼륨 +10%", action: #selector(volumeUp), keyEquivalent: "")
        volUp.target = self
        volMenu.addItem(volUp)

        let volDown = NSMenuItem(title: "볼륨 -10%", action: #selector(volumeDown), keyEquivalent: "")
        volDown.target = self
        volMenu.addItem(volDown)

        let muteItem = NSMenuItem(title: audio.isMuted ? "음소거 해제" : "음소거", action: #selector(toggleMute), keyEquivalent: "")
        muteItem.target = self
        volMenu.addItem(muteItem)

        volMenu.addItem(.separator())
        let scrollVolItem = NSMenuItem(title: "마우스 스크롤로 볼륨 조절", action: #selector(toggleScrollVolume), keyEquivalent: "")
        scrollVolItem.target = self
        scrollVolItem.state = coordinator.settings.scrollToAdjustVolume ? .on : .off
        volMenu.addItem(scrollVolItem)

        volRoot.submenu = volMenu
        menu.addItem(volRoot)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "설정 열기...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "WokyisWidget 종료", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    @objc private func toggleVisible() {
        coordinator.windowController.toggleWidgetWindow()
    }

    @objc private func selectTheme(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let theme = WidgetTheme(rawValue: raw) {
            coordinator.settings.theme = theme
        }
    }

    @objc private func toggleNightTint() {
        coordinator.settings.standbyNightTint.toggle()
        coordinator.settings.theme = .standby
    }

    @objc private func selectRetroPalette(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let pal = RetroPalette(rawValue: raw) {
            coordinator.settings.retroPalette = pal
            coordinator.settings.theme = .retroMac
        }
    }

    @objc private func selectLayout(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let mode = LayoutMode(rawValue: raw) {
            coordinator.settings.layoutMode = mode
        }
    }

    @objc private func selectFocusPanel(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let panel = FocusPanel(rawValue: raw) {
            coordinator.settings.activeFocusPanel = panel
            coordinator.settings.layoutMode = .focus
        }
    }

    @objc private func selectDisplay(_ sender: NSMenuItem) {
        if let num = sender.representedObject as? NSNumber {
            coordinator.selectDisplay(id: num.uint32Value)
        }
    }

    @objc private func toggleCoverMenuBar() {
        coordinator.setCoverMenuBar(!coordinator.settings.coverMenuBar)
    }

    @objc private func selectPresetCity(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String,
           let city = WeatherCity.presets.first(where: { $0.id == id }) {
            coordinator.selectCity(city)
        }
    }

    @objc private func refreshWeatherNow() {
        Task { await coordinator.weather.refresh() }
    }

    @objc private func volumeUp() {
        coordinator.audioVolume.adjustVolume(by: 0.1, showToast: true)
    }

    @objc private func volumeDown() {
        coordinator.audioVolume.adjustVolume(by: -0.1, showToast: true)
    }

    @objc private func toggleMute() {
        coordinator.audioVolume.toggleMute(showToast: true)
    }

    @objc private func toggleScrollVolume() {
        coordinator.settings.scrollToAdjustVolume.toggle()
    }

    @objc private func openSettings() {
        coordinator.windowController.openSettingsWindow()
    }

    @objc private func quitApp() {
        coordinator.stop()
        NSApp.terminate(nil)
    }
}
