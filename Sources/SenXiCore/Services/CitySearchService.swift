import Foundation

/// Dual-engine free Chinese city geocoder:
/// 1) Open-Meteo Geocoding API (strips 省/市/县/区 suffixes automatically)
/// 2) OpenStreetMap Nominatim Chinese API (great for Chinese counties, towns & provinces)
public enum CitySearchService {
    public static func searchOnline(_ query: String) async -> [City] {
        let raw = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return [] }

        var cleaned = raw
        for suffix in ["省", "市", "县", "区"] {
            if cleaned.count > 1 && cleaned.hasSuffix(suffix) {
                cleaned = String(cleaned.dropLast())
                break
            }
        }

        let cleanedQuery = cleaned
        async let omResults = searchOpenMeteo(cleanedQuery)
        async let osmResults = searchNominatim(raw)

        let combined = await omResults + osmResults
        var deduped: [City] = []
        var seen: Set<String> = []

        for city in combined {
            let key = String(format: "%@-%.1f-%.1f", city.name, city.latitude, city.longitude)
            if !seen.contains(key) {
                seen.insert(key)
                deduped.append(city)
            }
        }
        return Array(deduped.prefix(8))
    }

    private static func searchOpenMeteo(_ query: String) async -> [City] {
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encoded)&count=6&language=zh&format=json"),
              let data = try? await HTTPClient.get(url: url, timeout: 5.0),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = root["results"] as? [[String: Any]] else {
            return []
        }

        return results.compactMap { item in
            guard let idVal = item["id"] as? Int,
                  let name = item["name"] as? String,
                  let lat = item["latitude"] as? Double,
                  let lon = item["longitude"] as? Double else {
                return nil
            }
            let admin1 = item["admin1"] as? String
            let country = item["country"] as? String
            let region = [admin1, country].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
            return City(
                id: "om-\(idVal)",
                name: name,
                region: region,
                englishName: name,
                pinyin: "\(name) \(region)".lowercased(),
                aqicnSlug: name.lowercased(),
                latitude: lat,
                longitude: lon
            )
        }
    }

    private static func searchNominatim(_ query: String) async -> [City] {
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://nominatim.openstreetmap.org/search?q=\(encoded)&format=json&accept-language=zh-CN&limit=6&addressdetails=1"),
              let data = try? await HTTPClient.get(
                url: url,
                headers: ["User-Agent": "SenXi-macOS/1.0 (Personal Air Quality App)"],
                timeout: 5.5
              ),
              let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }

        return list.compactMap { item in
            guard let placeID = item["place_id"] as? Int,
                  let latStr = item["lat"] as? String,
                  let lonStr = item["lon"] as? String,
                  let lat = Double(latStr),
                  let lon = Double(lonStr) else {
                return nil
            }
            let rawName = (item["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let displayFirst = (item["display_name"] as? String)?.split(separator: ",").first.map(String.init)
            let name = (rawName?.isEmpty == false ? rawName : displayFirst) ?? query
            let addr = item["address"] as? [String: Any]
            let province = (addr?["state"] as? String) ?? (addr?["province"] as? String)
            let country = addr?["country"] as? String
            let region = [province, country].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")

            return City(
                id: "osm-\(placeID)",
                name: name,
                region: region,
                englishName: name,
                pinyin: "\(name) \(region)".lowercased(),
                aqicnSlug: name.lowercased(),
                latitude: lat,
                longitude: lon
            )
        }
    }
}
