import SwiftUI

struct RetroMacThemeView: View {
    let coordinator: AppCoordinator

    private struct Palette {
        let desktopBG: Color
        let ditherDot: Color
        let windowBG: Color
        let ink: Color
        let subtleInk: Color
        let shadow: Color
        let isCRT: Bool
    }

    private var palette: Palette {
        switch coordinator.settings.retroPalette {
        case .classicPlatinum:
            return Palette(
                desktopBG: Color(red: 0.78, green: 0.77, blue: 0.74),
                ditherDot: Color(red: 0.62, green: 0.61, blue: 0.58),
                windowBG: Color(red: 0.96, green: 0.95, blue: 0.91),
                ink: Color(red: 0.08, green: 0.08, blue: 0.08),
                subtleInk: Color(red: 0.36, green: 0.35, blue: 0.32),
                shadow: Color.black.opacity(0.88),
                isCRT: false
            )
        case .amberCRT:
            return Palette(
                desktopBG: Color(red: 0.07, green: 0.04, blue: 0.0),
                ditherDot: Color(red: 0.35, green: 0.21, blue: 0.0).opacity(0.45),
                windowBG: Color(red: 0.11, green: 0.06, blue: 0.0),
                ink: Color(red: 1.0, green: 0.71, blue: 0.12),
                subtleInk: Color(red: 0.85, green: 0.54, blue: 0.08).opacity(0.8),
                shadow: Color(red: 1.0, green: 0.65, blue: 0.0).opacity(0.32),
                isCRT: true
            )
        case .greenCRT:
            return Palette(
                desktopBG: Color(red: 0.01, green: 0.06, blue: 0.02),
                ditherDot: Color(red: 0.10, green: 0.42, blue: 0.18).opacity(0.4),
                windowBG: Color(red: 0.02, green: 0.09, blue: 0.04),
                ink: Color(red: 0.25, green: 1.0, blue: 0.45),
                subtleInk: Color(red: 0.20, green: 0.78, blue: 0.35).opacity(0.8),
                shadow: Color(red: 0.25, green: 1.0, blue: 0.45).opacity(0.28),
                isCRT: true
            )
        }
    }

    var body: some View {
        ZStack {
            palette.desktopBG.ignoresSafeArea()
            retroDitherPattern

            VStack(spacing: 0) {
                classicMenuBar

                HStack(spacing: 14) {
                    Group {
                        if coordinator.settings.layoutMode == .dashboard {
                            dashboardDesktop
                        } else {
                            focusDesktop
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    VerticalVolumeRail(
                        audio: coordinator.audioVolume,
                        style: .retro(
                            ink: palette.ink,
                            subtleInk: palette.subtleInk,
                            windowBG: palette.windowBG,
                            shadow: palette.shadow
                        )
                    )
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if coordinator.settings.retroScanlines {
                scanlinesOverlay
            }
        }
    }

    // MARK: - Classic Mac OS Menu Bar
    private var classicMenuBar: some View {
        HStack(spacing: 20) {
            Text("")
                .font(.system(size: 21, weight: .bold))
            Text("WokyisOS 7.5")
                .font(.system(size: 18, weight: .heavy, design: .monospaced))
            Text("Clock")
                .font(.system(size: 17, weight: .semibold, design: .monospaced))
            Text("Weather")
                .font(.system(size: 17, weight: .semibold, design: .monospaced))
            Text("System")
                .font(.system(size: 17, weight: .semibold, design: .monospaced))
            Text("Audio")
                .font(.system(size: 17, weight: .semibold, design: .monospaced))
            Spacer()
            Text(coordinator.audioVolume.outputDeviceName)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.subtleInk)
                .lineLimit(1)
            Text(coordinator.clock.fullDateString())
                .font(.system(size: 17, weight: .bold, design: .monospaced))
            Text("CPU \(Int((coordinator.systemMonitor.cpuTotal * 100).rounded()))%")
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .monospacedDigit()
        }
        .foregroundStyle(palette.ink)
        .padding(.horizontal, 18)
        .frame(height: 36)
        .background(palette.windowBG)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.ink).frame(height: 2)
        }
    }

    // MARK: - Wide 16:9 Classic Desktop (Top: Clock + Weather / Bottom: System + SoundPlay)
    private var dashboardDesktop: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                clockWindow(compact: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                weatherWindow(compact: true)
                    .frame(width: 462)
            }
            .frame(height: 340)

            HStack(spacing: 14) {
                systemWindow(compact: true)
                    .frame(width: 618)
                nowPlayingWindow(compact: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
    }

    // MARK: - 2-Window Focus Desktop
    private var focusDesktop: some View {
        HStack(spacing: 16) {
            clockWindow(compact: false)
                .frame(width: 530)

            Group {
                switch coordinator.effectiveFocusPanel {
                case .weather: weatherWindow(compact: false)
                case .system: systemWindow(compact: false)
                case .nowPlaying: nowPlayingWindow(compact: false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Classic Mac Window Chrome
    private func macWindow<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            ZStack {
                VStack(spacing: 3) {
                    ForEach(0..<5, id: \.self) { _ in
                        Rectangle()
                            .fill(palette.ink.opacity(0.75))
                            .frame(height: 1.5)
                    }
                }
                .padding(.horizontal, 8)

                HStack {
                    Rectangle()
                        .fill(palette.windowBG)
                        .frame(width: 17, height: 17)
                        .overlay(Rectangle().stroke(palette.ink, lineWidth: 2))
                        .padding(.leading, 10)
                    Spacer()
                }

                Text(" \(title) ")
                    .font(.system(size: 17, weight: .heavy, design: .monospaced))
                    .foregroundStyle(palette.ink)
                    .padding(.horizontal, 8)
                    .background(palette.windowBG)
            }
            .frame(height: 30)
            .background(palette.windowBG)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.ink).frame(height: 2)
            }

            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.windowBG)
        }
        .overlay(Rectangle().stroke(palette.ink, lineWidth: 2.5))
        .background(
            Rectangle()
                .fill(palette.shadow)
                .offset(x: 5, y: 5)
        )
    }

    // MARK: - Clock Window
    private func clockWindow(compact: Bool) -> some View {
        macWindow(title: "Alarm Clock") {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(coordinator.clock.koreanDateString())
                        .font(.system(size: 24, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.ink)
                    Spacer()
                    if !coordinator.settings.use24HourClock {
                        Text(coordinator.clock.amPmString())
                            .font(.system(size: 18, weight: .heavy, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(palette.ink)
                            .foregroundStyle(palette.windowBG)
                    }
                }

                Spacer(minLength: 0)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(coordinator.clock.hourMinuteString(use24Hour: coordinator.settings.use24HourClock))
                        .font(.system(size: compact ? 136 : 146, weight: .black, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.ink)
                        .minimumScaleFactor(0.72)
                        .lineLimit(1)

                    if coordinator.settings.showSeconds {
                        Text(":\(coordinator.clock.secondString())")
                            .font(.system(size: compact ? 44 : 48, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.subtleInk)
                    }
                }
                .shadow(color: palette.isCRT ? palette.ink.opacity(0.45) : .clear, radius: 10)

                Spacer(minLength: 0)

                HStack {
                    Text("LOCAL TIME · KST")
                    Spacer()
                    Text("UP \(coordinator.systemMonitor.formattedUptime)")
                }
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.subtleInk)
                .padding(.top, 6)
                .overlay(alignment: .top) {
                    Rectangle().fill(palette.ink.opacity(0.35)).frame(height: 1.5)
                }
            }
            .padding(20)
        }
    }

    // MARK: - Weather Window
    private func weatherWindow(compact: Bool) -> some View {
        macWindow(title: "Weather DA — \(coordinator.settings.city.name)") {
            VStack(alignment: .leading, spacing: 10) {
                if let w = coordinator.weather.snapshot {
                    HStack(alignment: .center, spacing: 14) {
                        Image(systemName: w.symbolName)
                            .font(.system(size: compact ? 52 : 72, weight: .bold))
                            .foregroundStyle(palette.ink)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Int(w.temperature.rounded()))°C")
                                .font(.system(size: compact ? 58 : 80, weight: .black, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(palette.ink)
                            Text(w.conditionText)
                                .font(.system(size: 19, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.subtleInk)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 5) {
                            Text("HI \(Int(w.dailyMax.rounded()))° / LO \(Int(w.dailyMin.rounded()))°")
                            Text("FEELS \(Int(w.apparentTemperature.rounded()))°C")
                            Text("RAIN \(w.precipitationProbability)% · HUM \(w.humidity)%")
                        }
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.ink)
                    }

                    Spacer(minLength: 0)

                    if !w.hourly.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(w.hourly.prefix(compact ? 4 : 6)) { pt in
                                VStack(spacing: 4) {
                                    Text(pt.hourLabel)
                                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                                        .foregroundStyle(palette.subtleInk)
                                    Image(systemName: WeatherSnapshot.symbol(for: pt.weatherCode, isDay: pt.isDay))
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundStyle(palette.ink)
                                    Text("\(Int(pt.temperature.rounded()))°")
                                        .font(.system(size: 17, weight: .black, design: .monospaced))
                                        .foregroundStyle(palette.ink)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .overlay(Rectangle().stroke(palette.ink.opacity(0.45), lineWidth: 1.5))
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        retroMetricBox(
                            label: "PM10 미세먼지",
                            value: "\(w.pm10Grade.rawValue) (\(w.pm10.map { "\(Int($0.rounded()))" } ?? "-"))"
                        )
                        retroMetricBox(
                            label: "PM2.5 초미세",
                            value: "\(w.pm25Grade.rawValue) (\(w.pm25.map { "\(Int($0.rounded()))" } ?? "-"))"
                        )
                    }
                } else {
                    Spacer()
                    Text("LOADING WEATHER DATA...")
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.ink)
                    Spacer()
                }
            }
            .padding(16)
        }
    }

    private func retroMetricBox(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.subtleInk)
            Text(value)
                .font(.system(size: 17, weight: .heavy, design: .monospaced))
                .foregroundStyle(palette.ink)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(Rectangle().stroke(palette.ink, lineWidth: 2))
    }

    // MARK: - System Monitor Window
    private func systemWindow(compact: Bool) -> some View {
        let sys = coordinator.systemMonitor
        return macWindow(title: "About This Macintosh") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(sys.chipName)
                        .font(.system(size: 19, weight: .heavy, design: .monospaced))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                    Spacer()
                    Text("[\(sys.coreCount)C · \(sys.thermal.rawValue)]")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.subtleInk)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("CPU LOAD")
                        Spacer()
                        Text(String(format: "%3.0f%%  (USR %.0f%% SYS %.0f%%)", sys.cpuTotal * 100, sys.cpuUser * 100, sys.cpuSystem * 100))
                            .monospacedDigit()
                    }
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.ink)

                    SegmentedBlockBar(
                        progress: sys.cpuTotal,
                        segments: 28,
                        filledColor: palette.ink,
                        emptyColor: palette.ink.opacity(0.14),
                        spacing: 3,
                        cornerRadius: 0
                    )
                    .frame(height: 15)
                    .padding(3)
                    .overlay(Rectangle().stroke(palette.ink, lineWidth: 1.5))
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("MEMORY")
                        Spacer()
                        Text(String(format: "%.1f / %.0f GB (%.0f%%)", sys.memoryUsedGB, sys.memoryTotalGB, sys.memoryFraction * 100))
                            .monospacedDigit()
                    }
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.ink)

                    SegmentedBlockBar(
                        progress: sys.memoryFraction,
                        segments: 28,
                        filledColor: palette.ink,
                        emptyColor: palette.ink.opacity(0.14),
                        spacing: 3,
                        cornerRadius: 0
                    )
                    .frame(height: 15)
                    .padding(3)
                    .overlay(Rectangle().stroke(palette.ink, lineWidth: 1.5))
                }

                if !compact {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("CPU HISTORY (40s)")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.subtleInk)
                        SparklineChart(
                            values: sys.cpuHistory,
                            maxValue: 1.0,
                            strokeColor: palette.ink,
                            fillGradient: LinearGradient(colors: [palette.ink.opacity(0.24), palette.ink.opacity(0.03)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 2
                        )
                        .frame(height: 120)
                        .padding(6)
                        .overlay(Rectangle().stroke(palette.ink, lineWidth: 1.5))
                    }
                }

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("NET I/O")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.subtleInk)
                        Text("DN \(SystemMonitorService.formatSpeed(sys.netDownBytesPerSec))")
                            .font(.system(size: 16, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                        Text("UP \(SystemMonitorService.formatSpeed(sys.netUpBytesPerSec))")
                            .font(.system(size: 16, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                    }
                    .foregroundStyle(palette.ink)
                    .padding(8)
                    .frame(width: 196, alignment: .leading)
                    .overlay(Rectangle().stroke(palette.ink, lineWidth: 2))

                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(sys.volumes.prefix(2)) { vol in
                            HStack(spacing: 6) {
                                Image(systemName: vol.isExternal ? "externaldrive" : "internaldrive")
                                    .font(.system(size: 14, weight: .bold))
                                Text(vol.name)
                                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                    .lineLimit(1)
                                Spacer()
                                Text(vol.formattedShort)
                                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                            }
                            .foregroundStyle(palette.ink)
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .overlay(Rectangle().stroke(palette.ink, lineWidth: 2))
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
        }
    }

    // MARK: - Now Playing Window (Dedicated to Media — Volume lives on Right Rail!)
    private func nowPlayingWindow(compact: Bool) -> some View {
        let np = coordinator.nowPlaying
        return macWindow(title: "SoundPlay — Now Playing") {
            if let track = np.track {
                HStack(spacing: 16) {
                    Group {
                        if let art = np.artwork {
                            Image(nsImage: art)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .saturation(palette.isCRT ? 0 : 0.75)
                                .colorMultiply(palette.isCRT ? palette.ink : .white)
                        } else {
                            ZStack {
                                palette.ink.opacity(0.08)
                                Image(systemName: "opticaldisc")
                                    .font(.system(size: 56))
                                    .foregroundStyle(palette.ink)
                            }
                        }
                    }
                    .frame(width: compact ? 156 : 210, height: compact ? 156 : 210)
                    .clipped()
                    .overlay(Rectangle().stroke(palette.ink, lineWidth: 2.5))

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("[\(track.source.rawValue.uppercased())]")
                                .font(.system(size: 14, weight: .heavy, design: .monospaced))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(palette.ink)
                                .foregroundStyle(palette.windowBG)
                            Spacer()
                            EqualizerBarsView(isPlaying: track.isPlaying, barCount: 6, color: palette.ink, cornerRadius: 0)
                                .frame(width: 44, height: 20)
                        }

                        Text(track.title)
                            .font(.system(size: compact ? 24 : 34, weight: .black, design: .monospaced))
                            .foregroundStyle(palette.ink)
                            .lineLimit(1)

                        Text(track.artist.isEmpty ? track.album : track.artist)
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.subtleInk)
                            .lineLimit(1)

                        Spacer(minLength: 0)

                        let ratio = track.duration > 0 ? min(1, max(0, np.displayPosition / track.duration)) : 0
                        SegmentedBlockBar(
                            progress: ratio,
                            segments: 22,
                            filledColor: palette.ink,
                            emptyColor: palette.ink.opacity(0.15),
                            spacing: 2,
                            cornerRadius: 0
                        )
                        .frame(height: 12)
                        .padding(2)
                        .overlay(Rectangle().stroke(palette.ink, lineWidth: 1.5))

                        HStack {
                            Text("\(NowPlayingService.formatTime(np.displayPosition)) / \(NowPlayingService.formatTime(track.duration))")
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(palette.subtleInk)

                            Spacer()

                            HStack(spacing: 7) {
                                retroButton("<<") { np.previousTrack() }
                                retroButton(track.isPlaying ? "PAUSE" : "PLAY") { np.togglePlayPause() }
                                retroButton(">>") { np.nextTrack() }
                            }
                        }
                    }
                }
                .padding(16)
            } else {
                HStack(spacing: 18) {
                    ZStack {
                        palette.ink.opacity(0.08)
                        Image(systemName: "opticaldisc")
                            .font(.system(size: 56))
                            .foregroundStyle(palette.ink)
                    }
                    .frame(width: 128, height: 128)
                    .overlay(Rectangle().stroke(palette.ink, lineWidth: 2))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("NO AUDIO TRACK")
                            .font(.system(size: 22, weight: .black, design: .monospaced))
                            .foregroundStyle(palette.ink)
                        Text("Apple Music / Spotify\n재생 대기 중...")
                            .font(.system(size: 17, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.subtleInk)
                            .lineSpacing(4)
                    }
                    Spacer()
                }
                .padding(18)
            }
        }
    }

    private func retroButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .heavy, design: .monospaced))
                .foregroundStyle(palette.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(palette.windowBG)
                .overlay(Rectangle().stroke(palette.ink, lineWidth: 2))
                .background(Rectangle().fill(palette.shadow).offset(x: 2, y: 2))
        }
        .buttonStyle(.plain)
    }

    private var retroDitherPattern: some View {
        Canvas { context, size in
            let step: CGFloat = 6
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = (Int(y / step) % 2 == 0) ? 0 : step / 2
                while x < size.width {
                    context.fill(Path(CGRect(x: x, y: y, width: 2, height: 2)), with: .color(palette.ditherDot))
                    x += step
                }
                y += step
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var scanlinesOverlay: some View {
        Canvas { context, size in
            var y: CGFloat = 0
            while y < size.height {
                context.fill(
                    Path(CGRect(x: 0, y: y, width: size.width, height: 1.5)),
                    with: .color(Color.black.opacity(palette.isCRT ? 0.24 : 0.06))
                )
                y += 4
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
