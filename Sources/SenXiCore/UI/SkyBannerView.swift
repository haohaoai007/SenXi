import SwiftUI

/// Immersive full-bleed sky banner powered by SwiftUI TimelineView + Canvas.
/// Covers all 13 weather states with authentic Eastern sky palettes and continuous animation
/// that never resets when switching lower drawer tabs.
struct SkyBannerView: View {
    let cityName: String
    let snapshot: CityAirSnapshot

    private var mode: AtmosphereMode { snapshot.atmosphereMode }
    private var darkText: Bool { mode.usesDarkTextOnSky }

    private var primaryColor: Color {
        darkText ? Color(hex: 0x13231C) : Color(hex: 0xF4F8F6)
    }

    private var secondaryColor: Color {
        darkText ? Color(hex: 0x13231C).opacity(0.68) : Color(hex: 0xF4F8F6).opacity(0.78)
    }

    private var iconColor: Color {
        darkText ? Color(hex: 0x1B4332) : Color(hex: 0xF4F8F6)
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    drawSky(ctx: ctx, size: size, t: t, mode: mode)
                }
            }

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(cityName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(primaryColor)

                        let rangeText: String = {
                            if let lo = snapshot.minTempC, let hi = snapshot.maxTempC {
                                return "\(snapshot.weatherText) · 今日 \(lo)°~\(hi)°"
                            }
                            return snapshot.weatherText
                        }()

                        Text(rangeText)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(secondaryColor)
                    }

                    HStack(alignment: .center, spacing: 9) {
                        Text(snapshot.roundedTempText)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(primaryColor)

                        Image(systemName: snapshot.weatherSymbol)
                            .font(.system(size: 25, weight: .medium))
                            .foregroundColor(iconColor)
                    }
                }

                Spacer()

                // Right sky stays completely unobstructed so sun/moon/stars/rain shine cleanly
                Text(mode.displayName)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(secondaryColor)
                    .padding(.bottom, 2)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
        }
        .frame(height: 112)
        .clipped()
    }

    // MARK: - Procedural 13-State Sky Renderer

    private func drawSky(ctx: GraphicsContext, size: CGSize, t: Double, mode: AtmosphereMode) {
        let rect = CGRect(origin: .zero, size: size)
        let skyGradient = Gradient(colors: SenXiTheme.skyColors(for: mode))
        ctx.fill(
            Path(rect),
            with: .linearGradient(skyGradient, startPoint: .zero, endPoint: CGPoint(x: size.width * 0.25, y: size.height))
        )

        switch mode {
        case .sunny:
            drawSunny(ctx: ctx, size: size, t: t)
        case .clearNight:
            drawClearNight(ctx: ctx, size: size, t: t)
        case .fewClouds:
            drawClouds(ctx: ctx, size: size, t: t, count: 4, alpha: 0.56, speedScale: 1.0, stormy: false)
        case .cloudy:
            drawClouds(ctx: ctx, size: size, t: t, count: 6, alpha: 0.62, speedScale: 1.15, stormy: false)
        case .overcast:
            drawClouds(ctx: ctx, size: size, t: t, count: 8, alpha: 0.42, speedScale: 1.2, stormy: true)
        case .lightRain:
            drawClouds(ctx: ctx, size: size, t: t, count: 5, alpha: 0.24, speedScale: 1.3, stormy: true)
            drawRain(ctx: ctx, size: size, t: t, count: 34, heavy: false)
        case .heavyRain:
            drawClouds(ctx: ctx, size: size, t: t, count: 7, alpha: 0.28, speedScale: 1.6, stormy: true)
            drawRain(ctx: ctx, size: size, t: t, count: 74, heavy: true)
        case .thunderstorm:
            drawClouds(ctx: ctx, size: size, t: t, count: 7, alpha: 0.28, speedScale: 1.7, stormy: true)
            drawRain(ctx: ctx, size: size, t: t, count: 74, heavy: true)
            drawLightning(ctx: ctx, size: size, t: t)
        case .lightSnow:
            drawSnow(ctx: ctx, size: size, t: t, count: 28, heavy: false)
        case .heavySnow:
            drawSnow(ctx: ctx, size: size, t: t, count: 66, heavy: true)
        case .fog:
            drawMist(ctx: ctx, size: size, t: t, tint: .white, alpha: 0.26)
        case .haze:
            drawMist(ctx: ctx, size: size, t: t, tint: Color(hex: 0xFAF0DA), alpha: 0.22)
        case .windy:
            drawWindRibbons(ctx: ctx, size: size, t: t)
        }
    }

    private func drawSunny(ctx: GraphicsContext, size: CGSize, t: Double) {
        let center = CGPoint(x: size.width - 42, y: 26)
        let pulse = 1.0 + sin(t * 0.9) * 0.05

        // Pure golden sunlight bloom (zero dust specks!)
        let bloomRadius = 150.0 * pulse
        ctx.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                Gradient(colors: [
                    Color(hex: 0xFFECB3).opacity(0.70),
                    Color(hex: 0xFFE096).opacity(0.26),
                    Color.clear
                ]),
                center: center,
                startRadius: 4,
                endRadius: bloomRadius
            )
        )

        // Slow rotating soft sunrays
        for i in 0..<8 {
            let angle = (Double(i) / 8.0) * .pi * 2.0 + t * 0.05
            var ray = Path()
            let inner: Double = 14
            let outer: Double = 140
            let spread: Double = 0.11
            ray.move(to: CGPoint(x: center.x + cos(angle - spread * 0.4) * inner, y: center.y + sin(angle - spread * 0.4) * inner))
            ray.addLine(to: CGPoint(x: center.x + cos(angle - spread) * outer, y: center.y + sin(angle - spread) * outer))
            ray.addLine(to: CGPoint(x: center.x + cos(angle + spread) * outer, y: center.y + sin(angle + spread) * outer))
            ray.addLine(to: CGPoint(x: center.x + cos(angle + spread * 0.4) * inner, y: center.y + sin(angle + spread * 0.4) * inner))
            ray.closeSubpath()
            ctx.fill(
                ray,
                with: .radialGradient(
                    Gradient(colors: [Color(hex: 0xFFF6D6).opacity(0.28), Color.clear]),
                    center: center,
                    startRadius: inner,
                    endRadius: outer
                )
            )
        }

        // Crisp luminous sun core
        let coreRect = CGRect(x: center.x - 22, y: center.y - 22, width: 44, height: 44)
        ctx.fill(
            Path(ellipseIn: coreRect),
            with: .radialGradient(
                Gradient(colors: [Color(hex: 0xFFFCEB).opacity(0.95), Color(hex: 0xFFE294).opacity(0.55), Color.clear]),
                center: center,
                startRadius: 2,
                endRadius: 22
            )
        )
    }

    private func drawClearNight(ctx: GraphicsContext, size: CGSize, t: Double) {
        let moonCenter = CGPoint(x: size.width - 46, y: 30)

        // Moon glow
        ctx.fill(
            Path(ellipseIn: CGRect(x: moonCenter.x - 56, y: moonCenter.y - 56, width: 112, height: 112)),
            with: .radialGradient(
                Gradient(colors: [Color(hex: 0xE8F4FF).opacity(0.24), Color(hex: 0xB4D7F0).opacity(0.08), Color.clear]),
                center: moonCenter,
                startRadius: 4,
                endRadius: 56
            )
        )

        // Clean crescent moon
        ctx.fill(
            Path(ellipseIn: CGRect(x: moonCenter.x - 11, y: moonCenter.y - 11, width: 22, height: 22)),
            with: .color(Color(hex: 0xF5F9FF).opacity(0.92))
        )
        ctx.fill(
            Path(ellipseIn: CGRect(x: moonCenter.x - 5.5, y: moonCenter.y - 13.5, width: 19.5, height: 19.5)),
            with: .color(Color(hex: 0x112432))
        )

        // 50 deterministic twinkling stars + 7 bright 4-point cross sparkles
        for i in 0..<50 {
            let hx = hash01(i * 17 + 3)
            let hy = hash01(i * 31 + 11)
            let x = 12 + hx * (size.width - 24)
            let y = 8 + hy * (size.height - 20)
            let speed = 1.2 + hash01(i * 7 + 5) * 2.2
            let phase = hash01(i * 13 + 19) * .pi * 2.0
            let alpha = 0.25 + 0.72 * (0.5 + 0.5 * sin(t * speed + phase))

            if i < 7 {
                let arm = 5.0 + hash01(i * 23) * 3.0
                var cross = Path()
                cross.move(to: CGPoint(x: x - arm, y: y))
                cross.addLine(to: CGPoint(x: x + arm, y: y))
                cross.move(to: CGPoint(x: x, y: y - arm))
                cross.addLine(to: CGPoint(x: x, y: y + arm))
                ctx.stroke(cross, with: .color(.white.opacity(alpha * 0.85)), lineWidth: 0.85)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x - 1.4, y: y - 1.4, width: 2.8, height: 2.8)),
                    with: .color(.white.opacity(min(1.0, alpha * 1.1)))
                )
            } else {
                let r = 0.65 + hash01(i * 29) * 0.9
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                    with: .color(Color(hex: 0xF0F8FF).opacity(alpha))
                )
            }
        }

        // Periodic graceful shooting star (every ~5.5 seconds)
        let cycle = t.truncatingRemainder(dividingBy: 5.5)
        if cycle < 0.75 {
            let p = cycle / 0.75
            let seed = Int(floor(t / 5.5))
            let startX = size.width * (0.48 + hash01(seed * 19 + 7) * 0.34)
            let startY = 10.0 + hash01(seed * 41 + 3) * 24.0
            let head = CGPoint(x: startX - p * 120.0, y: startY + p * 44.0)
            let tail = CGPoint(x: head.x + 36.0, y: head.y - 13.2)
            let alpha = sin(p * .pi)
            var meteor = Path()
            meteor.move(to: head)
            meteor.addLine(to: tail)
            ctx.stroke(
                meteor,
                with: .linearGradient(
                    Gradient(colors: [.white.opacity(alpha), Color(hex: 0xB4E0FF).opacity(alpha * 0.35), .clear]),
                    startPoint: head,
                    endPoint: tail
                ),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
            )
        }
    }

    private func drawClouds(ctx: GraphicsContext, size: CGSize, t: Double, count: Int, alpha: Double, speedScale: Double, stormy: Bool) {
        let tint = stormy ? Color(hex: 0xD2E0E6) : .white
        for i in 0..<count {
            let layer = i % 3
            let radius = 24.0 + Double(layer) * 11.0 + hash01(i * 13) * 14.0
            let speed = (8.0 + Double(layer) * 6.5) * speedScale
            let span = size.width + radius * 4.0
            let x = ((hash01(i * 29 + 5) * span + t * speed).truncatingRemainder(dividingBy: span)) - radius * 2.0
            let y = 16.0 + Double(layer) * 13.0 + hash01(i * 17) * 12.0

            let puffs: [(Double, Double, Double)] = [
                (-radius * 0.72, radius * 0.22, radius * 0.68),
                (0, 0, radius),
                (radius * 0.75, radius * 0.20, radius * 0.74),
                (radius * 0.28, -radius * 0.18, radius * 0.62)
            ]
            for (dx, dy, pr) in puffs {
                let c = CGPoint(x: x + dx, y: y + dy)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: c.x - pr, y: c.y - pr, width: pr * 2, height: pr * 2)),
                    with: .radialGradient(
                        Gradient(colors: [tint.opacity(alpha), tint.opacity(alpha * 0.32), .clear]),
                        center: c,
                        startRadius: 2,
                        endRadius: pr
                    )
                )
            }
        }
    }

    private func drawRain(ctx: GraphicsContext, size: CGSize, t: Double, count: Int, heavy: Bool) {
        let wind: Double = heavy ? 0.28 : 0.15
        for i in 0..<count {
            let depth = hash01(i * 11 + 7)
            let speed = (heavy ? 240.0 : 145.0) + depth * (heavy ? 180.0 : 90.0)
            let len = (heavy ? 12.0 : 8.0) + depth * (heavy ? 14.0 : 8.0)
            let cycleH = size.height + len * 2.0
            let phase = (hash01(i * 23 + 3) * cycleH + t * speed).truncatingRemainder(dividingBy: cycleH)
            let y = phase - len
            let baseX = hash01(i * 37 + 13) * (size.width + 80.0)
            let x = baseX - (y / size.height) * (size.height * wind)
            let alpha = (heavy ? 0.26 : 0.22) + depth * 0.36

            var drop = Path()
            drop.move(to: CGPoint(x: x, y: y))
            drop.addLine(to: CGPoint(x: x - len * wind, y: y + len))
            ctx.stroke(
                drop,
                with: .color(Color(hex: 0xDEF2F8).opacity(alpha)),
                style: StrokeStyle(lineWidth: 0.7 + depth * (heavy ? 0.9 : 0.5), lineCap: .round)
            )

            // Bottom splash ripple when drop nears ground
            if y > size.height - 14 && i % 3 == 0 {
                let sp = (y - (size.height - 14)) / 14.0
                let rx = 2.0 + sp * (heavy ? 6.0 : 4.0)
                let ry = rx * 0.32
                let sy = size.height - 4.0
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: x - rx, y: sy - ry, width: rx * 2, height: ry * 2)),
                    with: .color(Color(hex: 0xE2F4FA).opacity((1.0 - sp) * 0.42)),
                    lineWidth: 0.8
                )
            }
        }
    }

    private func drawLightning(ctx: GraphicsContext, size: CGSize, t: Double) {
        let cycle = t.truncatingRemainder(dividingBy: 4.2)
        guard cycle < 0.28 else { return }
        let life = 1.0 - (cycle / 0.28)
        let seed = Int(floor(t / 4.2))

        // Sky flash
        ctx.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .color(Color(hex: 0xEBF4FF).opacity(life * 0.28))
        )

        // Branching bolt
        var x = size.width * (0.38 + hash01(seed * 19 + 3) * 0.48)
        var y = 0.0
        let steps = 7
        var mainPath = Path()
        mainPath.move(to: CGPoint(x: x, y: y))

        for s in 1...steps {
            let nx = x + (hash01(seed * 53 + s * 17) - 0.5) * 30.0
            let ny = Double(s) * (size.height * 0.92 / Double(steps))
            mainPath.addLine(to: CGPoint(x: nx, y: ny))

            if s == 3 || s == 5 {
                var branch = Path()
                branch.move(to: CGPoint(x: nx, y: ny))
                let dir: Double = (s == 3) ? -1 : 1
                branch.addLine(to: CGPoint(x: nx + dir * 20.0, y: ny + 18.0))
                ctx.stroke(branch, with: .color(Color(hex: 0xF0F8FF).opacity(life * 0.85)), lineWidth: 1.0)
            }
            x = nx
            y = ny
        }
        ctx.stroke(mainPath, with: .color(Color(hex: 0xF0F8FF).opacity(life)), lineWidth: 2.0)
    }

    private func drawSnow(ctx: GraphicsContext, size: CGSize, t: Double, count: Int, heavy: Bool) {
        for i in 0..<count {
            let depth = hash01(i * 19 + 5)
            let speedY = (heavy ? 48.0 : 24.0) + depth * (heavy ? 42.0 : 20.0)
            let r = (heavy ? 1.5 : 1.2) + depth * (heavy ? 2.6 : 1.6)
            let cycleH = size.height + 16.0
            let y = ((hash01(i * 31 + 7) * cycleH + t * speedY).truncatingRemainder(dividingBy: cycleH)) - 8.0
            let sway = sin(t * 1.6 + hash01(i * 13) * .pi * 2.0) * 10.0
            let windShift = heavy ? -t * 18.0 : -t * 4.0
            let rawX = hash01(i * 43 + 11) * size.width + sway + windShift
            let x = ((rawX.truncatingRemainder(dividingBy: size.width)) + size.width).truncatingRemainder(dividingBy: size.width)
            let alpha = 0.42 + depth * 0.52

            let c = CGPoint(x: x, y: y)
            ctx.fill(
                Path(ellipseIn: CGRect(x: x - r * 1.4, y: y - r * 1.4, width: r * 2.8, height: r * 2.8)),
                with: .radialGradient(
                    Gradient(colors: [.white.opacity(alpha), Color(hex: 0xF0F8FF).opacity(alpha * 0.45), .clear]),
                    center: c,
                    startRadius: 0.2,
                    endRadius: r * 1.4
                )
            )
        }
    }

    private func drawMist(ctx: GraphicsContext, size: CGSize, t: Double, tint: Color, alpha: Double) {
        for i in 0..<7 {
            let rx = 95.0 + hash01(i * 17) * 80.0
            let ry = 18.0 + hash01(i * 29) * 14.0
            let span = size.width + rx * 2.5
            let x = ((hash01(i * 13) * span + t * (10.0 + Double(i) * 2.0)).truncatingRemainder(dividingBy: span)) - rx * 1.25
            let y = 18.0 + (Double(i) / 7.0) * (size.height - 24.0)
            let rect = CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)
            ctx.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [tint.opacity(alpha), .clear]),
                    center: CGPoint(x: x, y: y),
                    startRadius: 6,
                    endRadius: rx
                )
            )
        }
    }

    private func drawWindRibbons(ctx: GraphicsContext, size: CGSize, t: Double) {
        for i in 0..<6 {
            let len = 95.0 + hash01(i * 19) * 80.0
            let span = size.width + len * 2.0
            let headX = ((hash01(i * 23) * span + t * (115.0 + Double(i) * 18.0)).truncatingRemainder(dividingBy: span)) - len * 0.5
            let baseY = 18.0 + Double(i) * 16.0
            var path = Path()
            for s in 0...12 {
                let frac = Double(s) / 12.0
                let px = headX - len + frac * len
                let py = baseY + sin(t * 2.4 + Double(i) + frac * 4.5) * 4.5
                if s == 0 { path.move(to: CGPoint(x: px, y: py)) }
                else { path.addLine(to: CGPoint(x: px, y: py)) }
            }
            ctx.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [.clear, .white.opacity(0.55), .clear]),
                    startPoint: CGPoint(x: headX - len, y: baseY),
                    endPoint: CGPoint(x: headX, y: baseY)
                ),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
            )
        }
    }

    private func hash01(_ n: Int) -> Double {
        let s = sin(Double(n) * 12.9898 + 78.233) * 43758.5453
        return s - floor(s)
    }
}
