import Foundation

/// A monitored city with coordinates + AQICN slug + province/region label.
public struct City: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let region: String
    public let englishName: String
    public let pinyin: String
    public let aqicnSlug: String
    public let latitude: Double
    public let longitude: Double

    public init(
        id: String,
        name: String,
        region: String = "",
        englishName: String = "",
        pinyin: String = "",
        aqicnSlug: String = "",
        latitude: Double,
        longitude: Double
    ) {
        self.id = id
        self.name = name
        self.region = region
        self.englishName = englishName.isEmpty ? name : englishName
        self.pinyin = pinyin.isEmpty ? name.lowercased() : pinyin
        self.aqicnSlug = aqicnSlug.isEmpty ? id : aqicnSlug
        self.latitude = latitude
        self.longitude = longitude
    }

    public var aqicnPageURL: URL {
        let cleaned = aqicnSlug.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let encoded = cleaned.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? cleaned
        return URL(string: "https://aqicn.org/city/\(encoded)/cn/")
            ?? URL(string: "https://aqicn.org/")!
    }
}

/// US EPA AQI 6-level scale.
public enum USLevel: String, Codable, CaseIterable, Sendable {
    case good
    case moderate
    case sensitive
    case unhealthy
    case veryUnhealthy
    case hazardous

    public static func from(aqi: Int) -> USLevel {
        switch aqi {
        case ..<51: return .good
        case 51...100: return .moderate
        case 101...150: return .sensitive
        case 151...200: return .unhealthy
        case 201...300: return .veryUnhealthy
        default: return .hazardous
        }
    }

    public var label: String {
        switch self {
        case .good: return "优"
        case .moderate: return "良"
        case .sensitive: return "轻度污染"
        case .unhealthy: return "中度污染"
        case .veryUnhealthy: return "重度污染"
        case .hazardous: return "严重污染"
        }
    }

    public var shortLabel: String {
        switch self {
        case .good: return "优"
        case .moderate: return "良"
        case .sensitive: return "轻度"
        case .unhealthy: return "中度"
        case .veryUnhealthy: return "重度"
        case .hazardous: return "严重"
        }
    }

    public var healthTip: String {
        switch self {
        case .good: return "空气清透，适合户外畅快呼吸"
        case .moderate: return "空气总体良好，敏感人群稍加留意"
        case .sensitive: return "敏感人群减少长时间户外活动"
        case .unhealthy: return "外出建议佩戴口罩，减少停留"
        case .veryUnhealthy: return "空气较差，建议关闭门窗开净化"
        case .hazardous: return "严重污染，尽量避免户外活动"
        }
    }
}

/// 13 intensity-aware atmospheric sky modes for the immersive banner.
public enum AtmosphereMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case sunny
    case fewClouds
    case cloudy
    case overcast
    case lightRain
    case heavyRain
    case thunderstorm
    case lightSnow
    case heavySnow
    case fog
    case haze
    case clearNight
    case windy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sunny: return "晴空微光"
        case .fewClouds: return "少云清岚"
        case .cloudy: return "多云流岚"
        case .overcast: return "厚阴沉云"
        case .lightRain: return "江南细雨"
        case .heavyRain: return "倾盆大雨"
        case .thunderstorm: return "雷阵雨电"
        case .lightSnow: return "轻盈小雪"
        case .heavySnow: return "纷飞大雪"
        case .fog: return "晨雾弥漫"
        case .haze: return "轻霾薄霭"
        case .clearNight: return "清朗星夜"
        case .windy: return "清风拂过"
        }
    }

    public var usesDarkTextOnSky: Bool {
        switch self {
        case .sunny, .fewClouds, .cloudy, .overcast, .fog, .haze, .windy:
            return true
        case .lightRain, .heavyRain, .thunderstorm, .lightSnow, .heavySnow, .clearNight:
            return false
        }
    }
}

/// Pollutant US AQI sub-index (explicitly sub-index, NOT physical concentration).
public struct PollutantSubIndex: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let value: Int

    public init(id: String, name: String, value: Int) {
        self.id = id
        self.name = name
        self.value = value
    }

    public var level: USLevel { USLevel.from(aqi: value) }
}

public struct HourlyForecastPoint: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let timeLabel: String
    public let tempC: Int
    public let rainProb: Int
    public let symbolName: String
    public let aqi: Int

    public init(id: String, timeLabel: String, tempC: Int, rainProb: Int, symbolName: String, aqi: Int) {
        self.id = id
        self.timeLabel = timeLabel
        self.tempC = tempC
        self.rainProb = rainProb
        self.symbolName = symbolName
        self.aqi = aqi
    }
}

public struct DailyForecastPoint: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let dayLabel: String
    public let symbolName: String
    public let minC: Int
    public let maxC: Int
    public let rainProb: Int

    public init(id: String, dayLabel: String, symbolName: String, minC: Int, maxC: Int, rainProb: Int) {
        self.id = id
        self.dayLabel = dayLabel
        self.symbolName = symbolName
        self.minC = minC
        self.maxC = maxC
        self.rainProb = rainProb
    }
}

public struct LifestyleTip: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let badge: String
    public let text: String

    public init(badge: String, text: String) {
        self.id = badge
        self.badge = badge
        self.text = text
    }
}

/// Unified per-city air quality & micro-climate snapshot, cached independently per city.
public struct CityAirSnapshot: Codable, Equatable, Sendable {
    public let cityID: String
    public let aqi: Int
    public let dominantPollutant: String?
    public let pollutants: [PollutantSubIndex]

    public let temperatureC: Double?
    public let apparentTempC: Double?
    public let humidityPercent: Int?
    public let windText: String
    public let weatherText: String
    public let weatherSymbol: String
    public let atmosphereMode: AtmosphereMode
    public let minTempC: Int?
    public let maxTempC: Int?
    public let sunriseText: String
    public let sunsetText: String
    public let uvMax: Int

    public let hourly: [HourlyForecastPoint]
    public let daily: [DailyForecastPoint]
    public let lifestyle: [LifestyleTip]

    public let stationName: String?
    public let observedAtText: String
    public let fetchedAt: Date
    public let sourceName: String
    public let sourceURL: String
    public let standardLabel: String

    public init(
        cityID: String,
        aqi: Int,
        dominantPollutant: String? = nil,
        pollutants: [PollutantSubIndex] = [],
        temperatureC: Double? = nil,
        apparentTempC: Double? = nil,
        humidityPercent: Int? = nil,
        windText: String = "2级轻风",
        weatherText: String = "少云",
        weatherSymbol: String = "cloud.sun.fill",
        atmosphereMode: AtmosphereMode = .fewClouds,
        minTempC: Int? = nil,
        maxTempC: Int? = nil,
        sunriseText: String = "07:20",
        sunsetText: String = "18:00",
        uvMax: Int = 2,
        hourly: [HourlyForecastPoint] = [],
        daily: [DailyForecastPoint] = [],
        lifestyle: [LifestyleTip] = [],
        stationName: String? = nil,
        observedAtText: String,
        fetchedAt: Date = Date(),
        sourceName: String,
        sourceURL: String,
        standardLabel: String = "美标 US AQI"
    ) {
        self.cityID = cityID
        self.aqi = aqi
        self.dominantPollutant = dominantPollutant
        self.pollutants = pollutants
        self.temperatureC = temperatureC
        self.apparentTempC = apparentTempC
        self.humidityPercent = humidityPercent
        self.windText = windText
        self.weatherText = weatherText
        self.weatherSymbol = weatherSymbol
        self.atmosphereMode = atmosphereMode
        self.minTempC = minTempC
        self.maxTempC = maxTempC
        self.sunriseText = sunriseText
        self.sunsetText = sunsetText
        self.uvMax = uvMax
        self.hourly = hourly
        self.daily = daily
        self.lifestyle = lifestyle
        self.stationName = stationName
        self.observedAtText = observedAtText
        self.fetchedAt = fetchedAt
        self.sourceName = sourceName
        self.sourceURL = sourceURL
        self.standardLabel = standardLabel
    }

    public var level: USLevel { USLevel.from(aqi: aqi) }

    public var roundedTempText: String {
        temperatureC.map { "\(Int($0.rounded()))°" } ?? "--"
    }

    public func isExpired(referenceDate: Date = Date(), ttlSeconds: TimeInterval = 30 * 60) -> Bool {
        referenceDate.timeIntervalSince(fetchedAt) > ttlSeconds
    }

    public func relativeFetchedText(referenceDate: Date = Date()) -> String {
        let elapsed = max(0, Int(referenceDate.timeIntervalSince(fetchedAt)))
        if elapsed < 60 { return "刚刚同步" }
        if elapsed < 3600 { return "\(elapsed / 60) 分钟前同步" }
        return "\(elapsed / 3600) 小时前同步"
    }
}

public struct CityRuntimeState: Equatable, Sendable {
    public var snapshot: CityAirSnapshot?
    public var isRefreshing: Bool = false
    public var lastError: String?
    public var lastAttemptAt: Date?

    public init(
        snapshot: CityAirSnapshot? = nil,
        isRefreshing: Bool = false,
        lastError: String? = nil,
        lastAttemptAt: Date? = nil
    ) {
        self.snapshot = snapshot
        self.isRefreshing = isRefreshing
        self.lastError = lastError
        self.lastAttemptAt = lastAttemptAt
    }

    public var isStale: Bool {
        guard let snapshot else { return false }
        return lastError != nil || snapshot.isExpired()
    }
}

public enum DataSourceMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case auto = "auto"
    case aqicnWeb = "aqicnWeb"
    case waqiAPI = "waqiAPI"
    case qweather = "qweather"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto: return "免配置实时直连（Open-Meteo 全维天气 + US AQI）"
        case .aqicnWeb: return "AQICN 网页实测 + 天气预报融合（免 Key）"
        case .waqiAPI: return "WAQI 官方免费 Token + 天气预报融合"
        case .qweather: return "和风天气 API（需填专属 Host + Key）"
        }
    }
}

public enum ThemeMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case auto = "auto"
    case light = "light"
    case dark = "dark"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto: return "随时间自动流转（清晨 / 白昼 / 薄暮 / 深夜）"
        case .light: return "始终宣纸浅色"
        case .dark: return "始终深松夜色"
        }
    }

    public var next: ThemeMode {
        switch self {
        case .auto: return .light
        case .light: return .dark
        case .dark: return .auto
        }
    }
}

public enum MenuBarDisplayStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case tempAndAQI = "tempAndAQI"
    case aqiOnly = "aqiOnly"
    case tempOnly = "tempOnly"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .tempAndAQI: return "天气图标 + 城市 + 温度 · 空气（如 成都 15° · 62）"
        case .aqiOnly: return "天气图标 + 城市 + 空气指数（如 成都 62）"
        case .tempOnly: return "天气图标 + 城市 + 温度（如 成都 15°）"
        }
    }
}

public struct AppSettings: Codable, Equatable, Sendable {
    public static let maxCities = 5
    public static let defaultRefreshMinutes = 15

    public var cities: [City]
    public var selectedCityID: String
    public var dataSourceMode: DataSourceMode
    public var waqiToken: String
    public var qweatherHost: String
    public var qweatherKey: String
    public var themeMode: ThemeMode
    public var menuBarStyle: MenuBarDisplayStyle
    public var refreshIntervalMinutes: Int

    public init(
        cities: [City] = CityCatalog.defaultCities,
        selectedCityID: String = CityCatalog.defaultCities.first?.id ?? "chengdu",
        dataSourceMode: DataSourceMode = .auto,
        waqiToken: String = "",
        qweatherHost: String = "",
        qweatherKey: String = "",
        themeMode: ThemeMode = .auto,
        menuBarStyle: MenuBarDisplayStyle = .tempAndAQI,
        refreshIntervalMinutes: Int = AppSettings.defaultRefreshMinutes
    ) {
        self.cities = Array(cities.prefix(AppSettings.maxCities))
        self.selectedCityID = selectedCityID
        self.dataSourceMode = dataSourceMode
        self.waqiToken = waqiToken
        self.qweatherHost = qweatherHost
        self.qweatherKey = qweatherKey
        self.themeMode = themeMode
        self.menuBarStyle = menuBarStyle
        self.refreshIntervalMinutes = max(5, refreshIntervalMinutes)
    }
}

public struct PerformanceTelemetry: Equatable, Sendable {
    public var coldCacheReadMs: Double?
    public var lastPopoverOpenMs: Double?
    public var lastNetworkRefreshMs: Double?
    public var lastRefreshDate: Date?

    public init(
        coldCacheReadMs: Double? = nil,
        lastPopoverOpenMs: Double? = nil,
        lastNetworkRefreshMs: Double? = nil,
        lastRefreshDate: Date? = nil
    ) {
        self.coldCacheReadMs = coldCacheReadMs
        self.lastPopoverOpenMs = lastPopoverOpenMs
        self.lastNetworkRefreshMs = lastNetworkRefreshMs
        self.lastRefreshDate = lastRefreshDate
    }
}
