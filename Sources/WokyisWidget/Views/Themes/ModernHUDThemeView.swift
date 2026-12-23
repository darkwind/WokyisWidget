import SwiftUI

struct ModernHUDThemeView: View {
    let coordinator: AppCoordinator

    private let bgColor = Color(red: 0.025, green: 0.04, blue: 0.07)
    private let panelBG = Color(red: 0.055, green: 0.085, blue: 0.14).opacity(0.92)
    private let borderStroke = Color(red: 0.22, green: 0.74, blue: 0.97).opacity(0.28)
    private let cyan = Color(red: 0.22, green: 0.78, blue: 1.0)
    private let emerald = Color(red: 0.20, green: 0.88, blue: 0.62)
    private let amber = Color(red: 0.98, green: 0.72, blue: 0.22)
    private let violet = Color(red: 0.68, green: 0.52, blue: 1.0)
    private let textPrimary = Color(red: 0.94, green: 0.97, blue: 1.0)
    private let textMuted = Color(red: 0.58, green: 0.68, blue: 0.82)

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()
            hudGridBackground

            HStack(spacing: 16) {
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
                    style: .hud(
                        colors: [cyan, violet],
                        track: Color.white.opacity(0.08),
                        panelBG: panelBG,
                        border: borderStroke,
                        primary: textPrimary,
                        muted: textMuted
                    )
                )
            }
            .padding(18)
        }
    }

    // MARK: - Wide 16:9 HUD Dashboard (Top: Clock + Weather / Bottom: Telemetry + Media)
    private var dashboardMain: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                clockModule(compact: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                weatherModule(compact: true)
                    .frame(width: 462)
            }
            .frame(height: 344)

            HStack(spacing: 16) {
                systemModule(compact: true)
                    .frame(width: 636)
                nowPlayingModule(compact: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
    }

    // MARK: - 2-Module HUD Focus
    private var focusMain: some View {
        HStack(spacing: 16) {
            clockModule(compact: false)
                .frame(width: 530)

            Group {
                switch coordinator.effectiveFocusPanel {
                case .weather: weatherModule(compact: false)
                case .system: systemModule(compact: false)
                case .nowPlaying: nowPlayingModule(compact: false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - HUD Module Chrome
    private func hudPanel<Content: View>(tag: String, status: String, accent: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(accent)
                        .frame(width: 4, height: 15)
                    Text(tag)
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent)
                }
                Spacer()
                Text(status)
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(textMuted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 9)
            .overlay(alignment: .bottom) {
                Rectangle().fill(borderStroke.opacity(0.6)).frame(height: 1)
            }

            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(panelBG, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(borderStroke, lineWidth: 1.2)
        )
    }

    // MARK: - Clock Module
    private func clockModule(compact: Bool) -> some View {
        hudPanel(tag: "SYS.CLOCK", status: "UP \(coordinator.systemMonitor.formattedUptime)", accent: cyan) {
            VStack(alignment: .leading, spacing: 8) {
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(coordinator.clock.hourMinuteString(use24Hour: coordinator.settings.use24HourClock))
                        .font(.system(size: compact ? 148 : 146, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(textPrimary)
                        .minimumScaleFactor(0.72)
                        .lineLimit(1)

                    if coordinator.settings.showSeconds {
                        Text(coordinator.clock.secondString())
                            .font(.system(size: compact ? 48 : 48, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(cyan)
                    }
                }
                .shadow(color: cyan.opacity(0.28), radius: 14)

                Spacer(minLength: 0)

                HStack {
                    Text(coordinator.clock.koreanDateString())
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(textPrimary)
                    Spacer()
                    if !coordinator.settings.use24HourClock {
                        Text(coordinator.clock.amPmString())
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundStyle(cyan)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(cyan.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
                    } else {
                        Text(coordinator.clock.fullDateString())
                            .font(.system(size: 17, weight: .semibold, design: .monospaced))
                            .foregroundStyle(textMuted)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
    }

    // MARK: - Weather Module
    private func weatherModule(compact: Bool) -> some View {
        let city = coordinator.settings.city.name
        return hudPanel(tag: "ENV.METEO", status: city.uppercased(), accent: amber) {
            VStack(alignment: .leading, spacing: 10) {
                if let w = coordinator.weather.snapshot {
                    HStack(alignment: .center, spacing: 14) {
                        Image(systemName: w.symbolName)
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: compact ? 54 : 76))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Int(w.temperature.rounded()))°")
                                .font(.system(size: compact ? 62 : 84, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(textPrimary)
                            Text(w.conditionText)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(amber)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 5) {
                            Text("체감 \(Int(w.apparentTemperature.rounded()))°")
                                .font(.system(size: 18, weight: .bold, design: .monospaced))
                                .foregroundStyle(textPrimary)
                            Text("H:\(Int(w.dailyMax.rounded()))° L:\(Int(w.dailyMin.rounded()))°")
                                .font(.system(size: 16, weight: .semibold, design: .monospaced))
                                .foregroundStyle(textMuted)
                            Text("강수 \(w.precipitationProbability)% · 습도 \(w.humidity)%")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(cyan)
                        }
                    }

                    Spacer(minLength: 0)

                    if !w.hourly.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(w.hourly.prefix(compact ? 4 : 6)) { pt in
                                VStack(spacing: 4) {
                                    Text(pt.hourLabel)
                                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(textMuted)
                                    Image(systemName: WeatherSnapshot.symbol(for: pt.weatherCode, isDay: pt.isDay))
                                        .symbolRenderingMode(.multicolor)
                                        .font(.system(size: 20))
                                    Text("\(Int(pt.temperature.rounded()))°")
                                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                                        .foregroundStyle(textPrimary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        hudAirBadge(label: "PM10", value: w.pm10, grade: w.pm10Grade)
                        hudAirBadge(label: "PM2.5", value: w.pm25, grade: w.pm25Grade)
                    }
                } else {
                    Spacer()
                    Text(coordinator.weather.errorMessage ?? "FETCHING TELEMETRY...")
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundStyle(textMuted)
                    Spacer()
                }
            }
            .padding(16)
        }
    }

    private func hudAirBadge(label: String, value: Double?, grade: AirQualityGrade) -> some View {
        let color = AirQualityBadgeColor.color(for: grade)
        return HStack {
            Text(label)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(textMuted)
            Spacer()
            Text(grade.rawValue)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(color)
            if let value {
                Text("\(Int(value.rounded()))")
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(textPrimary.opacity(0.8))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(color.opacity(0.35), lineWidth: 1))
    }

    // MARK: - System Telemetry Module
    private func systemModule(compact: Bool) -> some View {
        let sys = coordinator.systemMonitor
        return hudPanel(
            tag: "HW.TELEMETRY",
            status: "\(sys.chipName) · \(sys.coreCount)C · \(sys.thermal.rawValue)",
            accent: emerald
        ) {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("CPU")
                                .font(.system(size: 15, weight: .bold, design: .monospaced))
                                .foregroundStyle(cyan)
                            Spacer()
                            Text("\(Int((sys.cpuTotal * 100).rounded()))%")
                                .font(.system(size: compact ? 32 : 42, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(textPrimary)
                        }

                        SparklineChart(
                            values: sys.cpuHistory,
                            maxValue: 1.0,
                            strokeColor: cyan,
                            fillGradient: LinearGradient(
                                colors: [cyan.opacity(0.38), cyan.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 2.2
                        )
                        .frame(height: compact ? 48 : 150)

                        HStack {
                            Text("USR \(Int((sys.cpuUser * 100).rounded()))%")
                            Spacer()
                            Text("SYS \(Int((sys.cpuSystem * 100).rounded()))%")
                        }
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(textMuted)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(cyan.opacity(0.25), lineWidth: 1))

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("MEM")
                                .font(.system(size: 15, weight: .bold, design: .monospaced))
                                .foregroundStyle(emerald)
                            Spacer()
                            Text("\(Int((sys.memoryFraction * 100).rounded()))%")
                                .font(.system(size: compact ? 32 : 42, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(textPrimary)
                        }

                        SparklineChart(
                            values: sys.memoryHistory,
                            maxValue: 1.0,
                            strokeColor: emerald,
                            fillGradient: LinearGradient(
                                colors: [emerald.opacity(0.38), emerald.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 2.2
                        )
                        .frame(height: compact ? 48 : 150)

                        HStack {
                            Text(String(format: "%.1f / %.0f GB", sys.memoryUsedGB, sys.memoryTotalGB))
                            Spacer()
                            Text(sys.memoryPressure.rawValue)
                                .foregroundStyle(emerald)
                        }
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(textMuted)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(emerald.opacity(0.25), lineWidth: 1))
                }

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text("NET.IO")
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundStyle(amber)
                            Spacer()
                            Text("↓ \(SystemMonitorService.formatSpeed(sys.netDownBytesPerSec))")
                                .font(.system(size: 15, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(cyan)
                        }

                        let netPeak = max(64 * 1024, (sys.netDownHistory + sys.netUpHistory).max() ?? 64 * 1024)
                        SparklineChart(
                            values: sys.netDownHistory,
                            maxValue: netPeak,
                            strokeColor: amber,
                            fillGradient: LinearGradient(
                                colors: [amber.opacity(0.35), amber.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 2
                        )
                        .frame(height: compact ? 30 : 80)

                        Text("↑ \(SystemMonitorService.formatSpeed(sys.netUpBytesPerSec))")
                            .font(.system(size: 14, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(amber)
                    }
                    .padding(11)
                    .frame(width: 224)
                    .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(amber.opacity(0.22), lineWidth: 1))

                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(sys.volumes.prefix(2)) { vol in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Image(systemName: vol.isExternal ? "externaldrive.fill" : "internaldrive.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(vol.isExternal ? amber : cyan)
                                    Text(vol.name)
                                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                                        .foregroundStyle(textPrimary)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(vol.formattedShort)
                                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                        .monospacedDigit()
                                        .foregroundStyle(textMuted)
                                }
                                SegmentedBlockBar(
                                    progress: vol.usedFraction,
                                    segments: 20,
                                    filledColor: vol.isExternal ? amber : cyan,
                                    emptyColor: Color.white.opacity(0.08),
                                    spacing: 2,
                                    cornerRadius: 2
                                )
                                .frame(height: 9)
                            }
                        }
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(borderStroke, lineWidth: 1))
                }
            }
            .padding(14)
        }
    }

    // MARK: - Now Playing Module (Dedicated to Media — Volume lives on Right Rail!)
    private func nowPlayingModule(compact: Bool) -> some View {
        let np = coordinator.nowPlaying
        let status = np.track?.source.rawValue.uppercased() ?? "STANDBY"
        return hudPanel(tag: "MEDIA.STREAM", status: status, accent: violet) {
            if let track = np.track {
                HStack(spacing: 16) {
                    Group {
                        if let art = np.artwork {
                            Image(nsImage: art)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else {
                            ZStack {
                                violet.opacity(0.16)
                                Image(systemName: "waveform")
                                    .font(.system(size: 46, weight: .bold))
                                    .foregroundStyle(violet)
                            }
                        }
                    }
                    .frame(width: compact ? 156 : 220, height: compact ? 156 : 220)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(violet.opacity(0.5), lineWidth: 1.5))

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(track.title)
                                .font(.system(size: compact ? 24 : 34, weight: .bold))
                                .foregroundStyle(textPrimary)
                                .lineLimit(1)
                            Spacer()
                            EqualizerBarsView(isPlaying: track.isPlaying, barCount: 6, color: violet, cornerRadius: 2)
                                .frame(width: 48, height: 22)
                        }

                        Text(track.artist.isEmpty ? track.album : track.artist)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(textMuted)
                            .lineLimit(1)

                        Spacer(minLength: 0)

                        let ratio = track.duration > 0 ? min(1, max(0, np.displayPosition / track.duration)) : 0
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.1))
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(LinearGradient(colors: [cyan, violet], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: max(6, geo.size.width * CGFloat(ratio)))
                            }
                        }
                        .frame(height: 6)

                        HStack {
                            Text("\(NowPlayingService.formatTime(np.displayPosition)) / \(NowPlayingService.formatTime(track.duration))")
                                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(textMuted)

                            Spacer()

                            HStack(spacing: 14) {
                                Button { np.previousTrack() } label: {
                                    Image(systemName: "backward.fill").font(.system(size: 19))
                                }
                                Button { np.togglePlayPause() } label: {
                                    Image(systemName: track.isPlaying ? "pause.fill" : "play.fill")
                                        .font(.system(size: 20))
                                        .frame(width: 38, height: 30)
                                        .background(violet.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
                                }
                                Button { np.nextTrack() } label: {
                                    Image(systemName: "forward.fill").font(.system(size: 19))
                                }
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(textPrimary)
                        }
                    }
                }
                .padding(16)
            } else {
                HStack(spacing: 18) {
                    EqualizerBarsView(isPlaying: false, barCount: 7, color: violet.opacity(0.5), cornerRadius: 2)
                        .frame(width: 84, height: 46)
                        .padding(18)
                        .background(violet.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(violet.opacity(0.28), lineWidth: 1))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("AUDIO STREAM IDLE")
                            .font(.system(size: 20, weight: .bold, design: .monospaced))
                            .foregroundStyle(textPrimary)
                        Text("Apple Music · Spotify 재생 시\n트랙 정보 및 스펙트럼 표시")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(textMuted)
                            .lineSpacing(3)
                    }
                    Spacer()
                }
                .padding(18)
            }
        }
    }

    private var hudGridBackground: some View {
        Canvas { context, size in
            let step: CGFloat = 40
            var x: CGFloat = 0
            while x <= size.width {
                context.fill(Path(CGRect(x: x, y: 0, width: 1, height: size.height)), with: .color(cyan.opacity(0.045)))
                x += step
            }
            var y: CGFloat = 0
            while y <= size.height {
                context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(cyan.opacity(0.045)))
                y += step
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
