import AppKit
import SwiftUI

/// Settings panel: 4-phase adaptive themes, menu bar format, data source, clear metric explanations, and real latency telemetry.
struct SettingsView: View {
    @ObservedObject var store: AirQualityStore
    let palette: ThemePalette
    let onDone: () -> Void

    @State private var waqiTokenDraft: String = ""
    @State private var qweatherHostDraft: String = ""
    @State private var qweatherKeyDraft: String = ""
    @State private var launchAtLogin: Bool = LaunchAtLoginManager.isEnabled
    @State private var launchError: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("森息设置与说明")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.inkPrimary)
                    Text("当前主题：\(palette.label)")
                        .font(.system(size: 10.5))
                        .foregroundColor(palette.inkTertiary)
                }

                Spacer()

                Button("完成") {
                    commitCredentialsAndClose()
                }
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(palette.card)
                .padding(.horizontal, 12)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(palette.accentDeep))
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    // 1. Theme & Menu Bar
                    settingsCard(title: "外观与菜单栏") {
                        Picker("主题模式", selection: Binding(
                            get: { store.settings.themeMode },
                            set: { mode in store.updateSettings({ $0.themeMode = mode }) }
                        )) {
                            ForEach(ThemeMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .font(.system(size: 11.5))

                        Picker("菜单栏样式", selection: Binding(
                            get: { store.settings.menuBarStyle },
                            set: { style in store.updateSettings({ $0.menuBarStyle = style }) }
                        )) {
                            ForEach(MenuBarDisplayStyle.allCases) { style in
                                Text(style.label).tag(style)
                            }
                        }
                        .font(.system(size: 11.5))

                        Picker("自动刷新", selection: Binding(
                            get: { store.settings.refreshIntervalMinutes },
                            set: { mins in store.updateSettings({ $0.refreshIntervalMinutes = mins }) }
                        )) {
                            Text("每 10 分钟").tag(10)
                            Text("每 15 分钟（推荐）").tag(15)
                            Text("每 30 分钟").tag(30)
                        }
                        .font(.system(size: 11.5))

                        Toggle("开机自动启动森息", isOn: Binding(
                            get: { launchAtLogin },
                            set: { newVal in
                                do {
                                    try LaunchAtLoginManager.setEnabled(newVal)
                                    launchAtLogin = newVal
                                    launchError = nil
                                } catch {
                                    launchError = "将森息拖入「应用程序」文件夹后即可开启开机自启"
                                }
                            }
                        ))
                        .font(.system(size: 11.5))
                        .tint(palette.accentDeep)

                        if let launchError {
                            Text(launchError)
                                .font(.system(size: 10))
                                .foregroundColor(palette.amberAccent)
                        }
                    }

                    // 2. Data Source
                    settingsCard(title: "数据源模式") {
                        Picker("", selection: Binding(
                            get: { store.settings.dataSourceMode },
                            set: { mode in store.updateSettings({ $0.dataSourceMode = mode }, triggerRefresh: true) }
                        )) {
                            ForEach(DataSourceMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)

                        if store.settings.dataSourceMode == .waqiAPI {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("WAQI 免费 Token")
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundColor(palette.inkSecondary)
                                    Spacer()
                                    Button("免费申请 ↗") {
                                        if let url = URL(string: "https://aqicn.org/data-platform/token/") {
                                            NSWorkspace.shared.open(url)
                                        }
                                    }
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundColor(palette.accentMid)
                                    .buttonStyle(.plain)
                                }
                                TextField("粘贴你的 WAQI Token", text: $waqiTokenDraft)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 11))
                            }
                        }

                        if store.settings.dataSourceMode == .qweather {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text("和风天气专属 API Host 与 Key（月免费 5 万次）")
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundColor(palette.inkSecondary)
                                    Spacer()
                                    Button("控制台 ↗") {
                                        if let url = URL(string: "https://console.qweather.com/") {
                                            NSWorkspace.shared.open(url)
                                        }
                                    }
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundColor(palette.accentMid)
                                    .buttonStyle(.plain)
                                }
                                TextField("专属 API Host（如 xxx.re.qweatherapi.com）", text: $qweatherHostDraft)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 11))
                                SecureField("粘贴和风 API Key", text: $qweatherKeyDraft)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 11))
                            }
                        }
                    }

                    // 3. Clean Data & Metric Explanations (moved out of main view to keep UI serene)
                    settingsCard(title: "数据来源与指标口径说明") {
                        VStack(alignment: .leading, spacing: 5) {
                            explanationRow("实时数据源", "零后端直连实时气象与空气质量接口，后台按间隔静默刷新并支持合盖唤醒补刷；逐城独立缓存实现点击秒开。")
                            explanationRow("美标 US AQI", "美标在低浓度区间比国内国标更严格，数值通常会比手机自带天气略高（例如国标 50 优时，美标可能已达 90–100）。")
                            explanationRow("空气明细口径", "PM2.5、PM10、O₃ 等数值均为对应污染物的 AQI 分指数（衡量健康影响），而非物理浓度（µg/m³）。")
                            explanationRow("气候地图图层", "原生 Apple MapKit 叠加 AQICN 实时空气质量站点瓦片图层。")
                        }
                    }

                    // 4. Real Measured Latency Telemetry
                    settingsCard(title: "性能与延迟实测") {
                        HStack(spacing: 6) {
                            telemetryPill(label: "冷启动读缓存", value: formatMs(store.telemetry.coldCacheReadMs))
                            telemetryPill(label: "最近弹窗打开", value: formatMs(store.telemetry.lastPopoverOpenMs))
                            telemetryPill(label: "最近网络刷新", value: formatMs(store.telemetry.lastNetworkRefreshMs))
                        }
                    }

                    HStack {
                        Text("森息 SenXi · macOS Apple Silicon 原生版")
                            .font(.system(size: 10))
                            .foregroundColor(palette.inkTertiary)
                        Spacer()
                        Button("退出森息") {
                            NSApplication.shared.terminate(nil)
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: 0xC94444))
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 2)
                }
            }
            .scrollIndicators(.hidden)
            .frame(maxHeight: 455)
        }
        .onAppear {
            waqiTokenDraft = store.settings.waqiToken
            qweatherHostDraft = store.settings.qweatherHost
            qweatherKeyDraft = store.settings.qweatherKey
            launchAtLogin = LaunchAtLoginManager.isEnabled
        }
    }

    private func commitCredentialsAndClose() {
        let changed =
            waqiTokenDraft != store.settings.waqiToken ||
            qweatherHostDraft != store.settings.qweatherHost ||
            qweatherKeyDraft != store.settings.qweatherKey

        if changed {
            store.updateSettings({
                $0.waqiToken = waqiTokenDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                $0.qweatherHost = qweatherHostDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                $0.qweatherKey = qweatherKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            }, triggerRefresh: true)
        }
        onDone()
    }

    private func settingsCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(palette.accentDeep)
            content()
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(palette.card))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(palette.border, lineWidth: 0.75))
    }

    private func explanationRow(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 1.5) {
            Text("• \(title)")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(palette.inkPrimary)
            Text(detail)
                .font(.system(size: 10))
                .foregroundColor(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func telemetryPill(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9.5))
                .foregroundColor(palette.inkTertiary)
            Text(value)
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(palette.inkPrimary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.cardSubtle))
    }

    private func formatMs(_ ms: Double?) -> String {
        guard let ms else { return "--" }
        return ms < 1000 ? String(format: "%.1f ms", ms) : String(format: "%.2f s", ms / 1000.0)
    }
}
