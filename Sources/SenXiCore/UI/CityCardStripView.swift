import SwiftUI

/// Unified side-by-side comparison strip for 1 to 5 cities (Weather + Temp + AQI in one glance).
struct CityCardStripView: View {
    let cities: [City]
    let selectedCityID: String
    let cityStates: [String: CityRuntimeState]
    let palette: ThemePalette
    let onSelect: (City) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(cities) { city in
                let state = cityStates[city.id] ?? CityRuntimeState()
                let isSelected = (city.id == selectedCityID)
                CityMiniCard(
                    city: city,
                    state: state,
                    palette: palette,
                    isSelected: isSelected,
                    isCompactFive: cities.count >= 5,
                    action: { onSelect(city) }
                )
            }
        }
    }
}

private struct CityMiniCard: View {
    let city: City
    let state: CityRuntimeState
    let palette: ThemePalette
    let isSelected: Bool
    let isCompactFive: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 3) {
                    Text(city.name)
                        .font(.system(size: isCompactFive ? 11 : 11.5, weight: .semibold))
                        .foregroundColor(isSelected ? palette.accentDeep : palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer(minLength: 0)

                    if let snap = state.snapshot {
                        Image(systemName: snap.weatherSymbol)
                            .font(.system(size: isCompactFive ? 11 : 12, weight: .medium))
                            .foregroundColor(palette.accentMid)
                    } else if state.isRefreshing {
                        ProgressView()
                            .controlSize(.mini)
                            .scaleEffect(0.65)
                    }
                }

                if let snap = state.snapshot {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(snap.roundedTempText)
                            .font(.system(size: isCompactFive ? 18 : 19.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(palette.inkPrimary)
                            .lineLimit(1)

                        Text(snap.weatherText)
                            .font(.system(size: isCompactFive ? 9 : 10, weight: .regular))
                            .foregroundColor(palette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    Text("\(snap.level.shortLabel) \(snap.aqi)")
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(SenXiTheme.color(for: snap.level))
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(SenXiTheme.softBackground(for: snap.level)))
                        .lineLimit(1)
                } else {
                    Text(state.isRefreshing ? "…" : "--")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundColor(palette.inkTertiary)

                    Text(state.lastError != nil ? "离线" : "加载中")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundColor(state.lastError != nil ? palette.amberAccent : palette.inkTertiary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, isCompactFive ? 7 : 8.5)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isSelected ? palette.accentDeep : (isHovered ? palette.borderStrong : palette.border),
                        lineWidth: isSelected ? 1.5 : 0.75
                    )
            )
            .shadow(
                color: isSelected ? palette.accentDeep.opacity(palette.isDark ? 0.25 : 0.12) : palette.cardShadow,
                radius: isSelected ? 6 : 2,
                x: 0,
                y: isSelected ? 2 : 1
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                isHovered = hovering
            }
        }
    }
}
