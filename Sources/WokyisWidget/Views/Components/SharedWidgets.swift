import SwiftUI

struct SparklineChart: View {
    let values: [Double]
    let maxValue: Double
    let strokeColor: Color
    let fillGradient: LinearGradient
    var lineWidth: CGFloat = 2.5

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let count = max(values.count, 2)
            let cap = max(maxValue, 0.001)

            ZStack {
                Path { path in
                    for (idx, rawVal) in values.enumerated() {
                        let x = w * CGFloat(idx) / CGFloat(count - 1)
                        let norm = min(1.0, max(0.0, rawVal / cap))
                        let y = h - (h * CGFloat(norm))
                        if idx == 0 {
                            path.move(to: CGPoint(x: x, y: h))
                            path.addLine(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.closeSubpath()
                }
                .fill(fillGradient)

                Path { path in
                    for (idx, rawVal) in values.enumerated() {
                        let x = w * CGFloat(idx) / CGFloat(count - 1)
                        let norm = min(1.0, max(0.0, rawVal / cap))
                        let y = h - (h * CGFloat(norm))
                        if idx == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(strokeColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

struct RingGauge: View {
    let progress: Double
    let color: Color
    let trackColor: Color
    var lineWidth: CGFloat = 14

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, style: StrokeStyle(lineWidth: lineWidth))
            Circle()
                .trim(from: 0, to: min(1.0, max(0.02, progress)))
                .stroke(
                    color,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.45), value: progress)
        }
    }
}

struct SegmentedBlockBar: View {
    let progress: Double
    let segments: Int
    let filledColor: Color
    let emptyColor: Color
    var spacing: CGFloat = 3
    var cornerRadius: CGFloat = 1

    var body: some View {
        let filledCount = Int((min(1.0, max(0.0, progress)) * Double(segments)).rounded())
        HStack(spacing: spacing) {
            ForEach(0..<segments, id: \.self) { idx in
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(idx < filledCount ? filledColor : emptyColor)
            }
        }
    }
}

struct EqualizerBarsView: View {
    let isPlaying: Bool
    let barCount: Int
    let color: Color
    var cornerRadius: CGFloat = 2

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: !isPlaying)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(0..<barCount, id: \.self) { idx in
                    let phase = Double(idx) * 0.95
                    let raw = isPlaying
                        ? (0.22 + 0.78 * abs(sin(t * 4.2 + phase) * cos(t * 2.1 + phase * 0.6)))
                        : 0.16
                    GeometryReader { geo in
                        VStack {
                            Spacer(minLength: 0)
                            RoundedRectangle(cornerRadius: cornerRadius)
                                .fill(color)
                                .frame(height: max(4, geo.size.height * CGFloat(raw)))
                        }
                    }
                }
            }
        }
    }
}

struct AirQualityBadgeColor {
    static func color(for grade: AirQualityGrade, nightTint: Bool = false) -> Color {
        if nightTint { return Color(red: 1.0, green: 0.28, blue: 0.22) }
        switch grade {
        case .good: return Color(red: 0.25, green: 0.85, blue: 0.55)
        case .moderate: return Color(red: 0.35, green: 0.75, blue: 1.0)
        case .bad: return Color(red: 1.0, green: 0.68, blue: 0.22)
        case .veryBad: return Color(red: 1.0, green: 0.32, blue: 0.32)
        case .unknown: return Color.gray
        }
    }
}

struct HoverOverlayControls: View {
    let coordinator: AppCoordinator

    var body: some View {
        HStack(spacing: 10) {
            // Theme quick switcher
            ForEach(WidgetTheme.allCases) { theme in
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        coordinator.settings.theme = theme
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: theme.iconName)
                            .font(.system(size: 14, weight: .semibold))
                        Text(theme.shortName)
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        coordinator.settings.theme == theme
                            ? Color.white.opacity(0.24)
                            : Color.clear,
                        in: Capsule()
                    )
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }

            Divider()
                .frame(height: 18)
                .background(Color.white.opacity(0.3))

            // Layout toggle
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    coordinator.settings.layoutMode = coordinator.settings.layoutMode == .dashboard ? .focus : .dashboard
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: coordinator.settings.layoutMode == .dashboard ? "rectangle.split.2x2" : "rectangle.split.2x1")
                        .font(.system(size: 14, weight: .semibold))
                    Text(coordinator.settings.layoutMode == .dashboard ? "4위젯" : "포커스")
                        .font(.system(size: 15, weight: .semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .foregroundStyle(.white)
            }
            .buttonStyle(.plain)

            if coordinator.settings.layoutMode == .focus {
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        coordinator.settings.cycleFocusPanel()
                    }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(7)
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }

            Divider()
                .frame(height: 18)
                .background(Color.white.opacity(0.3))

            // Settings button
            Button {
                coordinator.windowController.openSettingsWindow()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .padding(7)
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial.opacity(0.92), in: Capsule())
        .background(Color.black.opacity(0.65), in: Capsule())
        .overlay(
            Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
    }
}

enum VerticalVolumeStyle {
    case standby(fill: Color, track: Color, cardBG: Color, border: Color, primary: Color, secondary: Color)
    case retro(ink: Color, subtleInk: Color, windowBG: Color, shadow: Color)
    case hud(colors: [Color], track: Color, panelBG: Color, border: Color, primary: Color, muted: Color)
}

struct VerticalVolumeRail: View {
    let audio: AudioVolumeService
    let style: VerticalVolumeStyle

    private var effectiveLevel: Double {
        audio.isMuted ? 0.0 : audio.volume
    }

    var body: some View {
        switch style {
        case .standby(let fill, let track, let cardBG, let border, let primary, let secondary):
            standbyRail(fill: fill, track: track, cardBG: cardBG, border: border, primary: primary, secondary: secondary)
        case .retro(let ink, let subtleInk, let windowBG, let shadow):
            retroRail(ink: ink, subtleInk: subtleInk, windowBG: windowBG, shadow: shadow)
        case .hud(let colors, let track, let panelBG, let border, let primary, let muted):
            hudRail(colors: colors, track: track, panelBG: panelBG, border: border, primary: primary, muted: muted)
        }
    }

    // MARK: - StandBy Vertical Rail
    private func standbyRail(fill: Color, track: Color, cardBG: Color, border: Color, primary: Color, secondary: Color) -> some View {
        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text("VOL")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(secondary)
                Text(audio.isMuted ? "--" : "\(audio.percentage)")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(audio.isMuted ? secondary : primary)
            }

            GeometryReader { geo in
                let h = max(1, geo.size.height)
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(track)
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(fill)
                        .frame(height: max(effectiveLevel > 0 ? 14 : 0, h * CGFloat(effectiveLevel)))
                        .animation(.easeOut(duration: 0.12), value: effectiveLevel)
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            let ratio = 1.0 - min(1.0, max(0.0, Double(gesture.location.y / h)))
                            audio.setVolume(ratio, showToast: false)
                        }
                )
            }
            .frame(width: 34)
            .frame(maxHeight: .infinity)

            Button {
                audio.toggleMute(showToast: true)
            } label: {
                Image(systemName: audio.symbolName)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(audio.isMuted ? secondary : primary)
                    .frame(width: 48, height: 44)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 18)
        .padding(.horizontal, 12)
        .frame(width: 84)
        .frame(maxHeight: .infinity)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(audio.showHUD ? fill.opacity(0.8) : border, lineWidth: audio.showHUD ? 2 : 1.2)
        )
    }

    // MARK: - Retro Mac Vertical Rail
    private func retroRail(ink: Color, subtleInk: Color, windowBG: Color, shadow: Color) -> some View {
        VStack(spacing: 0) {
            // Classic mini title bar
            ZStack {
                VStack(spacing: 3) {
                    ForEach(0..<4, id: \.self) { _ in
                        Rectangle().fill(ink.opacity(0.75)).frame(height: 1.5)
                    }
                }
                .padding(.horizontal, 6)
                Text(" VOL ")
                    .font(.system(size: 14, weight: .heavy, design: .monospaced))
                    .foregroundStyle(ink)
                    .background(windowBG)
            }
            .frame(height: 28)
            .background(windowBG)
            .overlay(alignment: .bottom) {
                Rectangle().fill(ink).frame(height: 2)
            }

            VStack(spacing: 12) {
                Text(audio.isMuted ? "MUTE" : "\(audio.percentage)%")
                    .font(.system(size: 18, weight: .black, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(audio.isMuted ? subtleInk : ink)

                GeometryReader { geo in
                    let h = max(1, geo.size.height)
                    let segments = 24
                    let filled = Int((effectiveLevel * Double(segments)).rounded())
                    VStack(spacing: 3) {
                        ForEach((0..<segments).reversed(), id: \.self) { idx in
                            Rectangle()
                                .fill(idx < filled ? ink : ink.opacity(0.14))
                        }
                    }
                    .padding(4)
                    .overlay(Rectangle().stroke(ink, lineWidth: 2))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { gesture in
                                let ratio = 1.0 - min(1.0, max(0.0, Double(gesture.location.y / h)))
                                audio.setVolume(ratio, showToast: false)
                            }
                    )
                }
                .frame(width: 40)
                .frame(maxHeight: .infinity)

                Button {
                    audio.toggleMute(showToast: true)
                } label: {
                    Image(systemName: audio.symbolName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(ink)
                        .frame(width: 48, height: 38)
                        .background(windowBG)
                        .overlay(Rectangle().stroke(ink, lineWidth: 2))
                        .background(Rectangle().fill(shadow).offset(x: 2, y: 2))
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(windowBG)
        }
        .frame(width: 84)
        .frame(maxHeight: .infinity)
        .overlay(Rectangle().stroke(ink, lineWidth: 2.5))
        .background(Rectangle().fill(shadow).offset(x: 5, y: 5))
    }

    // MARK: - Modern HUD Vertical Rail
    private func hudRail(colors: [Color], track: Color, panelBG: Color, border: Color, primary: Color, muted: Color) -> some View {
        let accent = colors.first ?? primary
        return VStack(spacing: 0) {
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(accent)
                    .frame(width: 3, height: 14)
                Text("VOL")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .overlay(alignment: .bottom) {
                Rectangle().fill(border.opacity(0.6)).frame(height: 1)
            }

            VStack(spacing: 12) {
                Text(audio.isMuted ? "MUTE" : "\(audio.percentage)%")
                    .font(.system(size: 19, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(audio.isMuted ? muted : primary)

                GeometryReader { geo in
                    let h = max(1, geo.size.height)
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 10).fill(track)
                        RoundedRectangle(cornerRadius: 10)
                            .fill(LinearGradient(colors: colors, startPoint: .bottom, endPoint: .top))
                            .frame(height: max(effectiveLevel > 0 ? 10 : 0, h * CGFloat(effectiveLevel)))
                            .animation(.easeOut(duration: 0.12), value: effectiveLevel)
                    }
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(border, lineWidth: 1))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { gesture in
                                let ratio = 1.0 - min(1.0, max(0.0, Double(gesture.location.y / h)))
                                audio.setVolume(ratio, showToast: false)
                            }
                    )
                }
                .frame(width: 30)
                .frame(maxHeight: .infinity)

                Button {
                    audio.toggleMute(showToast: true)
                } label: {
                    Image(systemName: audio.symbolName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(audio.isMuted ? muted : primary)
                        .frame(width: 48, height: 42)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 10)
            .frame(maxHeight: .infinity)
        }
        .frame(width: 84)
        .frame(maxHeight: .infinity)
        .background(panelBG, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(audio.showHUD ? accent.opacity(0.85) : border, lineWidth: audio.showHUD ? 2 : 1.2)
        )
    }
}

struct VolumeDeviceToast: View {
    let coordinator: AppCoordinator

    var body: some View {
        let audio = coordinator.audioVolume
        let isRetro = coordinator.settings.theme == .retroMac
        let night = coordinator.settings.theme == .standby && coordinator.settings.standbyNightTint
        let accent: Color = {
            if night { return Color(red: 1.0, green: 0.24, blue: 0.18) }
            switch coordinator.settings.theme {
            case .standby: return .white
            case .retroMac:
                switch coordinator.settings.retroPalette {
                case .classicPlatinum: return Color(red: 0.08, green: 0.08, blue: 0.08)
                case .amberCRT: return Color(red: 1.0, green: 0.71, blue: 0.12)
                case .greenCRT: return Color(red: 0.25, green: 1.0, blue: 0.45)
                }
            case .modernHUD: return Color(red: 0.22, green: 0.78, blue: 1.0)
            }
        }()
        let bg: Color = {
            if isRetro {
                switch coordinator.settings.retroPalette {
                case .classicPlatinum: return Color(red: 0.96, green: 0.95, blue: 0.91)
                case .amberCRT: return Color(red: 0.11, green: 0.06, blue: 0.0)
                case .greenCRT: return Color(red: 0.02, green: 0.09, blue: 0.04)
                }
            }
            return Color.black.opacity(0.88)
        }()

        HStack(spacing: 12) {
            Image(systemName: audio.symbolName)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(accent)
            Text(audio.outputDeviceName)
                .font(.system(size: 16, weight: .bold, design: isRetro ? .monospaced : .rounded))
                .foregroundStyle(accent.opacity(0.82))
                .lineLimit(1)
            Text(audio.isMuted ? "음소거" : "\(audio.percentage)%")
                .font(.system(size: 20, weight: .black, design: isRetro ? .monospaced : .rounded))
                .monospacedDigit()
                .foregroundStyle(accent)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(bg, in: RoundedRectangle(cornerRadius: isRetro ? 0 : 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isRetro ? 0 : 16, style: .continuous)
                .stroke(accent.opacity(isRetro ? 1.0 : 0.3), lineWidth: isRetro ? 2 : 1.2)
        )
        .shadow(color: .black.opacity(0.45), radius: isRetro ? 0 : 14, x: isRetro ? 4 : 0, y: isRetro ? 4 : 6)
    }
}
