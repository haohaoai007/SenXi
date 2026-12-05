import SwiftUI

/// Inline city management panel supporting:
/// - Instant search across 120+ Chinese & global cities (including province names like "贵州")
/// - Live debounced dual-engine online search (Open-Meteo + OpenStreetMap Nominatim)
/// - Add, remove, replace, reorder up to 5 cities
struct CityEditorView: View {
    @ObservedObject var store: AirQualityStore
    let palette: ThemePalette
    let onDone: () -> Void

    @State private var searchText: String = ""
    @State private var replacingIndex: Int? = nil
    @State private var onlineResults: [City] = []
    @State private var isSearchingOnline: Bool = false
    @State private var searchTask: Task<Void, Never>? = nil

    private var localMatches: [City] {
        let existingIDs = Set(store.cities.map(\.id))
        return CityCatalog.search(searchText).filter { !existingIDs.contains($0.id) }
    }

    private var onlineMatches: [City] {
        let existingIDs = Set(store.cities.map(\.id))
        let localNames = Set(localMatches.map(\.name))
        return onlineResults.filter { !existingIDs.contains($0.id) && !localNames.contains($0.name) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("管理关注城市")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.inkPrimary)
                    Text("最多 \(AppSettings.maxCities) 个城市 · 支持搜省份名、城市名或海外城市")
                        .font(.system(size: 10))
                        .foregroundColor(palette.inkTertiary)
                }

                Spacer()

                Button("恢复默认") {
                    replacingIndex = nil
                    store.resetDefaultCities()
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(palette.inkSecondary)
                .buttonStyle(.plain)

                Button("完成", action: onDone)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(palette.card)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4.5)
                    .background(Capsule().fill(palette.accentDeep))
                    .buttonStyle(.plain)
            }

            // Current cities list
            VStack(spacing: 5) {
                ForEach(Array(store.cities.enumerated()), id: \.element.id) { index, city in
                    let isRep = (replacingIndex == index)
                    HStack(spacing: 8) {
                        Text("\(index + 1)")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundColor(palette.accentDeep)
                            .frame(width: 18, height: 18)
                            .background(Circle().fill(palette.accentTint))

                        VStack(alignment: .leading, spacing: 1) {
                            Text(city.name)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.inkPrimary)
                            Text(city.region.isEmpty ? city.aqicnSlug : city.region)
                                .font(.system(size: 9.5))
                                .foregroundColor(palette.inkTertiary)
                        }

                        Spacer()

                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) { store.moveCity(from: index, to: index - 1) }
                        } label: {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(index == 0 ? palette.inkTertiary.opacity(0.35) : palette.inkSecondary)
                                .frame(width: 22, height: 22)
                        }
                        .disabled(index == 0)
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) { store.moveCity(from: index, to: index + 1) }
                        } label: {
                            Image(systemName: "arrow.down")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(index == store.cities.count - 1 ? palette.inkTertiary.opacity(0.35) : palette.inkSecondary)
                                .frame(width: 22, height: 22)
                        }
                        .disabled(index == store.cities.count - 1)
                        .buttonStyle(.plain)

                        Button {
                            replacingIndex = isRep ? nil : index
                        } label: {
                            Text(isRep ? "取消" : "替换")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundColor(isRep ? palette.card : palette.accentMid)
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(isRep ? palette.accentDeep : palette.accentTint))
                        }
                        .buttonStyle(.plain)

                        Button {
                            if isRep { replacingIndex = nil }
                            withAnimation(.easeInOut(duration: 0.16)) { store.removeCity(city) }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 10.5))
                                .foregroundColor(store.cities.count <= 1 ? palette.inkTertiary.opacity(0.35) : Color(hex: 0xC94444))
                                .frame(width: 22, height: 22)
                        }
                        .disabled(store.cities.count <= 1)
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(isRep ? palette.accentTint : palette.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(isRep ? palette.accentDeep : palette.border, lineWidth: 0.75)
                    )
                }
            }

            if let idx = replacingIndex, store.cities.indices.contains(idx) {
                Text("请在下方选择目标城市，以替换「\(store.cities[idx].name)」")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(palette.accentDeep)
            }

            // Search Box (Native macOS TextField handles Chinese IME seamlessly)
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11))
                    .foregroundColor(palette.inkTertiary)

                TextField("输入省份或城市名（如：贵州、乐山、桂林、京都）", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5))
                    .foregroundColor(palette.inkPrimary)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                        onlineResults = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundColor(palette.inkTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.card))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.borderStrong, lineWidth: 0.75))
            .onChange(of: searchText) { newQuery in
                scheduleOnlineSearch(for: newQuery)
            }

            // Results list (Local instant matches first, then live online results)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if !localMatches.isEmpty {
                        Text(searchText.trimmingCharacters(in: .whitespaces).isEmpty ? "热门城市快选" : "匹配城市（共 \(localMatches.count) 个）")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(palette.inkTertiary)

                        cityGrid(Array(localMatches.prefix(16)))
                    }

                    if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                        if isSearchingOnline {
                            HStack(spacing: 6) {
                                ProgressView().controlSize(.mini)
                                Text("正在联网补充搜索全国县市与海外地名…")
                                    .font(.system(size: 10))
                                    .foregroundColor(palette.inkTertiary)
                            }
                            .padding(.top, 2)
                        } else if !onlineMatches.isEmpty {
                            Text("更多联网结果")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(palette.inkTertiary)
                            cityGrid(onlineMatches)
                        } else if localMatches.isEmpty {
                            Text("未找到「\(searchText)」，可尝试输入城市全名或拼音")
                                .font(.system(size: 11))
                                .foregroundColor(palette.inkTertiary)
                                .padding(.vertical, 6)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)
            .frame(maxHeight: 205)
        }
    }

    private func cityGrid(_ items: [City]) -> some View {
        let canAct = (replacingIndex != nil) || (store.cities.count < AppSettings.maxCities)
        return LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)],
            spacing: 6
        ) {
            ForEach(items) { candidate in
                Button {
                    if let idx = replacingIndex {
                        store.replaceCity(at: idx, with: candidate)
                        replacingIndex = nil
                    } else {
                        store.addCity(candidate)
                    }
                } label: {
                    HStack(spacing: 6) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(candidate.name)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(canAct ? palette.inkPrimary : palette.inkTertiary)
                                .lineLimit(1)
                            if !candidate.region.isEmpty {
                                Text(candidate.region)
                                    .font(.system(size: 9.5))
                                    .foregroundColor(palette.inkTertiary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: replacingIndex != nil ? "arrow.triangle.2.circlepath" : "plus")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(canAct ? palette.accentMid : palette.inkTertiary.opacity(0.4))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6.5)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.card))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.border, lineWidth: 0.75))
                }
                .disabled(!canAct)
                .buttonStyle(.plain)
            }
        }
    }

    private func scheduleOnlineSearch(for query: String) {
        searchTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            onlineResults = []
            isSearchingOnline = false
            return
        }
        isSearchingOnline = true
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 320_000_000)
            guard !Task.isCancelled else { return }
            let found = await CitySearchService.searchOnline(trimmed)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                onlineResults = found
                isSearchingOnline = false
            }
        }
    }
}
