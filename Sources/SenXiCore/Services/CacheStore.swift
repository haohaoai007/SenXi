import Foundation

/// Persists app settings and per-city snapshots atomically as JSON files.
/// Each city has its own cache file so a corrupted or failed city never affects others.
public final class CacheStore: @unchecked Sendable {
    private let baseDirectory: URL
    private let cacheDirectory: URL
    private let settingsURL: URL
    private let fileManager = FileManager.default
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(baseDirectory: URL? = nil) {
        if let baseDirectory {
            self.baseDirectory = baseDirectory
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.baseDirectory = appSupport.appendingPathComponent("SenXi", isDirectory: true)
        }
        self.cacheDirectory = self.baseDirectory.appendingPathComponent("cache", isDirectory: true)
        self.settingsURL = self.baseDirectory.appendingPathComponent("settings.json")

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        ensureDirectories()
    }

    private func ensureDirectories() {
        try? fileManager.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    private func sanitizedFileKey(_ cityID: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let cleaned = cityID.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" }
        return String(cleaned)
    }

    private func cacheFileURL(for cityID: String) -> URL {
        cacheDirectory.appendingPathComponent("\(sanitizedFileKey(cityID)).json")
    }

    // MARK: - Settings

    public func loadSettings() -> AppSettings {
        guard let data = try? Data(contentsOf: settingsURL),
              let decoded = try? decoder.decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        var sanitized = decoded
        if sanitized.cities.isEmpty {
            sanitized.cities = CityCatalog.defaultCities
        }
        if sanitized.cities.count > AppSettings.maxCities {
            sanitized.cities = Array(sanitized.cities.prefix(AppSettings.maxCities))
        }
        if !sanitized.cities.contains(where: { $0.id == sanitized.selectedCityID }) {
            sanitized.selectedCityID = sanitized.cities[0].id
        }
        return sanitized
    }

    public func saveSettings(_ settings: AppSettings) {
        ensureDirectories()
        guard let data = try? encoder.encode(settings) else { return }
        try? data.write(to: settingsURL, options: [.atomic])
    }

    // MARK: - Per-City Snapshots

    public func loadSnapshot(for cityID: String) -> CityAirSnapshot? {
        let url = cacheFileURL(for: cityID)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(CityAirSnapshot.self, from: data)
    }

    public func loadSnapshots(for cities: [City]) -> [String: CityAirSnapshot] {
        var result: [String: CityAirSnapshot] = [:]
        for city in cities {
            if let snapshot = loadSnapshot(for: city.id) {
                result[city.id] = snapshot
            }
        }
        return result
    }

    public func saveSnapshot(_ snapshot: CityAirSnapshot) {
        ensureDirectories()
        guard let data = try? encoder.encode(snapshot) else { return }
        try? data.write(to: cacheFileURL(for: snapshot.cityID), options: [.atomic])
    }

    public func removeSnapshot(for cityID: String) {
        try? fileManager.removeItem(at: cacheFileURL(for: cityID))
    }

    public func clearAllSnapshots() {
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil) else {
            return
        }
        for file in files {
            try? fileManager.removeItem(at: file)
        }
    }
}
