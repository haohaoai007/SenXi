import SwiftUI

private enum ActivePanel {
    case main
    case cityEditor
    case settings
}

/// Root Popover view pinned to 420pt width, 4-phase adaptive Eastern theme,
/// clean header (zero technical clutter), unified weather+AQI cards, and continuous sky canvas.
public struct PopoverRootView: View {
    @ObservedObject var store: AirQualityStore
    let onToggleMap: () -> Void

    @State private var activePanel: ActivePanel = .main
    @State private var drawerTab: DetailDrawerTab = .hourly

    public init(store: AirQualityStore, onToggleMap: @escaping () -> Void = {}) {
        self.store = store
        self.onToggleMap = onToggleMap
    }

    private var palette: ThemePalette {
        ThemePalette.resolve(mode: store.settings.themeMode)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            switch activePanel {
            case .main:
                headerBar

                CityCardStripView(
                    cities: store.cities,
                    selectedCityID: store.selectedCity.id,
                    cityStates: store.cityStates,
                    palette: palette,
                    onSelect: { city in
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.88)) {
                            store.selectCity(city)
                        }
                    }
                )

                CityDetailCardView(
                    city: store.selectedCity,
                    state: store.selectedCityState,
                    palette: palette,
                    drawerTab: $drawerTab,
                    onRetry: {
                        store.refreshCity(store.selectedCity)
                    }
                )

            case .cityEditor:
                CityEditorView(store: store, palette: palette) {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        activePanel = .main
                    }
                }

            case .settings:
                SettingsView(store: store, palette: palette) {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        activePanel = .main
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 420)
        .background(palette.canvas)
        .preferredColorScheme(palette.isDark ? .dark : .light)
    }

    private var headerBar: some View {
        HStack(spacing: 7) {
            // Emblem + Brand + Lunar/Solar Term Whisper (Zero technical clutter!)
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [palette.emblemA, palette.emblemB],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 24, height: 24)
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(.white)
                }

                Text("森息")
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundColor(palette.inkPrimary)

                Text(LunarCalendar.easternWhisper())
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(palette.gilt)
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(palette.giltTint))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            // 5 Clean Action Buttons
            HStack(spacing: 4) {
                headerIconButton(
                    systemName: themeIconName,
                    help: "快捷切换主题（当前：\(palette.label)）"
                ) {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        store.updateSettings({ $0.themeMode = $0.themeMode.next })
                    }
                }

                headerIconButton(
                    systemName: "map",
                    help: "打开实时空气与气候地图"
                ) {
                    onToggleMap()
                }

                headerIconButton(
                    systemName: "arrow.clockwise",
                    help: "立即刷新全部城市",
                    isSpinning: store.isAnyRefreshing
                ) {
                    store.refreshAll(force: true)
                }

                headerIconButton(
                    systemName: "slider.horizontal.3",
                    help: "管理关注城市（最多 5 个）"
                ) {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        activePanel = .cityEditor
                    }
                }

                headerIconButton(
                    systemName: "gearshape",
                    help: "设置与指标口径说明"
                ) {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        activePanel = .settings
                    }
                }
            }
        }
    }

    private var themeIconName: String {
        switch store.settings.themeMode {
        case .auto: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }

    private func headerIconButton(
        systemName: String,
        help: String,
        isSpinning: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(palette.accentDeep)
                .rotationEffect(.degrees(isSpinning ? 360 : 0))
                .animation(
                    isSpinning
                        ? .linear(duration: 1.0).repeatForever(autoreverses: false)
                        : .default,
                    value: isSpinning
                )
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
