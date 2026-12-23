import Observation
import SwiftUI

@MainActor
@Observable
final class CitySearchState {
    var cityQuery: String = ""
    var searchResults: [WeatherCity] = []
    var isSearching: Bool = false
}

struct SettingsWindowView: View {
    @Bindable var settings: AppSettings
    @Bindable var searchState: CitySearchState
    let coordinator: AppCoordinator

    init(coordinator: AppCoordinator, searchState: CitySearchState = CitySearchState()) {
        self.coordinator = coordinator
        self.settings = coordinator.settings
        self.searchState = searchState
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Theme Section
                GroupBox("테마 & 스타일") {
                    VStack(alignment: .leading, spacing: 12) {
                        Picker("디자인 테마", selection: $settings.theme) {
                            ForEach(WidgetTheme.allCases) { theme in
                                Text(theme.displayName).tag(theme)
                            }
                        }
                        .pickerStyle(.segmented)

                        if settings.theme == .standby {
                            Toggle("야간 레드 틴트 모드 (StandBy Night)", isOn: $settings.standbyNightTint)
                        }

                        if settings.theme == .retroMac {
                            Picker("레트로 팔레트", selection: $settings.retroPalette) {
                                ForEach(RetroPalette.allCases) { pal in
                                    Text(pal.displayName).tag(pal)
                                }
                            }
                            Toggle("CRT 스캔라인 효과", isOn: $settings.retroScanlines)
                        }
                    }
                    .padding(6)
                }

                // Layout & Clock Section
                GroupBox("레이아웃 & 시계") {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("화면 구성", selection: $settings.layoutMode) {
                            ForEach(LayoutMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .pickerStyle(.radioGroup)

                        if settings.layoutMode == .focus {
                            Divider()
                            Toggle("15초마다 보조 위젯 자동 순환", isOn: $settings.autoCycleFocus)
                            Toggle("음악 재생 시 Now Playing 자동 강조", isOn: $settings.smartNowPlayingFocus)
                        }

                        Divider()
                        HStack {
                            Toggle("24시간 표시", isOn: $settings.use24HourClock)
                            Spacer()
                            Toggle("초 표시", isOn: $settings.showSeconds)
                        }
                    }
                    .padding(6)
                }

                // Display Section
                GroupBox("표시 디스플레이") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("출력 모니터")
                            Spacer()
                            Button("새로고침") {
                                coordinator.displayManager.refreshDisplays()
                            }
                            .controlSize(.small)
                        }

                        Picker("디스플레이", selection: Binding(
                            get: { coordinator.settings.preferredDisplayID },
                            set: { coordinator.selectDisplay(id: $0) }
                        )) {
                            Text("자동 감지 (Wokyis 우선)").tag(UInt32(0))
                            ForEach(coordinator.displayManager.displays) { display in
                                Text(display.label).tag(display.id)
                            }
                        }
                        .labelsHidden()

                        Toggle("전체화면 메뉴바 덮기 (항상 위)", isOn: Binding(
                            get: { settings.coverMenuBar },
                            set: { coordinator.setCoverMenuBar($0) }
                        ))

                        Toggle("위젯 화면에서 마우스 스크롤로 볼륨 조절", isOn: $settings.scrollToAdjustVolume)
                    }
                    .padding(6)
                }

                // Weather City Section
                GroupBox("날씨 지역") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("현재 설정:")
                                .foregroundStyle(.secondary)
                            Text("\(settings.city.name) (\(settings.city.region))")
                                .fontWeight(.semibold)
                            Spacer()
                            Button("새로고침") {
                                Task { await coordinator.weather.refresh() }
                            }
                            .controlSize(.small)
                        }

                        // Quick presets
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(WeatherCity.presets) { preset in
                                    Button(preset.name) {
                                        coordinator.selectCity(preset)
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(settings.city == preset ? .accentColor : .secondary)
                                    .controlSize(.small)
                                }
                            }
                        }

                        // Custom city search
                        HStack {
                            TextField("도시 검색 (예: 강남, 수원, Osaka)", text: $searchState.cityQuery)
                                .textFieldStyle(.roundedBorder)
                                .onSubmit { performCitySearch() }
                            Button("검색") { performCitySearch() }
                                .disabled(searchState.cityQuery.trimmingCharacters(in: .whitespaces).isEmpty || searchState.isSearching)
                        }

                        if !searchState.searchResults.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(searchState.searchResults) { result in
                                    Button {
                                        coordinator.selectCity(result)
                                        searchState.searchResults = []
                                        searchState.cityQuery = ""
                                    } label: {
                                        HStack {
                                            Text(result.name).fontWeight(.medium)
                                            Text(result.region).foregroundStyle(.secondary).font(.caption)
                                            Spacer()
                                            Image(systemName: "checkmark.circle")
                                                .opacity(settings.city == result ? 1 : 0.25)
                                        }
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.vertical, 3)
                                }
                            }
                            .padding(8)
                            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(6)
                }
            }
            .padding(16)
        }
        .frame(width: 440, height: 560)
    }

    private func performCitySearch() {
        let query = searchState.cityQuery
        searchState.isSearching = true
        Task {
            let results = await WeatherService.searchCities(query: query)
            searchState.searchResults = results
            searchState.isSearching = false
        }
    }
}
