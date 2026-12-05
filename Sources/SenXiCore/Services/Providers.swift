import Foundation

public protocol AirQualityProvider: Sendable {
    func fetch(city: City) async throws -> CityAirSnapshot
}

enum HTTPClient {
    static let defaultTimeout: TimeInterval = 8.0

    static func makeSession(timeout: TimeInterval = defaultTimeout) -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout + 2.0
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }

    static func get(
        url: URL,
        headers: [String: String] = [:],
        timeout: TimeInterval = defaultTimeout
    ) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "GET"
        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("zh-CN,zh;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        let session = makeSession(timeout: timeout)
        defer { session.finishTasksAndInvalidate() }

        do {
            let (data, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw AirQualityError.httpStatus(http.statusCode)
            }
            return data
        } catch let error as AirQualityError {
            throw error
        } catch let urlError as URLError where urlError.code == .timedOut {
            throw AirQualityError.networkTimeout
        } catch {
            throw AirQualityError.apiError("网络异常：\(error.localizedDescription)")
        }
    }
}

// MARK: - WMO Weather Code Mapping & Lifestyle Generator

public enum WeatherClassifier {
    public struct Classification: Sendable {
        public let text: String
        public let symbol: String
        public let atmosphere: AtmosphereMode
    }

    public static func classify(wmoCode: Int, isDay: Bool, windKmh: Double = 6.0) -> Classification {
        switch wmoCode {
        case 0:
            if windKmh >= 28.0 && isDay {
                return Classification(text: "晴", symbol: "wind", atmosphere: .windy)
            }
            return Classification(
                text: "晴",
                symbol: isDay ? "sun.max.fill" : "moon.stars.fill",
                atmosphere: isDay ? .sunny : .clearNight
            )
        case 1:
            return Classification(
                text: "少云",
                symbol: isDay ? "cloud.sun.fill" : "cloud.moon.fill",
                atmosphere: isDay ? .fewClouds : .clearNight
            )
        case 2:
            return Classification(
                text: "多云",
                symbol: isDay ? "cloud.sun.fill" : "cloud.moon.fill",
                atmosphere: isDay ? .cloudy : .clearNight
            )
        case 3:
            return Classification(text: "阴", symbol: "cloud.fill", atmosphere: .overcast)
        case 45, 48:
            return Classification(text: "雾", symbol: "cloud.fog.fill", atmosphere: .fog)
        case 51, 53, 55, 56, 57:
            return Classification(text: "细雨", symbol: "cloud.drizzle.fill", atmosphere: .lightRain)
        case 61, 80:
            return Classification(text: "小雨", symbol: "cloud.rain.fill", atmosphere: .lightRain)
        case 63, 81:
            return Classification(text: "中雨", symbol: "cloud.rain.fill", atmosphere: .heavyRain)
        case 65, 82:
            return Classification(text: "大雨", symbol: "cloud.heavyrain.fill", atmosphere: .heavyRain)
        case 66, 67:
            return Classification(text: "冻雨", symbol: "cloud.sleet.fill", atmosphere: .heavyRain)
        case 71, 85:
            return Classification(text: "小雪", symbol: "cloud.snow.fill", atmosphere: .lightSnow)
        case 73:
            return Classification(text: "中雪", symbol: "cloud.snow.fill", atmosphere: .heavySnow)
        case 75, 77, 86:
            return Classification(text: "大雪", symbol: "snowflake", atmosphere: .heavySnow)
        case 95, 96, 99:
            return Classification(text: "雷阵雨", symbol: "cloud.bolt.rain.fill", atmosphere: .thunderstorm)
        default:
            return Classification(
                text: "多云",
                symbol: isDay ? "cloud.sun.fill" : "cloud.moon.fill",
                atmosphere: .cloudy
            )
        }
    }

    public static func windScale(kmh: Double) -> String {
        switch kmh {
        case ..<6: return "1级微风"
        case ..<12: return "2级轻风"
        case ..<20: return "3级和风"
        case ..<29: return "4级清风"
        case ..<39: return "5级劲风"
        default: return "6级+大风"
        }
    }

    public static func computeLifestyle(
        apparentTempC: Double,
        aqi: Int,
        humidity: Int,
        maxRainProb: Int,
        uvMax: Int
    ) -> [LifestyleTip] {
        let clothes: String
        switch apparentTempC {
        case ...4: clothes = "羽绒服 / 厚大衣"
        case ...11: clothes = "毛衣配风衣"
        case ...17: clothes = "薄毛衣 / 针织衫"
        case ...23: clothes = "长袖衬衣 / 薄外套"
        default: clothes = "短袖透气装"
        }

        let windowTip: String
        if aqi > 150 {
            windowTip = "关窗开净化器"
        } else if aqi > 100 {
            windowTip = "短时通风即可"
        } else if humidity > 85 {
            windowTip = "湿度高慎大开窗"
        } else {
            windowTip = "宜开窗通风"
        }

        let travelTip: String
        if maxRainProb >= 60 {
            travelTip = "记得带伞 · \(maxRainProb)%"
        } else if maxRainProb >= 30 {
            travelTip = "备折伞 · \(maxRainProb)%"
        } else if uvMax >= 6 {
            travelTip = "注意防晒遮阳"
        } else {
            travelTip = "今日无雨"
        }

        return [
            LifestyleTip(badge: "衣", text: clothes),
            LifestyleTip(badge: "窗", text: windowTip),
            LifestyleTip(badge: "行", text: travelTip)
        ]
    }
}

// MARK: - 1. Open-Meteo Full Weather + Forecast + US AQI Provider (Zero-Key)

public struct OpenMeteoProvider: AirQualityProvider {
    public init() {}

    public func fetch(city: City) async throws -> CityAirSnapshot {
        let weatherURLString = "https://api.open-meteo.com/v1/forecast"
            + "?latitude=\(city.latitude)&longitude=\(city.longitude)"
            + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m"
            + "&hourly=temperature_2m,precipitation_probability,weather_code,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max"
            + "&forecast_days=5&timezone=auto"

        let aqURLString = "https://air-quality-api.open-meteo.com/v1/air-quality"
            + "?latitude=\(city.latitude)&longitude=\(city.longitude)"
            + "&current=us_aqi,us_aqi_pm2_5,us_aqi_pm10,us_aqi_ozone,us_aqi_nitrogen_dioxide,us_aqi_sulphur_dioxide,us_aqi_carbon_monoxide"
            + "&hourly=us_aqi&forecast_days=2&timezone=auto"

        guard let weatherURL = URL(string: weatherURLString),
              let aqURL = URL(string: aqURLString) else {
            throw AirQualityError.invalidURL
        }

        async let weatherDataTask = HTTPClient.get(url: weatherURL)
        async let aqDataTask = HTTPClient.get(url: aqURL)

        let aqData = try await aqDataTask
        let weatherData = try? await weatherDataTask

        return try Self.parse(
            airQualityData: aqData,
            weatherData: weatherData,
            city: city
        )
    }

    public static func parse(
        airQualityData: Data,
        weatherData: Data?,
        city: City,
        now: Date = Date()
    ) throws -> CityAirSnapshot {
        guard let aqRoot = try? JSONSerialization.jsonObject(with: airQualityData) as? [String: Any],
              let aqCurrent = aqRoot["current"] as? [String: Any],
              let usAQI = numberToInt(aqCurrent["us_aqi"]) else {
            throw AirQualityError.parseFailed("Open-Meteo 缺少 us_aqi 字段")
        }

        let specs: [(key: String, id: String, name: String)] = [
            ("us_aqi_pm2_5", "pm25", "PM2.5"),
            ("us_aqi_pm10", "pm10", "PM10"),
            ("us_aqi_ozone", "o3", "O₃"),
            ("us_aqi_nitrogen_dioxide", "no2", "NO₂"),
            ("us_aqi_sulphur_dioxide", "so2", "SO₂"),
            ("us_aqi_carbon_monoxide", "co", "CO")
        ]

        var pollutants: [PollutantSubIndex] = []
        for spec in specs {
            if let val = numberToInt(aqCurrent[spec.key]) {
                pollutants.append(PollutantSubIndex(id: spec.id, name: spec.name, value: val))
            }
        }
        let dominant = pollutants.max(by: { $0.value < $1.value })?.name

        let aqHourlyObj = aqRoot["hourly"] as? [String: Any]
        let aqHourlyValues = (aqHourlyObj?["us_aqi"] as? [Any]) ?? []

        var temperatureC: Double?
        var apparentTempC: Double?
        var humidityPercent: Int?
        var windKmh = 6.0
        var wmoCode = 1
        var isDay = true
        var observedRaw = (aqCurrent["time"] as? String) ?? ""
        var sunriseText = "07:20"
        var sunsetText = "18:00"
        var uvMax = 2
        var hourly: [HourlyForecastPoint] = []
        var daily: [DailyForecastPoint] = []

        if let weatherData,
           let wRoot = try? JSONSerialization.jsonObject(with: weatherData) as? [String: Any] {
            if let cur = wRoot["current"] as? [String: Any] {
                temperatureC = numberToDouble(cur["temperature_2m"])
                apparentTempC = numberToDouble(cur["apparent_temperature"]) ?? temperatureC
                humidityPercent = numberToInt(cur["relative_humidity_2m"])
                windKmh = numberToDouble(cur["wind_speed_10m"]) ?? 6.0
                wmoCode = numberToInt(cur["weather_code"]) ?? 1
                isDay = (numberToInt(cur["is_day"]) ?? 1) != 0
                if let t = cur["time"] as? String, !t.isEmpty {
                    observedRaw = t
                }
            }

            if let hObj = wRoot["hourly"] as? [String: Any],
               let hTimes = hObj["time"] as? [String],
               let hTemps = hObj["temperature_2m"] as? [Any] {
                let hRains = (hObj["precipitation_probability"] as? [Any]) ?? []
                let hCodes = (hObj["weather_code"] as? [Any]) ?? []
                let hDays = (hObj["is_day"] as? [Any]) ?? []

                let startIdx = max(0, hTimes.firstIndex(where: { $0 >= observedRaw }) ?? 0)
                for step in 0..<6 {
                    let idx = min(hTimes.count - 1, startIdx + step * 3)
                    guard idx >= 0, idx < hTimes.count, idx < hTemps.count else { continue }
                    let tempVal = numberToInt(hTemps[idx]) ?? Int((temperatureC ?? 15).rounded())
                    let rainVal = idx < hRains.count ? (numberToInt(hRains[idx]) ?? 0) : 0
                    let codeVal = idx < hCodes.count ? (numberToInt(hCodes[idx]) ?? wmoCode) : wmoCode
                    let dayVal = idx < hDays.count ? ((numberToInt(hDays[idx]) ?? 1) != 0) : true
                    let aqiAtHour = idx < aqHourlyValues.count ? (numberToInt(aqHourlyValues[idx]) ?? usAQI) : usAQI
                    let cls = WeatherClassifier.classify(wmoCode: codeVal, isDay: dayVal)

                    hourly.append(HourlyForecastPoint(
                        id: "h-\(step)",
                        timeLabel: step == 0 ? "现在" : AQICNParser.formatObservedTime(hTimes[idx]),
                        tempC: tempVal,
                        rainProb: rainVal,
                        symbolName: cls.symbol,
                        aqi: aqiAtHour
                    ))
                }
            }

            if let dObj = wRoot["daily"] as? [String: Any],
               let dTimes = dObj["time"] as? [String],
               let dMins = dObj["temperature_2m_min"] as? [Any],
               let dMaxs = dObj["temperature_2m_max"] as? [Any] {
                let dCodes = (dObj["weather_code"] as? [Any]) ?? []
                let dRains = (dObj["precipitation_probability_max"] as? [Any]) ?? []
                if let sunrises = dObj["sunrise"] as? [String], let first = sunrises.first {
                    sunriseText = AQICNParser.formatObservedTime(first)
                }
                if let sunsets = dObj["sunset"] as? [String], let first = sunsets.first {
                    sunsetText = AQICNParser.formatObservedTime(first)
                }
                if let uvs = dObj["uv_index_max"] as? [Any], let first = uvs.first {
                    uvMax = numberToInt(first) ?? 2
                }

                for i in 0..<min(5, dTimes.count) {
                    guard i < dMins.count, i < dMaxs.count else { continue }
                    let minV = numberToInt(dMins[i]) ?? 10
                    let maxV = numberToInt(dMaxs[i]) ?? 18
                    let codeV = i < dCodes.count ? (numberToInt(dCodes[i]) ?? 1) : 1
                    let rainV = i < dRains.count ? (numberToInt(dRains[i]) ?? 0) : 0
                    let cls = WeatherClassifier.classify(wmoCode: codeV, isDay: true)
                    daily.append(DailyForecastPoint(
                        id: "d-\(i)",
                        dayLabel: formatWeekdayLabel(isoDate: dTimes[i], index: i),
                        symbolName: cls.symbol,
                        minC: minV,
                        maxC: maxV,
                        rainProb: rainV
                    ))
                }
            }
        }

        let classified = WeatherClassifier.classify(wmoCode: wmoCode, isDay: isDay, windKmh: windKmh)
        let finalAtmosphere: AtmosphereMode
        if usAQI > 150 && [.sunny, .fewClouds, .cloudy].contains(classified.atmosphere) {
            finalAtmosphere = .haze
        } else {
            finalAtmosphere = classified.atmosphere
        }

        let maxRainNextHours = hourly.map(\.rainProb).max() ?? 0
        let lifestyle = WeatherClassifier.computeLifestyle(
            apparentTempC: apparentTempC ?? temperatureC ?? 15.0,
            aqi: usAQI,
            humidity: humidityPercent ?? 60,
            maxRainProb: maxRainNextHours,
            uvMax: uvMax
        )

        return CityAirSnapshot(
            cityID: city.id,
            aqi: usAQI,
            dominantPollutant: dominant,
            pollutants: pollutants,
            temperatureC: temperatureC,
            apparentTempC: apparentTempC,
            humidityPercent: humidityPercent,
            windText: WeatherClassifier.windScale(kmh: windKmh),
            weatherText: classified.text,
            weatherSymbol: classified.symbol,
            atmosphereMode: finalAtmosphere,
            minTempC: daily.first?.minC,
            maxTempC: daily.first?.maxC,
            sunriseText: sunriseText,
            sunsetText: sunsetText,
            uvMax: uvMax,
            hourly: hourly,
            daily: daily,
            lifestyle: lifestyle,
            stationName: "\(city.name) · 实时气象",
            observedAtText: AQICNParser.formatObservedTime(observedRaw),
            fetchedAt: now,
            sourceName: "Open-Meteo 实时",
            sourceURL: city.aqicnPageURL.absoluteString,
            standardLabel: "美标 US AQI"
        )
    }

    private static func formatWeekdayLabel(isoDate: String, index: Int) -> String {
        if index == 0 { return "今天" }
        if index == 1 { return "明天" }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        guard let date = formatter.date(from: isoDate) else { return String(isoDate.suffix(5)) }
        let weekday = Calendar(identifier: .gregorian).component(.weekday, from: date)
        let names = ["", "周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        return (1...7).contains(weekday) ? names[weekday] : String(isoDate.suffix(5))
    }
}

// MARK: - 2. AQICN Web Direct Safe Parser (Zero-Key)

public struct AQICNWebProvider: AirQualityProvider {
    public init() {}

    public func fetch(city: City) async throws -> CityAirSnapshot {
        let data = try await HTTPClient.get(url: city.aqicnPageURL)
        guard let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw AirQualityError.parseFailed("页面编码异常")
        }
        return try AQICNParser.parseAQICNHTML(html: html, city: city)
    }
}

// MARK: - 3. WAQI Official Free API

public struct WAQIAPIProvider: AirQualityProvider {
    private let token: String

    public init(token: String) {
        self.token = token.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func fetch(city: City) async throws -> CityAirSnapshot {
        guard !token.isEmpty else {
            throw AirQualityError.missingCredentials("请先在设置中填写免费的 WAQI Token")
        }
        let encodedSlug = city.aqicnSlug.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? city.aqicnSlug
        let encodedToken = token.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? token
        guard let url = URL(string: "https://api.waqi.info/feed/\(encodedSlug)/?token=\(encodedToken)") else {
            throw AirQualityError.invalidURL
        }
        let data = try await HTTPClient.get(url: url)
        return try AQICNParser.parseWAQIAPIResponse(data: data, city: city)
    }
}

// MARK: - 4. QWeather (和风天气) Air Quality v1 + Real-Time Weather v7

public struct QWeatherProvider: AirQualityProvider {
    private let host: String
    private let apiKey: String

    public init(host: String, apiKey: String) {
        self.host = host
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func fetch(city: City) async throws -> CityAirSnapshot {
        guard !host.isEmpty, !apiKey.isEmpty else {
            throw AirQualityError.missingCredentials("请先在设置中填写和风天气专属 API Host 和 Key")
        }

        let lat = String(format: "%.2f", city.latitude)
        let lon = String(format: "%.2f", city.longitude)

        guard let aqURL = URL(string: "https://\(host)/airquality/v1/current/\(lat)/\(lon)"),
              let weatherURL = URL(string: "https://\(host)/v7/weather/now?location=\(lon),\(lat)") else {
            throw AirQualityError.invalidURL
        }

        let headers = ["X-QW-Api-Key": apiKey]
        async let aqDataTask = HTTPClient.get(url: aqURL, headers: headers)
        async let weatherDataTask = HTTPClient.get(url: weatherURL, headers: headers)

        let aqData = try await aqDataTask
        let weatherData = try? await weatherDataTask

        return try Self.parse(airQualityData: aqData, weatherData: weatherData, city: city)
    }

    public static func parse(
        airQualityData: Data,
        weatherData: Data?,
        city: City,
        now: Date = Date()
    ) throws -> CityAirSnapshot {
        guard let root = try? JSONSerialization.jsonObject(with: airQualityData) as? [String: Any] else {
            throw AirQualityError.parseFailed("和风天气返回非合法 JSON")
        }

        if let errorObj = root["error"] as? [String: Any],
           let detail = errorObj["detail"] as? String {
            throw AirQualityError.apiError("和风天气：\(detail)")
        }

        let container = (root["now"] as? [String: Any]) ?? root
        guard let indexes = container["indexes"] as? [[String: Any]], !indexes.isEmpty else {
            throw AirQualityError.parseFailed("和风天气缺少 indexes 字段")
        }

        let chosenIndex = indexes.first(where: { (($0["code"] as? String) ?? "").lowercased().contains("us") })
            ?? indexes.first(where: { (($0["code"] as? String) ?? "").lowercased() == "aqi" })
            ?? indexes[0]

        guard let aqi = numberToInt(chosenIndex["aqi"]) else {
            throw AirQualityError.parseFailed("和风天气缺少有效 AQI 数值")
        }

        let chosenCode = ((chosenIndex["code"] as? String) ?? "").lowercased()
        let standardLabel = chosenCode.contains("us") ? "美标 US AQI" : (chosenCode == "qaqi" ? "和风 QAQI" : "和风本地 AQI")

        let primaryRaw = (chosenIndex["primaryPollutant"] as? [String: Any])?["code"] as? String
            ?? (chosenIndex["primaryPollutant"] as? String)
        let dominant = AQICNParser.formatDominantPollutant(primaryRaw)

        var pollutants: [PollutantSubIndex] = []
        if let rawPollutants = container["pollutants"] as? [[String: Any]] {
            for item in rawPollutants {
                guard let code = (item["code"] as? String)?.lowercased() else { continue }
                let label = AQICNParser.formatDominantPollutant(code) ?? (item["name"] as? String ?? code.uppercased())
                if let subIndexes = item["subIndexes"] as? [[String: Any]],
                   let matched = subIndexes.first(where: { (($0["code"] as? String) ?? "").lowercased() == chosenCode }) ?? subIndexes.first,
                   let subVal = numberToInt(matched["aqi"]) {
                    pollutants.append(PollutantSubIndex(id: code, name: label, value: subVal))
                }
            }
        }

        var temperatureC: Double?
        var feelsLikeC: Double?
        var humidityPercent: Int?
        var weatherText = "少云"
        var obsTime = (container["pubTime"] as? String) ?? (root["updateTime"] as? String) ?? ""

        if let weatherData,
           let wRoot = try? JSONSerialization.jsonObject(with: weatherData) as? [String: Any],
           let wNow = wRoot["now"] as? [String: Any] {
            temperatureC = numberToDouble(wNow["temp"])
            feelsLikeC = numberToDouble(wNow["feelsLike"]) ?? temperatureC
            humidityPercent = numberToInt(wNow["humidity"])
            if let t = wNow["text"] as? String, !t.isEmpty { weatherText = t }
            if obsTime.isEmpty, let t = wNow["obsTime"] as? String { obsTime = t }
        }

        let lifestyle = WeatherClassifier.computeLifestyle(
            apparentTempC: feelsLikeC ?? temperatureC ?? 15,
            aqi: aqi,
            humidity: humidityPercent ?? 60,
            maxRainProb: 0,
            uvMax: 2
        )

        let fxLink = (root["fxLink"] as? String) ?? city.aqicnPageURL.absoluteString
        return CityAirSnapshot(
            cityID: city.id,
            aqi: aqi,
            dominantPollutant: dominant,
            pollutants: pollutants,
            temperatureC: temperatureC,
            apparentTempC: feelsLikeC,
            humidityPercent: humidityPercent,
            weatherText: weatherText,
            lifestyle: lifestyle,
            stationName: "\(city.name) · 和风天气",
            observedAtText: AQICNParser.formatObservedTime(obsTime),
            fetchedAt: now,
            sourceName: "和风天气",
            sourceURL: fxLink,
            standardLabel: standardLabel
        )
    }
}

// MARK: - Unified Smart Dispatcher (Merges Full Forecast + Selected AQI Source)

public struct SmartAirQualityService: Sendable {
    public init() {}

    public func fetch(city: City, settings: AppSettings) async throws -> CityAirSnapshot {
        switch settings.dataSourceMode {
        case .auto:
            return try await OpenMeteoProvider().fetch(city: city)

        case .aqicnWeb:
            async let weatherTask = OpenMeteoProvider().fetch(city: city)
            async let aqicnTask = AQICNWebProvider().fetch(city: city)
            let weatherBase = try? await weatherTask
            if let station = try? await aqicnTask {
                return merge(base: weatherBase, stationAQI: station)
            }
            if let weatherBase { return weatherBase }
            return try await AQICNWebProvider().fetch(city: city)

        case .waqiAPI:
            async let weatherTask = OpenMeteoProvider().fetch(city: city)
            let station = try await WAQIAPIProvider(token: settings.waqiToken).fetch(city: city)
            let weatherBase = try? await weatherTask
            return merge(base: weatherBase, stationAQI: station)

        case .qweather:
            async let weatherTask = OpenMeteoProvider().fetch(city: city)
            let qweather = try await QWeatherProvider(host: settings.qweatherHost, apiKey: settings.qweatherKey).fetch(city: city)
            let weatherBase = try? await weatherTask
            return merge(base: weatherBase, stationAQI: qweather)
        }
    }

    private func merge(base: CityAirSnapshot?, stationAQI: CityAirSnapshot) -> CityAirSnapshot {
        guard let base else { return stationAQI }
        let atmo: AtmosphereMode = (stationAQI.aqi > 150 && [.sunny, .fewClouds, .cloudy].contains(base.atmosphereMode))
            ? .haze
            : base.atmosphereMode
        return CityAirSnapshot(
            cityID: base.cityID,
            aqi: stationAQI.aqi,
            dominantPollutant: stationAQI.dominantPollutant ?? base.dominantPollutant,
            pollutants: stationAQI.pollutants.isEmpty ? base.pollutants : stationAQI.pollutants,
            temperatureC: stationAQI.temperatureC ?? base.temperatureC,
            apparentTempC: stationAQI.apparentTempC ?? base.apparentTempC,
            humidityPercent: stationAQI.humidityPercent ?? base.humidityPercent,
            windText: base.windText,
            weatherText: base.weatherText,
            weatherSymbol: base.weatherSymbol,
            atmosphereMode: atmo,
            minTempC: base.minTempC,
            maxTempC: base.maxTempC,
            sunriseText: base.sunriseText,
            sunsetText: base.sunsetText,
            uvMax: base.uvMax,
            hourly: base.hourly,
            daily: base.daily,
            lifestyle: WeatherClassifier.computeLifestyle(
                apparentTempC: stationAQI.apparentTempC ?? base.apparentTempC ?? 15,
                aqi: stationAQI.aqi,
                humidity: stationAQI.humidityPercent ?? base.humidityPercent ?? 60,
                maxRainProb: base.hourly.map(\.rainProb).max() ?? 0,
                uvMax: base.uvMax
            ),
            stationName: stationAQI.stationName ?? base.stationName,
            observedAtText: stationAQI.observedAtText.isEmpty ? base.observedAtText : stationAQI.observedAtText,
            fetchedAt: stationAQI.fetchedAt,
            sourceName: stationAQI.sourceName,
            sourceURL: stationAQI.sourceURL,
            standardLabel: stationAQI.standardLabel
        )
    }
}

private func numberToInt(_ any: Any?) -> Int? {
    if let v = any as? Int { return v }
    if let v = any as? Double { return Int(v.rounded()) }
    if let v = any as? String { return Int(v.trimmingCharacters(in: .whitespaces)) }
    return nil
}

private func numberToDouble(_ any: Any?) -> Double? {
    if let v = any as? Double { return v }
    if let v = any as? Int { return Double(v) }
    if let v = any as? String { return Double(v.trimmingCharacters(in: .whitespaces)) }
    return nil
}
