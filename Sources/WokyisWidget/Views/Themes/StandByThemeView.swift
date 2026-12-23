import SwiftUI

struct StandByThemeView: View {
    let coordinator: AppCoordinator

    private var night: Bool { coordinator.settings.standbyNightTint }
    private var primaryText: Color { night ? Color(red: 1.0, green: 0.24, blue: 0.18) : .white }
    private var secondaryText: Color { night ? Color(red: 0.85, green: 0.22, blue: 0.18).opacity(0.75) : Color.white.opacity(0.68) }
    private var accentColor: Color { night ? Color(red: 1.0, green: 0.24, blue: 0.18) : Color(red: 1.0, green: 0.62, blue: 0.18) }
    private var cpuAccent: Color { night ? Color(red: 1.0, green: 0.26, blue: 0.20) : Color(red: 0.22, green: 0.74, blue: 1.0) }
    private var memAccent: Color { night ? Color(red: 0.85, green: 0.20, blue: 0.16) : Color(red: 0.24, green: 0.88, blue: 0.56) }
    private var cardBG: Color { night ? Color(red: 0.08, green: 0.02, blue: 0.02) : Color(red: 0.09, green: 0.095, blue: 0.11) }
    private var cardStroke: Color { night ? Color(red: 0.45, green: 0.10, blue: 0.08).opacity(0.45) : Color.white.opacity(0.09) }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            HStack(spacing: 18) {
                Group {
                    if coordinator.settings.layoutMode == .dashboard {
                        dashboardMain
                    } else {
                        focusMain
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VerticalVolumeRail(
                    audio: coordinator.audioVolume,
                    style: .standby(
                        fill: night ? primaryText : accentColor,
                        track: Color.white.opacity(0.11),
                        cardBG: cardBG,
                        border: cardStroke,
                        primary: primaryText,
                        secondary: secondaryText
                    )
                )
            }
            .padding(20)
        }
    }

    // MARK: - Wide 16:9 Dashboard (Top: Hero Clock + Weather / Bottom: System + Now Playing)
    private var dashboardMain: some View {
        VStack(spacing: 18) {
            // Top Hero Row
            HStack(spacing: 18) {
                clockCard(compact: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                weatherCard(compact: true)
                    .frame(width: 454)
            }
            .frame(height: 356)

            // Bottom Row
            HStack(spacing: 18) {
                systemCard(compact: true)
                    .frame(width: 612)
                nowPlayingCard(compact: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
    }

    // MARK: - 2-Panel Focus Layout
    private var focusMain: some View {
        HStack(spacing: 18) {
            standbyCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text(coordinator.clock.koreanDateString())
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(accentColor)

                    Spacer(minLength: 0)

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(coordinator.clock.hourMinuteString(use24Hour: coordinator.settings.use24HourClock))
                            .font(.system(size: 158, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(primaryText)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)

                        if !coordinator.settings.use24HourClock {
                            Text(coordinator.clock.amPmString())
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(secondaryText)
                        }
                    }

                    if coordinator.settings.showSeconds {
                        HStack(spacing: 12) {
                            Text(":\(coordinator.clock.secondString())")
                                .font(.system(size: 44, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(secondaryText)
                            Spacer()
                            ForEach(FocusPanel.allCases) { panel in
                                Circle()
                                    .fill(coordinator.effectiveFocusPanel == panel ? accentColor : Color.white.opacity(0.2))
                                    .frame(width: 10, height: 10)
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    if let w = coordinator.weather.snapshot {
                        HStack(spacing: 10) {
                            Image(systemName: w.symbolName)
                                .symbolRenderingMode(night ? .monochrome : .multicolor)
                                .font(.system(size: 24))
                                .foregroundStyle(primaryText)
                            Text("\(coordinator.settings.city.name) \(Int(w.temperature.rounded()))° · \(w.conditionText)")
                                .font(.system(size: 22, weight: .semibold, design: .rounded))
                                .foregroundStyle(secondaryText)
                                .lineLimit(1)
                        }
                    }
                }
                .padding(30)
            }
            .frame(width: 530)

            Group {
                switch coordinator.effectiveFocusPanel {
                case .weather: weatherCard(compact: false)
                case .system: systemCard(compact: false)
                case .nowPlaying: nowPlayingCard(compact: false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Hero Clock Card
    private func clockCard(compact: Bool) -> some View {
        standbyCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(coordinator.clock.koreanDateString())
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(accentColor)
                    Spacer()
                    if !coordinator.settings.use24HourClock {
                        Text(coordinator.clock.amPmString())
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(secondaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.08), in: Capsule())
                    }
                }

                Spacer(minLength: 0)

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(coordinator.clock.hourMinuteString(use24Hour: coordinator.settings.use24HourClock))
                        .font(.system(size: 162, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(primaryText)
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)

                    if coordinator.settings.showSeconds {
                        Text(coordinator.clock.secondString())
                            .font(.system(size: 54, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(secondaryText)
                    }
                }

                Spacer(minLength: 0)

                HStack {
                    Text(coordinator.clock.fullDateString())
                        .font(.system(size: 19, weight: .medium, design: .rounded))
                        .foregroundStyle(secondaryText)
                    Spacer()
                    Text("UPTIME \(coordinator.systemMonitor.formattedUptime)")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(secondaryText.opacity(0.82))
                }
            }
            .padding(28)
        }
    }

    // MARK: - Weather Card
    private func weatherCard(compact: Bool) -> some View {
        standbyCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    Label(coordinator.settings.city.name, systemImage: "location.fill")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(primaryText)
                    Spacer()
                    if let w = coordinator.weather.snapshot {
                        Text(w.conditionText)
                            .font(.system(size: 21, weight: .semibold, design: .rounded))
                            .foregroundStyle(secondaryText)
                    }
                }

                if let w = coordinator.weather.snapshot {
                    HStack(alignment: .center, spacing: 14) {
                        Image(systemName: w.symbolName)
                            .symbolRenderingMode(night ? .monochrome : .multicolor)
                            .font(.system(size: compact ? 62 : 84))
                            .foregroundStyle(primaryText)

                        Text("\(Int(w.temperature.rounded()))°")
                            .font(.system(size: compact ? 74 : 96, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(primaryText)

                        Spacer()

                        VStack(alignment: .trailing, spacing: 5) {
                            Text("체감 \(Int(w.apparentTemperature.rounded()))°")
                                .font(.system(size: 19, weight: .semibold, design: .rounded))
                                .foregroundStyle(secondaryText)
                            Text("최고 \(Int(w.dailyMax.rounded()))° · 최저 \(Int(w.dailyMin.rounded()))°")
                                .font(.system(size: 17, weight: .medium, design: .rounded))
                                .foregroundStyle(secondaryText)
                            HStack(spacing: 10) {
                                Label("\(w.precipitationProbability)%", systemImage: "drop.fill")
                                Label("\(w.humidity)%", systemImage: "humidity.fill")
                            }
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundStyle(night ? secondaryText : Color(red: 0.42, green: 0.78, blue: 1.0))
                        }
                    }

                    Spacer(minLength: 0)

                    if !w.hourly.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(w.hourly.prefix(compact ? 4 : 6)) { pt in
                                VStack(spacing: 5) {
                                    Text(pt.hourLabel)
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundStyle(secondaryText)
                                    Image(systemName: WeatherSnapshot.symbol(for: pt.weatherCode, isDay: pt.isDay))
                                        .symbolRenderingMode(night ? .monochrome : .multicolor)
                                        .font(.system(size: compact ? 22 : 28))
                                        .foregroundStyle(primaryText)
                                    Text("\(Int(pt.temperature.rounded()))°")
                                        .font(.system(size: compact ? 18 : 22, weight: .bold, design: .rounded))
                                        .foregroundStyle(primaryText)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, compact ? 8 : 12)
                                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        airQualityPill(title: "미세", value: w.pm10, grade: w.pm10Grade)
                        airQualityPill(title: "초미세", value: w.pm25, grade: w.pm25Grade)
                    }
                } else {
                    Spacer()
                    HStack {
                        ProgressView().tint(primaryText)
                        Text(coordinator.weather.errorMessage ?? "날씨 정보 불러오는 중...")
                            .font(.system(size: 20, weight: .medium, design: .rounded))
                            .foregroundStyle(secondaryText)
                    }
                    Spacer()
                }
            }
            .padding(24)
        }
    }

    private func airQualityPill(title: String, value: Double?, grade: AirQualityGrade) -> some View {
        let badgeColor = AirQualityBadgeColor.color(for: grade, nightTint: night)
        return HStack(spacing: 6) {
            Circle()
                .fill(badgeColor)
                .frame(width: 10, height: 10)
            Text(title)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(secondaryText)
            Spacer()
            Text(grade.rawValue)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(badgeColor)
            if let value {
                Text("\(Int(value.rounded()))")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(secondaryText)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - System Monitor Card
    private func systemCard(compact: Bool) -> some View {
        let sys = coordinator.systemMonitor
        return standbyCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(sys.chipName)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)
                    Spacer()
                    Text("열 상태 · \(sys.thermal.rawValue)")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(memAccent)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 4)
                        .background(memAccent.opacity(0.14), in: Capsule())
                }

                HStack(spacing: 18) {
                    // CPU Ring
                    HStack(spacing: 14) {
                        ZStack {
                            RingGauge(
                                progress: sys.cpuTotal,
                                color: cpuAccent,
                                trackColor: cpuAccent.opacity(0.18),
                                lineWidth: compact ? 12 : 16
                            )
                            VStack(spacing: 0) {
                                Text("\(Int((sys.cpuTotal * 100).rounded()))%")
                                    .font(.system(size: compact ? 27 : 38, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(primaryText)
                                Text("CPU")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(cpuAccent)
                            }
                        }
                        .frame(width: compact ? 102 : 148, height: compact ? 102 : 148)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("프로세서")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(primaryText)
                            Text("사용자 \(Int((sys.cpuUser * 100).rounded()))%")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(secondaryText)
                            Text("시스템 \(Int((sys.cpuSystem * 100).rounded()))%")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(secondaryText)
                            Text("\(sys.coreCount) Cores")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(cpuAccent.opacity(0.9))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // Memory Ring
                    HStack(spacing: 14) {
                        ZStack {
                            RingGauge(
                                progress: sys.memoryFraction,
                                color: memAccent,
                                trackColor: memAccent.opacity(0.18),
                                lineWidth: compact ? 12 : 16
                            )
                            VStack(spacing: 0) {
                                Text("\(Int((sys.memoryFraction * 100).rounded()))%")
                                    .font(.system(size: compact ? 27 : 38, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(primaryText)
                                Text("RAM")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(memAccent)
                            }
                        }
                        .frame(width: compact ? 102 : 148, height: compact ? 102 : 148)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("메모리")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(primaryText)
                            Text(String(format: "%.1f GB", sys.memoryUsedGB))
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(primaryText)
                            Text(String(format: "/ %.0f GB", sys.memoryTotalGB))
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(secondaryText)
                            Text("압력 \(sys.memoryPressure.rawValue)")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(memAccent.opacity(0.9))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // In Focus mode, fill middle space with live CPU & RAM trend sparklines!
                if !compact {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CPU 추이")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(secondaryText)
                            SparklineChart(
                                values: sys.cpuHistory,
                                maxValue: 1.0,
                                strokeColor: cpuAccent,
                                fillGradient: LinearGradient(colors: [cpuAccent.opacity(0.32), cpuAccent.opacity(0.02)], startPoint: .top, endPoint: .bottom)
                            )
                            .frame(height: 110)
                        }
                        .padding(14)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18))

                        VStack(alignment: .leading, spacing: 6) {
                            Text("메모리 추이")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(secondaryText)
                            SparklineChart(
                                values: sys.memoryHistory,
                                maxValue: 1.0,
                                strokeColor: memAccent,
                                fillGradient: LinearGradient(colors: [memAccent.opacity(0.32), memAccent.opacity(0.02)], startPoint: .top, endPoint: .bottom)
                            )
                            .frame(height: 110)
                        }
                        .padding(14)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18))
                    }
                }

                Spacer(minLength: 0)

                // Network + Storage Strip
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("네트워크")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(secondaryText)
                        HStack(spacing: 10) {
                            Label(SystemMonitorService.formatSpeed(sys.netDownBytesPerSec), systemImage: "arrow.down")
                                .foregroundStyle(cpuAccent)
                            Label(SystemMonitorService.formatSpeed(sys.netUpBytesPerSec), systemImage: "arrow.up")
                                .foregroundStyle(accentColor)
                        }
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(width: 230, alignment: .leading)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(sys.volumes.prefix(2)) { vol in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Image(systemName: vol.isExternal ? "externaldrive.fill" : "internaldrive.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(vol.isExternal ? accentColor : secondaryText)
                                    Text(vol.name)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(primaryText)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(vol.formattedShort)
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(secondaryText)
                                }
                                GeometryReader { barGeo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.white.opacity(0.1))
                                        Capsule()
                                            .fill(vol.isExternal ? accentColor : cpuAccent)
                                            .frame(width: vol.usedFraction > 0.005 ? max(5, barGeo.size.width * CGFloat(vol.usedFraction)) : 0)
                                    }
                                }
                                .frame(height: 5)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding(22)
        }
    }

    // MARK: - Now Playing Card (Dedicated to Media — Volume lives on Right Rail!)
    private func nowPlayingCard(compact: Bool) -> some View {
        let np = coordinator.nowPlaying
        return standbyCard {
            ZStack {
                if let art = np.artwork, !night {
                    Image(nsImage: art)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .blur(radius: 55)
                        .opacity(0.28)
                        .clipped()
                }

                if let track = np.track {
                    if compact {
                        HStack(spacing: 18) {
                            artworkView(art: np.artwork, size: 174)

                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(track.source.rawValue.uppercased())
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(accentColor)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 3)
                                        .background(accentColor.opacity(0.16), in: Capsule())
                                    Spacer()
                                    EqualizerBarsView(isPlaying: track.isPlaying, barCount: 5, color: accentColor)
                                        .frame(width: 40, height: 20)
                                }

                                Text(track.title)
                                    .font(.system(size: 26, weight: .bold, design: .rounded))
                                    .foregroundStyle(primaryText)
                                    .lineLimit(1)

                                Text(track.artist.isEmpty ? track.album : track.artist)
                                    .font(.system(size: 19, weight: .medium, design: .rounded))
                                    .foregroundStyle(secondaryText)
                                    .lineLimit(1)

                                Spacer(minLength: 0)

                                progressStrip(track: track, position: np.displayPosition)
                                playbackControls(track: track, np: np, size: 38)
                            }
                        }
                        .padding(22)
                    } else {
                        VStack(spacing: 22) {
                            HStack {
                                Text(track.source.rawValue.uppercased())
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(accentColor)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(accentColor.opacity(0.16), in: Capsule())
                                Spacer()
                                EqualizerBarsView(isPlaying: track.isPlaying, barCount: 6, color: accentColor)
                                    .frame(width: 52, height: 24)
                            }

                            artworkView(art: np.artwork, size: 250)

                            VStack(spacing: 6) {
                                Text(track.title)
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(primaryText)
                                    .lineLimit(1)
                                Text(track.artist.isEmpty ? track.album : track.artist)
                                    .font(.system(size: 22, weight: .medium, design: .rounded))
                                    .foregroundStyle(secondaryText)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 0)

                            progressStrip(track: track, position: np.displayPosition)
                            playbackControls(track: track, np: np, size: 50)
                        }
                        .padding(28)
                    }
                } else {
                    HStack(spacing: 20) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                            Image(systemName: "waveform.circle.fill")
                                .font(.system(size: 64))
                                .foregroundStyle(secondaryText.opacity(0.55))
                        }
                        .frame(width: compact ? 140 : 190, height: compact ? 140 : 190)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("NOW PLAYING")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(accentColor)
                            Text("재생 중인 음악 없음")
                                .font(.system(size: 27, weight: .bold, design: .rounded))
                                .foregroundStyle(primaryText)
                            Text("Apple Music · Spotify 재생 시\n앨범 아트와 컨트롤이 표시됩니다")
                                .font(.system(size: 17, weight: .medium, design: .rounded))
                                .foregroundStyle(secondaryText)
                                .lineSpacing(4)
                        }
                        Spacer()
                    }
                    .padding(24)
                }
            }
        }
    }

    private func artworkView(art: NSImage?, size: CGFloat) -> some View {
        Group {
            if let art {
                Image(nsImage: art)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .saturation(night ? 0 : 1)
                    .colorMultiply(night ? primaryText : .white)
            } else {
                ZStack {
                    LinearGradient(
                        colors: [accentColor.opacity(0.45), cpuAccent.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.34, weight: .bold))
                        .foregroundStyle(primaryText.opacity(0.9))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
    }

    private func progressStrip(track: NowPlayingTrack, position: Double) -> some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                let ratio = track.duration > 0 ? min(1, max(0, position / track.duration)) : 0
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.16))
                    Capsule()
                        .fill(primaryText)
                        .frame(width: max(6, geo.size.width * CGFloat(ratio)))
                }
            }
            .frame(height: 6)

            HStack {
                Text(NowPlayingService.formatTime(position))
                Spacer()
                Text(NowPlayingService.formatTime(track.duration))
            }
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(secondaryText)
        }
    }

    private func playbackControls(track: NowPlayingTrack, np: NowPlayingService, size: CGFloat) -> some View {
        HStack(spacing: 28) {
            Button { np.previousTrack() } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: size * 0.56))
            }
            Button { np.togglePlayPause() } label: {
                Image(systemName: track.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: size))
            }
            Button { np.nextTrack() } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: size * 0.56))
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(primaryText)
        .frame(maxWidth: .infinity)
    }

    private func standbyCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(cardBG)
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(cardStroke, lineWidth: 1.2)
            )
    }
}
