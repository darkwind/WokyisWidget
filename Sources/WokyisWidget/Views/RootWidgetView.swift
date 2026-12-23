import Observation
import SwiftUI

@MainActor
@Observable
final class RootOverlayState {
    var isHovering: Bool = false
}

struct RootWidgetView: View {
    let coordinator: AppCoordinator
    let overlayState: RootOverlayState

    var body: some View {
        ZStack {
            Group {
                switch coordinator.settings.theme {
                case .standby:
                    StandByThemeView(coordinator: coordinator)
                case .retroMac:
                    RetroMacThemeView(coordinator: coordinator)
                case .modernHUD:
                    ModernHUDThemeView(coordinator: coordinator)
                }
            }
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.25), value: coordinator.settings.theme)

            // Top Hover Quick Switcher (shifted left of right volume rail so it NEVER overlaps volume or bottom cards)
            VStack {
                if overlayState.isHovering {
                    HoverOverlayControls(coordinator: coordinator)
                        .padding(.top, coordinator.settings.theme == .retroMac ? 42 : 12)
                        .padding(.trailing, 96)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                Spacer()
            }

            // Compact Volume Device Toast tucked beside the right vertical volume rail
            HStack {
                Spacer()
                if coordinator.audioVolume.showHUD {
                    VolumeDeviceToast(coordinator: coordinator)
                        .padding(.trailing, 114)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.18), value: coordinator.audioVolume.showHUD)
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                overlayState.isHovering = hovering
            }
        }
    }
}
