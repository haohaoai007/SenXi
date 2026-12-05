import AppKit
import SwiftUI

enum DetailDrawerTab: String, CaseIterable, Identifiable {
    case hourly
    case aqi
    case daily

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hourly: return "24h 趋势"
        case .aqi: return "空气明细"
        case .daily: return "未来 5 天"
        }
    }
}

/// Unified V3 detail card:
/// Full-bleed unobstructed SkyBannerView -> Cohesive Air Quality Block -> 4 Micro Metrics -> 3 Lifestyle Pills -> 3-Tab Drawer.
struct CityDetailCardView: View {
    let city: City
    let state: CityRuntimeState
    let palette: ThemePalette
    @Binding var drawerTab: DetailDrawerTab
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let snap = state.snapshot {
                SkyBannerView(cityName: city.name, snapshot: snap)

                VStack(alignment: .leading, spacing: 10) {
                    if state.isStale || state.lastError != nil {
                        staleBanner(snapshot: snap)
                    }

                    // Unified Air Quality Block (Number + Level + Dominant + 6-Tier Spectrum)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("空气质量")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(palette.inkSecondary)

                            Text("\(snap.aqi)")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(palette.inkPrimary)

                            Text(snap.level.label)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(SenXiTheme.color(for: snap.level))
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(SenXiTheme.softBackground(for: snap.level)))

                            Spacer(minLength: 4)

                            let tipPrefix = snap.dominantPollutant.map { "首要 \($0) · " } ?? ""
                            Text("\(tipPrefix)\(snap.level.healthTip)")
                                .font(.system(size: 10, weight: .regular))
                                .foregroundColor(palette.inkSecondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }

                        AQISpectrumBar(aqi: snap.aqi, level: snap.level, palette: palette)
                    }

                    // 4 Micro-Climate Chips
                    HStack(spacing: 6) {
                        microChip(
                            title: "体感温度",
                            value: snap.apparentTempC.map { "\(Int($0.rounded()))°C" } ?? "--"
                        )
                        microChip(
                            title: "相对湿度",
                            value: snap.humidityPercent.map { "\($0)%" } ?? "--"
                        )
                        microChip(title: "实时风力", value: snap.windText)
                        microChip(
                            title: "紫外线",
                            value: "\(snap.uvMax <= 2 ? "弱" : snap.uvMax <= 5 ? "中等" : "较强") (\(snap.uvMax))"
                        )
                    }

                    // 3 Minimalist Lifestyle Pills
                    if !snap.lifestyle.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(snap.lifestyle) { tip in
                                HStack(spacing: 5) {
                                    Text(tip.badge)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(palette.accentDeep)
                                        .frame(width: 17, height: 17)
                                        .background(
                                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                .fill(palette.accentTint)
                                        )
                                    Text(tip.text)
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundColor(palette.inkSecondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 5.5)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(palette.canvas)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(palette.border, lineWidth: 0.75)
                                )
                            }
                        }
                    }

                    // 3-Tab Compact Drawer (Switching tabs never resets SkyBannerView above!)
                    HStack(spacing: 4) {
                        ForEach(DetailDrawerTab.allCases) { tab in
                            let isActive = (drawerTab == tab)
                            Button {
                                drawerTab = tab
                            } label: {
                                Text(tab.title)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(isActive ? palette.accentDeep : palette.inkSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                            .fill(isActive ? palette.card : Color.clear)
                                    )
                                    .shadow(color: isActive ? Color.black.opacity(0.06) : .clear, radius: 2, y: 1)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.cardSubtle)
                    )

                    drawerBody(snapshot: snap)
                        .frame(minHeight: 116, alignment: .top)

                    // Clean Footer
                    Divider().overlay(palette.border)

                    HStack {
                        Text("更新于 \(snap.observedAtText)")
                            .font(.system(size: 10))
                            .monospacedDigit()
                            .foregroundColor(palette.inkTertiary)

                        Spacer()

                        Button {
                            let target = URL(string: snap.sourceURL) ?? city.aqicnPageURL
                            NSWorkspace.shared.open(target)
                        } label: {
                            HStack(spacing: 3) {
                                Text("查看 AQICN 监测站")
                                    .font(.system(size: 10, weight: .semibold))
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 8.5, weight: .semibold))
                            }
                            .foregroundColor(palette.accentMid)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            } else {
                emptyOrErrorContent
                    .padding(14)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(palette.card)
        )
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(palette.border, lineWidth: 0.75)
        )
        .shadow(color: palette.cardShadow, radius: 8, x: 0, y: 2)
    }

    // MARK: - Drawer Subviews

    @ViewBuilder
    private func drawerBody(snapshot: CityAirSnapshot) -> some View {
        switch drawerTab {
        case .hourly:
            VStack(spacing: 7) {
                if snapshot.hourly.count >= 2 {
                    HourlyCurveView(points: snapshot.hourly, accentDeep: palette.accentDeep, accentMid: palette.accentMid, cardFill: palette.card)
                        .frame(height: 36)
                }

                HStack(spacing: 4) {
                    ForEach(snapshot.hourly) { item in
                        VStack(spacing: 3) {
                            Text(item.timeLabel)
                                .font(.system(size: 9.5))
                                .monospacedDigit()
                                .foregroundColor(palette.inkTertiary)
                            Image(systemName: item.symbolName)
                                .font(.system(size: 12.5))
                                .foregroundColor(palette.accentMid)
                            Text("\(item.tempC)°")
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(palette.inkPrimary)
                            Text(item.rainProb >= 20 ? "\(item.rainProb)%" : "·")
                                .font(.system(size: 9))
                                .monospacedDigit()
                                .foregroundColor(item.rainProb >= 20 ? Color(hex: 0x3A7CA5) : palette.inkTertiary)
                        }
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(palette.cardSubtle)
                        )
                    }
                }

                SunriseSunsetRow(
                    sunrise: snapshot.sunriseText,
                    sunset: snapshot.sunsetText,
                    palette: palette
                )
            }

        case .aqi:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("各项为空气分指数（数值越高污染越重）")
                        .font(.system(size: 10))
                        .foregroundColor(palette.inkTertiary)
                    Spacer()
                    if let dom = snapshot.dominantPollutant {
                        Text("首要 \(dom)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(palette.inkSecondary)
                    }
                }

                if snapshot.pollutants.isEmpty {
                    Text("当前站点暂未返回细分污染物分指数")
                        .font(.system(size: 11))
                        .foregroundColor(palette.inkTertiary)
                        .padding(.vertical, 12)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)],
                        spacing: 6
                    ) {
                        ForEach(snapshot.pollutants) { item in
                            PollutantRowCard(item: item, palette: palette)
                        }
                    }
                }
            }

        case .daily:
            let allMin = snapshot.daily.map(\.minC).min() ?? 0
            let allMax = snapshot.daily.map(\.maxC).max() ?? 20
            let span = max(1, allMax - allMin)
            let nowTemp = Int((snapshot.temperatureC ?? Double(allMin)).rounded())
            let nowFrac = max(0.0, min(1.0, Double(nowTemp - allMin) / Double(span)))

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("近 5 日气温走势")
                        .font(.system(size: 9.5))
                        .foregroundColor(palette.inkTertiary)
                    Spacer()
                    Text("彩条位置 = 当日冷暖区间（总跨度 \(allMin)°~\(allMax)°）")
                        .font(.system(size: 9.5))
                        .monospacedDigit()
                        .foregroundColor(palette.inkTertiary)
                }

                ForEach(Array(snapshot.daily.enumerated()), id: \.element.id) { idx, day in
                    let leftFrac = Double(day.minC - allMin) / Double(span)
                    let widthFrac = max(0.12, Double(day.maxC - day.minC) / Double(span))
                    HStack(spacing: 6) {
                        Text(day.dayLabel)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(palette.inkPrimary)
                            .frame(width: 34, alignment: .leading)

                        Image(systemName: day.symbolName)
                            .font(.system(size: 12.5))
                            .foregroundColor(palette.accentMid)
                            .frame(width: 18)

                        Text(day.rainProb >= 20 ? "\(day.rainProb)%" : "")
                            .font(.system(size: 9.5))
                            .monospacedDigit()
                            .foregroundColor(Color(hex: 0x3A7CA5))
                            .frame(width: 26, alignment: .leading)

                        Text("\(day.minC)°")
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .foregroundColor(palette.inkTertiary)
                            .frame(width: 24, alignment: .trailing)

                        GeometryReader { geo in
                            let w = geo.size.width
                            ZStack(alignment: .leading) {
                                Capsule().fill(palette.border).frame(height: 5)
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: 0x4A90A4), Color(hex: 0x3D9970), Color(hex: 0xD49B35)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(8, w * widthFrac), height: 5)
                                    .offset(x: w * leftFrac)

                                if idx == 0 {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 7, height: 7)
                                        .overlay(Circle().strokeBorder(palette.accentDeep, lineWidth: 1.5))
                                        .offset(x: max(0, min(w - 7, w * nowFrac - 3.5)))
                                }
                            }
                            .frame(height: 7)
                        }
                        .frame(height: 7)

                        Text("\(day.maxC)°")
                            .font(.system(size: 11, weight: .bold))
                            .monospacedDigit()
                            .foregroundColor(palette.inkPrimary)
                            .frame(width: 24, alignment: .trailing)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: - Helpers

    private func microChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9.5))
                .foregroundColor(palette.inkTertiary)
            Text(value)
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.cardSubtle)
        )
    }

    private func staleBanner(snapshot: CityAirSnapshot) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "clock.badge.exclamationmark")
                .font(.system(size: 11))
                .foregroundColor(palette.amberAccent)
            Text(state.lastError.map { "已保留旧缓存（\(snapshot.relativeFetchedText())）· \($0)" }
                 ?? "缓存已超过 30 分钟（\(snapshot.relativeFetchedText())）")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(palette.amberAccent)
                .lineLimit(2)
            Spacer(minLength: 4)
            Button("重试", action: onRetry)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(palette.accentDeep)
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.amberTint))
    }

    private var emptyOrErrorContent: some View {
        VStack(spacing: 10) {
            HStack {
                Text(city.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(palette.inkPrimary)
                Spacer()
            }
            if state.isRefreshing {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("正在获取 \(city.name) 实时天气与空气数据…")
                        .font(.system(size: 12))
                        .foregroundColor(palette.inkSecondary)
                }
                .padding(.vertical, 28)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 20))
                        .foregroundColor(palette.amberAccent)
                    Text(state.lastError ?? "暂无缓存数据")
                        .font(.system(size: 11.5))
                        .foregroundColor(palette.inkSecondary)
                    Button("重新获取", action: onRetry)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(palette.card)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(palette.accentDeep))
                        .buttonStyle(.plain)
                }
                .padding(.vertical, 18)
            }
        }
    }
}

private struct AQISpectrumBar: View {
    let aqi: Int
    let level: USLevel
    let palette: ThemePalette

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let width = geo.size.width
                let pos = SenXiTheme.spectrumPosition(for: aqi)
                let x = max(6, min(width - 6, width * pos))

                ZStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        ForEach(USLevel.allCases, id: \.self) { seg in
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(SenXiTheme.color(for: seg))
                                .frame(height: 5.5)
                        }
                    }
                    Circle()
                        .fill(Color.white)
                        .frame(width: 11.5, height: 11.5)
                        .overlay(Circle().strokeBorder(SenXiTheme.color(for: level), lineWidth: 2.5))
                        .shadow(color: Color.black.opacity(0.18), radius: 2, y: 1)
                        .offset(x: x - 5.75)
                }
                .frame(height: 12)
            }
            .frame(height: 12)

            HStack {
                Text("0 优"); Spacer(); Text("50 良"); Spacer(); Text("100 轻")
                Spacer(); Text("150 中"); Spacer(); Text("200 重"); Spacer(); Text("300+ 严")
            }
            .font(.system(size: 9))
            .monospacedDigit()
            .foregroundColor(palette.inkTertiary)
        }
    }
}

private struct HourlyCurveView: View {
    let points: [HourlyForecastPoint]
    let accentDeep: Color
    let accentMid: Color
    let cardFill: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let padX: CGFloat = 22
            let padY: CGFloat = 7
            let temps = points.map(\.tempC)
            let minT = temps.min() ?? 0
            let maxT = temps.max() ?? 1
            let span = max(1, maxT - minT)

            let coords: [CGPoint] = points.enumerated().map { idx, pt in
                let fracX = points.count > 1 ? CGFloat(idx) / CGFloat(points.count - 1) : 0.5
                let x = padX + fracX * (w - padX * 2)
                let fracY = CGFloat(pt.tempC - minT) / CGFloat(span)
                let y = h - padY - fracY * (h - padY * 2)
                return CGPoint(x: x, y: y)
            }

            let linePath = smoothPath(coords)
            let fillPath = closedFillPath(linePath: linePath, coords: coords, height: h)

            ZStack {
                fillPath.fill(
                    LinearGradient(
                        colors: [accentMid.opacity(0.22), accentMid.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                linePath.stroke(accentMid, style: StrokeStyle(lineWidth: 2, lineCap: .round))

                ForEach(Array(coords.enumerated()), id: \.offset) { idx, pt in
                    Circle()
                        .fill(idx == 0 ? accentDeep : cardFill)
                        .frame(width: idx == 0 ? 7 : 5, height: idx == 0 ? 7 : 5)
                        .overlay(Circle().strokeBorder(accentMid, lineWidth: 1.5))
                        .position(pt)
                }
            }
        }
    }

    private func smoothPath(_ pts: [CGPoint]) -> Path {
        var path = Path()
        guard let first = pts.first else { return path }
        path.move(to: first)
        for i in 0..<(pts.count - 1) {
            let p0 = pts[i]
            let p1 = pts[i + 1]
            let midX = (p0.x + p1.x) / 2
            path.addCurve(to: p1, control1: CGPoint(x: midX, y: p0.y), control2: CGPoint(x: midX, y: p1.y))
        }
        return path
    }

    private func closedFillPath(linePath: Path, coords: [CGPoint], height: CGFloat) -> Path {
        var fill = linePath
        if let last = coords.last, let first = coords.first {
            fill.addLine(to: CGPoint(x: last.x, y: height))
            fill.addLine(to: CGPoint(x: first.x, y: height))
            fill.closeSubpath()
        }
        return fill
    }
}

private struct SunriseSunsetRow: View {
    let sunrise: String
    let sunset: String
    let palette: ThemePalette

    private var progress: Double {
        let toMin: (String) -> Int = { str in
            let comps = str.split(separator: ":").compactMap { Int($0) }
            return comps.count >= 2 ? comps[0] * 60 + comps[1] : 0
        }
        let s = max(1, toMin(sunrise))
        let e = max(s + 1, toMin(sunset))
        let cal = Calendar.current
        let now = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        if now <= s { return 0 }
        if now >= e { return 1 }
        return Double(now - s) / Double(e - s)
    }

    var body: some View {
        HStack(spacing: 8) {
            Text("日出 \(sunrise)")
                .font(.system(size: 10))
                .monospacedDigit()
                .foregroundColor(palette.inkSecondary)

            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.gilt.opacity(0.22)).frame(height: 3)
                    Capsule().fill(palette.gilt).frame(width: w * progress, height: 3)
                    Circle()
                        .fill(palette.gilt)
                        .frame(width: 8, height: 8)
                        .overlay(Circle().strokeBorder(palette.card, lineWidth: 1.5))
                        .offset(x: max(0, min(w - 8, w * progress - 4)))
                }
                .frame(height: 8)
            }
            .frame(height: 8)

            Text("日落 \(sunset)")
                .font(.system(size: 10))
                .monospacedDigit()
                .foregroundColor(palette.inkSecondary)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.giltTint)
        )
    }
}

private struct PollutantRowCard: View {
    let item: PollutantSubIndex
    let palette: ThemePalette

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.name)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(palette.inkPrimary)
                Spacer()
                Text("\(item.value)")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(palette.inkPrimary)
                Text(item.level.shortLabel)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(SenXiTheme.color(for: item.level))
            }

            GeometryReader { geo in
                let ratio = max(0.06, min(1.0, SenXiTheme.spectrumPosition(for: item.value)))
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.border)
                    Capsule().fill(SenXiTheme.color(for: item.level)).frame(width: geo.size.width * ratio)
                }
            }
            .frame(height: 3.5)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6.5)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.cardSubtle)
        )
    }
}
