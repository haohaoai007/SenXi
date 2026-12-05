import Foundation

public enum AirQualityError: LocalizedError, Equatable, Sendable {
    case invalidURL
    case networkTimeout
    case httpStatus(Int)
    case missingCredentials(String)
    case parseFailed(String)
    case stationMismatch(expected: String, actual: String)
    case apiError(String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "请求地址无效"
        case .networkTimeout:
            return "请求超时，已保留上次数据"
        case .httpStatus(let code):
            return "服务返回异常状态（HTTP \(code)）"
        case .missingCredentials(let detail):
            return detail
        case .parseFailed(let detail):
            return "数据解析失败：\(detail)"
        case .stationMismatch(let expected, let actual):
            return "站点校验不通过（期望 \(expected)，实际 \(actual)）"
        case .apiError(let message):
            return message
        }
    }
}

/// Safe, pure parser for AQICN HTML embedded JSON and WAQI REST JSON.
/// Never evaluates or executes any remote JavaScript.
public enum AQICNParser {
    /// Parses official WAQI JSON response: `{"status": "ok", "data": { ... }}`.
    public static func parseWAQIAPIResponse(
        data: Data,
        city: City,
        sourceName: String = "WAQI 官方 API",
        now: Date = Date()
    ) throws -> CityAirSnapshot {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AirQualityError.parseFailed("WAQI 返回非合法 JSON")
        }
        let status = (root["status"] as? String)?.lowercased() ?? ""
        guard status == "ok" else {
            let reason = (root["data"] as? String) ?? "WAQI 接口拒绝请求"
            throw AirQualityError.apiError(reason)
        }
        guard let payload = root["data"] as? [String: Any] else {
            throw AirQualityError.parseFailed("WAQI 缺少 data 字段")
        }
        return try buildSnapshot(
            fromAQICNPayload: payload,
            city: city,
            sourceName: sourceName,
            now: now
        )
    }

    /// Safely scans AQICN HTML text for an embedded JSON object containing `"iaqi"` and `"aqi"`,
    /// parses it strictly with JSONSerialization, and validates the station against `city`.
    public static func parseAQICNHTML(
        html: String,
        city: City,
        sourceName: String = "AQICN 网页",
        now: Date = Date()
    ) throws -> CityAirSnapshot {
        let candidates = extractJSONObjects(from: html, anchor: "\"iaqi\"")
        var lastError: Error = AirQualityError.parseFailed("页面中未找到结构化空气质量数据")

        for candidate in candidates {
            guard let jsonData = candidate.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
                continue
            }

            // Some embedded payloads wrap the station under "data" or "feed".
            let payload: [String: Any]
            if let nested = object["data"] as? [String: Any], nested["iaqi"] != nil {
                payload = nested
            } else if let nested = object["feed"] as? [String: Any], nested["iaqi"] != nil {
                payload = nested
            } else {
                payload = object
            }

            do {
                return try buildSnapshot(
                    fromAQICNPayload: payload,
                    city: city,
                    sourceName: sourceName,
                    now: now
                )
            } catch {
                lastError = error
            }
        }

        throw lastError
    }

    /// Extracts balanced `{ ... }` JSON object substrings enclosing each occurrence of `anchor`.
    public static func extractJSONObjects(from text: String, anchor: String) -> [String] {
        var results: [String] = []
        var searchStart = text.startIndex
        var visitedStarts: Set<String.Index> = []

        while let anchorRange = text.range(of: anchor, range: searchStart..<text.endIndex) {
            searchStart = anchorRange.upperBound

            // Walk backward to find the enclosing '{' (try up to 3 enclosing object levels).
            var openCandidates: [String.Index] = []
            var depth = 0
            var idx = anchorRange.lowerBound
            var scannedChars = 0

            while idx > text.startIndex && scannedChars < 12_000 && openCandidates.count < 3 {
                idx = text.index(before: idx)
                scannedChars += 1
                let ch = text[idx]
                if ch == "}" {
                    depth += 1
                } else if ch == "{" {
                    if depth == 0 {
                        openCandidates.append(idx)
                    } else {
                        depth -= 1
                    }
                }
            }

            for openIdx in openCandidates {
                guard !visitedStarts.contains(openIdx) else { continue }
                visitedStarts.insert(openIdx)
                if let extracted = extractBalancedObject(in: text, from: openIdx, maxLength: 60_000) {
                    results.append(extracted)
                }
            }
        }

        return results
    }

    private static func extractBalancedObject(
        in text: String,
        from startIndex: String.Index,
        maxLength: Int
    ) -> String? {
        var idx = startIndex
        var depth = 0
        var inString = false
        var escaped = false
        var count = 0

        while idx < text.endIndex && count < maxLength {
            let ch = text[idx]
            count += 1

            if inString {
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "\"" {
                    inString = false
                }
            } else {
                if ch == "\"" {
                    inString = true
                } else if ch == "{" {
                    depth += 1
                } else if ch == "}" {
                    depth -= 1
                    if depth == 0 {
                        let end = text.index(after: idx)
                        return String(text[startIndex..<end])
                    }
                }
            }

            idx = text.index(after: idx)
        }

        return nil
    }

    private static func buildSnapshot(
        fromAQICNPayload payload: [String: Any],
        city: City,
        sourceName: String,
        now: Date
    ) throws -> CityAirSnapshot {
        guard let aqi = parseInt(payload["aqi"]), aqi >= 0 else {
            throw AirQualityError.parseFailed("缺少有效 AQI 数值")
        }

        let cityObj = payload["city"] as? [String: Any]
        let stationName = (cityObj?["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let stationURL = (cityObj?["url"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let stationGeo = parseGeo(cityObj?["geo"])

        // Validate station identity to prevent city mismatch / wrong redirect.
        try validateStation(
            city: city,
            stationName: stationName,
            stationURL: stationURL,
            stationGeo: stationGeo
        )

        let iaqi = payload["iaqi"] as? [String: Any] ?? [:]
        let pollutantMapping: [(key: String, label: String)] = [
            ("pm25", "PM2.5"),
            ("pm10", "PM10"),
            ("o3", "O₃"),
            ("no2", "NO₂"),
            ("so2", "SO₂"),
            ("co", "CO")
        ]

        var pollutants: [PollutantSubIndex] = []
        for item in pollutantMapping {
            if let entry = iaqi[item.key] as? [String: Any],
               let value = parseDouble(entry["v"]) {
                pollutants.append(
                    PollutantSubIndex(
                        id: item.key,
                        name: item.label,
                        value: Int(value.rounded())
                    )
                )
            }
        }

        let temperatureC = (iaqi["t"] as? [String: Any]).flatMap { parseDouble($0["v"]) }
            ?? (iaqi["temp"] as? [String: Any]).flatMap { parseDouble($0["v"]) }
        let humidityDouble = (iaqi["h"] as? [String: Any]).flatMap { parseDouble($0["v"]) }
        let humidityPercent = humidityDouble.map { Int($0.rounded()) }

        let dominantRaw = (payload["dominentpol"] as? String)?.lowercased()
        let dominantLabel = formatDominantPollutant(dominantRaw)

        let timeObj = payload["time"] as? [String: Any]
        let rawTime = (timeObj?["s"] as? String)
            ?? (timeObj?["iso"] as? String)
            ?? ""
        let observedText = formatObservedTime(rawTime)

        return CityAirSnapshot(
            cityID: city.id,
            aqi: aqi,
            dominantPollutant: dominantLabel,
            pollutants: pollutants,
            temperatureC: temperatureC,
            humidityPercent: humidityPercent,
            stationName: stationName,
            observedAtText: observedText,
            fetchedAt: now,
            sourceName: sourceName,
            sourceURL: stationURL ?? city.aqicnPageURL.absoluteString,
            standardLabel: "美标 US AQI"
        )
    }

    public static func validateStation(
        city: City,
        stationName: String?,
        stationURL: String?,
        stationGeo: (lat: Double, lon: Double)?
    ) throws {
        // If metadata is completely absent, we cannot validate.
        guard stationName != nil || stationURL != nil || stationGeo != nil else {
            return
        }

        let slugTokens = city.aqicnSlug
            .lowercased()
            .split(whereSeparator: { $0 == "/" || $0 == "-" || $0 == "_" })
            .map(String.init)
            .filter { $0.count >= 3 && $0 != "china" && $0 != "usa" }

        let nameLower = (stationName ?? "").lowercased()
        let urlLower = (stationURL ?? "").lowercased()
        let englishLower = city.englishName.lowercased().replacingOccurrences(of: "'", with: "")

        let matchesText =
            nameLower.contains(city.name.lowercased()) ||
            nameLower.contains(englishLower) ||
            urlLower.contains(city.aqicnSlug.lowercased()) ||
            slugTokens.contains { urlLower.contains($0) || nameLower.contains($0) }

        if matchesText {
            return
        }

        // Fall back to coordinate proximity validation (~200 km tolerance for metro area stations).
        if let geo = stationGeo, city.latitude != 0 || city.longitude != 0 {
            let distanceKm = haversineDistanceKm(
                lat1: city.latitude,
                lon1: city.longitude,
                lat2: geo.lat,
                lon2: geo.lon
            )
            if distanceKm <= 200.0 {
                return
            }
        }

        throw AirQualityError.stationMismatch(
            expected: city.name,
            actual: stationName ?? stationURL ?? "未知站点"
        )
    }

    public static func formatDominantPollutant(_ raw: String?) -> String? {
        guard let raw = raw?.lowercased(), !raw.isEmpty else { return nil }
        switch raw {
        case "pm25", "pm2p5", "pm2.5": return "PM2.5"
        case "pm10": return "PM10"
        case "o3": return "O₃"
        case "no2": return "NO₂"
        case "so2": return "SO₂"
        case "co": return "CO"
        default: return raw.uppercased()
        }
    }

    public static func formatObservedTime(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "--:--" }

        // Matches "2026-12-05 14:00:00" or "2026-12-05T14:00"
        if let tRange = trimmed.range(of: #"\d{2}:\d{2}"#, options: .regularExpression) {
            return String(trimmed[tRange])
        }
        return trimmed
    }

    private static func parseInt(_ any: Any?) -> Int? {
        if let intVal = any as? Int { return intVal }
        if let doubleVal = any as? Double { return Int(doubleVal.rounded()) }
        if let strVal = any as? String { return Int(strVal.trimmingCharacters(in: .whitespaces)) }
        return nil
    }

    private static func parseDouble(_ any: Any?) -> Double? {
        if let doubleVal = any as? Double { return doubleVal }
        if let intVal = any as? Int { return Double(intVal) }
        if let strVal = any as? String { return Double(strVal.trimmingCharacters(in: .whitespaces)) }
        return nil
    }

    private static func parseGeo(_ any: Any?) -> (lat: Double, lon: Double)? {
        guard let arr = any as? [Any], arr.count >= 2,
              let lat = parseDouble(arr[0]),
              let lon = parseDouble(arr[1]) else {
            return nil
        }
        return (lat, lon)
    }

    private static func haversineDistanceKm(
        lat1: Double,
        lon1: Double,
        lat2: Double,
        lon2: Double
    ) -> Double {
        let radius = 6371.0
        let dLat = (lat2 - lat1) * .pi / 180
        let dLon = (lon2 - lon1) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1 * .pi / 180) * cos(lat2 * .pi / 180)
            * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return radius * c
    }
}
