import AppKit
import Combine
import Foundation
import Network

/// Central @MainActor state container implementing cache-first rendering,
/// 15-minute background refresh, sleep/wake recovery, and per-city error isolation.
@MainActor
public final class AirQualityStore: ObservableObject {
    @Published public private(set) var settings: AppSettings
    @Published public private(set) var cityStates: [String: CityRuntimeState] = [:]
    @Published public private(set) var isAnyRefreshing: Bool = false
    @Published public private(set) var isOnline: Bool = true
    @Published public var telemetry: PerformanceTelemetry = PerformanceTelemetry()

    private let cacheStore: CacheStore
    private let service: SmartAirQualityService
    private var refreshTimer: Timer?
    private var wakeObserver: NSObjectProtocol?
    private let pathMonitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.senxi.network-monitor")
    private var lastGlobalRefreshAt: Date?
    private var refreshTasks: [String: Task<Void, Never>] = [:]

    public init(
        cacheStore: CacheStore = CacheStore(),
        service: SmartAirQualityService = SmartAirQualityService()
    ) {
        self.cacheStore = cacheStore
        self.service = service

        let start = CFAbsoluteTimeGetCurrent()
        let loadedSettings = cacheStore.loadSettings()
        let cachedSnapshots = cacheStore.loadSnapshots(for: loadedSettings.cities)
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - start) * 1000.0

        self.settings = loadedSettings
        var initialStates: [String: CityRuntimeState] = [:]
        for city in loadedSettings.cities {
            initialStates[city.id] = CityRuntimeState(snapshot: cachedSnapshots[city.id])
        }
        self.cityStates = initialStates
        self.telemetry.coldCacheReadMs = elapsedMs

        startBackgroundScheduling()
        startSystemMonitors()
    }

    deinit {
        refreshTimer?.invalidate()
        pathMonitor.cancel()
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }
    }

    // MARK: - Computed Properties

    public var cities: [City] {
        settings.cities
    }

    public var selectedCity: City {
        settings.cities.first(where: { $0.id == settings.selectedCityID })
            ?? settings.cities.first
            ?? CityCatalog.defaultCities[0]
    }

    public var selectedCityState: CityRuntimeState {
        cityStates[selectedCity.id] ?? CityRuntimeState()
    }

    // MARK: - Lifecycle & Scheduling

    public func performInitialAsyncRefreshIfNeeded() {
        let shouldRefresh = cities.contains { city in
            guard let snap = cityStates[city.id]?.snapshot else { return true }
            return Date().timeIntervalSince(snap.fetchedAt) >= TimeInterval(settings.refreshIntervalMinutes * 60)
        }
        if shouldRefresh {
            refreshAll(force: false)
        }
    }

    /// Called immediately after Popover opens; never blocks UI rendering.
    public func handlePopoverOpened(openDurationMs: Double) {
        telemetry.lastPopoverOpenMs = openDurationMs

        let staleThreshold = TimeInterval(settings.refreshIntervalMinutes * 60)
        let hasStaleOrMissing = cities.contains { city in
            guard let snap = cityStates[city.id]?.snapshot else { return true }
            return Date().timeIntervalSince(snap.fetchedAt) >= staleThreshold
        }
        if hasStaleOrMissing {
            refreshAll(force: false)
        }
    }

    private func startBackgroundScheduling() {
        refreshTimer?.invalidate()
        let interval = TimeInterval(settings.refreshIntervalMinutes * 60)
        refreshTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshAll(force: false)
            }
        }
    }

    private func startSystemMonitors() {
        // Refresh automatically when Mac wakes from sleep if data is older than interval.
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let interval = TimeInterval(self.settings.refreshIntervalMinutes * 60)
                if let last = self.lastGlobalRefreshAt, Date().timeIntervalSince(last) < interval {
                    return
                }
                self.refreshAll(force: false)
            }
        }

        // Refresh automatically when network recovers after being offline.
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let nowOnline = (path.status == .satisfied)
            Task { @MainActor [weak self] in
                guard let self else { return }
                let wasOffline = !self.isOnline
                self.isOnline = nowOnline
                if wasOffline && nowOnline {
                    self.refreshAll(force: true)
                }
            }
        }
        pathMonitor.start(queue: monitorQueue)
    }

    // MARK: - Refresh Logic (Per-City Isolated)

    public func refreshAll(force: Bool = true) {
        if !force, let last = lastGlobalRefreshAt, Date().timeIntervalSince(last) < 10 {
            return
        }
        lastGlobalRefreshAt = Date()
        let batchStart = CFAbsoluteTimeGetCurrent()
        let targetCities = cities

        Task { @MainActor [weak self] in
            guard let self else { return }
            await withTaskGroup(of: Void.self) { group in
                for city in targetCities {
                    group.addTask { @MainActor [weak self] in
                        await self?.refreshSingleCity(city)
                    }
                }
            }
            self.telemetry.lastNetworkRefreshMs = (CFAbsoluteTimeGetCurrent() - batchStart) * 1000.0
            self.telemetry.lastRefreshDate = Date()
        }
    }

    public func refreshCity(_ city: City) {
        refreshTasks[city.id]?.cancel()
        refreshTasks[city.id] = Task { @MainActor [weak self] in
            await self?.refreshSingleCity(city)
        }
    }

    private func refreshSingleCity(_ city: City) async {
        var state = cityStates[city.id] ?? CityRuntimeState(snapshot: cacheStore.loadSnapshot(for: city.id))
        state.isRefreshing = true
        state.lastAttemptAt = Date()
        cityStates[city.id] = state
        updateGlobalRefreshingFlag()

        let currentSettings = settings
        do {
            let snapshot = try await service.fetch(city: city, settings: currentSettings)
            cacheStore.saveSnapshot(snapshot)
            var updated = cityStates[city.id] ?? CityRuntimeState()
            updated.snapshot = snapshot
            updated.isRefreshing = false
            updated.lastError = nil
            updated.lastAttemptAt = Date()
            cityStates[city.id] = updated
        } catch {
            // Retain existing cached snapshot on failure and surface clear stale reason.
            var updated = cityStates[city.id] ?? CityRuntimeState()
            updated.isRefreshing = false
            updated.lastError = error.localizedDescription
            updated.lastAttemptAt = Date()
            cityStates[city.id] = updated
        }

        updateGlobalRefreshingFlag()
    }

    private func updateGlobalRefreshingFlag() {
        isAnyRefreshing = cityStates.values.contains { $0.isRefreshing }
    }

    // MARK: - City Selection & Management (Max 5, Persisted)

    public func selectCity(_ city: City) {
        guard settings.selectedCityID != city.id else { return }
        settings.selectedCityID = city.id
        cacheStore.saveSettings(settings)
    }

    @discardableResult
    public func addCity(_ city: City) -> Bool {
        guard settings.cities.count < AppSettings.maxCities else { return false }
        guard !settings.cities.contains(where: { $0.id == city.id }) else { return false }

        settings.cities.append(city)
        cacheStore.saveSettings(settings)

        // Hydrate from disk cache if previously seen, then refresh asynchronously.
        cityStates[city.id] = CityRuntimeState(snapshot: cacheStore.loadSnapshot(for: city.id))
        refreshCity(city)
        return true
    }

    public func removeCity(_ city: City) {
        guard settings.cities.count > 1 else { return }
        settings.cities.removeAll { $0.id == city.id }
        if settings.selectedCityID == city.id, let first = settings.cities.first {
            settings.selectedCityID = first.id
        }
        cacheStore.saveSettings(settings)
    }

    public func replaceCity(at index: Int, with newCity: City) {
        guard settings.cities.indices.contains(index) else { return }
        guard !settings.cities.contains(where: { $0.id == newCity.id }) else { return }

        let oldCity = settings.cities[index]
        settings.cities[index] = newCity
        if settings.selectedCityID == oldCity.id {
            settings.selectedCityID = newCity.id
        }
        cacheStore.saveSettings(settings)
        cityStates[newCity.id] = CityRuntimeState(snapshot: cacheStore.loadSnapshot(for: newCity.id))
        refreshCity(newCity)
    }

    public func moveCity(from index: Int, to destination: Int) {
        guard settings.cities.indices.contains(index),
              settings.cities.indices.contains(destination),
              index != destination else {
            return
        }
        let item = settings.cities.remove(at: index)
        settings.cities.insert(item, at: destination)
        cacheStore.saveSettings(settings)
    }

    public func resetDefaultCities() {
        settings.cities = CityCatalog.defaultCities
        settings.selectedCityID = CityCatalog.defaultCities[0].id
        cacheStore.saveSettings(settings)
        for city in settings.cities where cityStates[city.id] == nil {
            cityStates[city.id] = CityRuntimeState(snapshot: cacheStore.loadSnapshot(for: city.id))
        }
        refreshAll(force: true)
    }

    // MARK: - Settings Mutation

    public func updateSettings(_ transform: (inout AppSettings) -> Void, triggerRefresh: Bool = false) {
        let oldInterval = settings.refreshIntervalMinutes
        transform(&settings)
        cacheStore.saveSettings(settings)

        if settings.refreshIntervalMinutes != oldInterval {
            startBackgroundScheduling()
        }
        if triggerRefresh {
            refreshAll(force: true)
        }
    }
}
