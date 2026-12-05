import Foundation
import XCTest
@testable import SenXiCore

final class SenXiCoreTests: XCTestCase {
    func testUSAQILevelBoundaries() {
        XCTAssertEqual(USLevel.from(aqi: 0), .good)
        XCTAssertEqual(USLevel.from(aqi: 50), .good)
        XCTAssertEqual(USLevel.from(aqi: 51), .moderate)
        XCTAssertEqual(USLevel.from(aqi: 100), .moderate)
        XCTAssertEqual(USLevel.from(aqi: 101), .sensitive)
        XCTAssertEqual(USLevel.from(aqi: 150), .sensitive)
        XCTAssertEqual(USLevel.from(aqi: 151), .unhealthy)
        XCTAssertEqual(USLevel.from(aqi: 200), .unhealthy)
        XCTAssertEqual(USLevel.from(aqi: 201), .veryUnhealthy)
        XCTAssertEqual(USLevel.from(aqi: 300), .veryUnhealthy)
        XCTAssertEqual(USLevel.from(aqi: 301), .hazardous)
    }

    func testProvinceCitySearchIncludingGuizhou() {
        let guizhou = CityCatalog.search("贵州")
        XCTAssertGreaterThanOrEqual(guizhou.count, 8)
        XCTAssertTrue(guizhou.contains(where: { $0.name == "贵阳" }))
        XCTAssertTrue(guizhou.contains(where: { $0.name == "遵义" }))

        let guizhouWithSuffix = CityCatalog.search("贵州省")
        XCTAssertEqual(guizhouWithSuffix.count, guizhou.count)
    }

    func testLunarAndSolarTermOutputNotEmpty() {
        let whisper = LunarCalendar.easternWhisper()
        XCTAssertFalse(whisper.isEmpty)
        XCTAssertFalse(LunarCalendar.lunarDateString().isEmpty)
        XCTAssertFalse(LunarCalendar.solarTermString().isEmpty)
    }

    func testAQICNHTMLSafeJSONExtractionAndStationValidation() throws {
        let chengdu = CityCatalog.defaultCities[0]
        let mockHTML = """
        <!doctype html>
        <html><body><script>
        window.__INITIAL_FEED__ = {"status":"ok","data":{"aqi":68,"dominentpol":"pm25","city":{"name":"Chengdu (成都)","url":"https://aqicn.org/city/chengdu/","geo":[30.5728,104.0668]},"iaqi":{"pm25":{"v":68},"pm10":{"v":45},"o3":{"v":22},"no2":{"v":18},"so2":{"v":4},"co":{"v":6},"t":{"v":14.5},"h":{"v":72}},"time":{"s":"2026-12-05 14:00:00","tz":"+08:00"}}};
        </script></body></html>
        """

        let snapshot = try AQICNParser.parseAQICNHTML(html: mockHTML, city: chengdu)
        XCTAssertEqual(snapshot.cityID, "chengdu")
        XCTAssertEqual(snapshot.aqi, 68)
        XCTAssertEqual(snapshot.level, .moderate)
        XCTAssertEqual(snapshot.dominantPollutant, "PM2.5")
        XCTAssertEqual(snapshot.temperatureC, 14.5)
        XCTAssertEqual(snapshot.humidityPercent, 72)
        XCTAssertEqual(snapshot.observedAtText, "14:00")
        XCTAssertEqual(snapshot.pollutants.count, 6)
    }

    func testAQICNStationMismatchThrows() {
        let chengdu = CityCatalog.defaultCities[0]
        let wrongCityHTML = """
        <script>
        var feed = {"aqi":42,"city":{"name":"Tokyo","url":"https://aqicn.org/city/tokyo/","geo":[35.6762,139.6503]},"iaqi":{"pm25":{"v":42}},"time":{"s":"2026-12-05 14:00:00"}};
        </script>
        """

        XCTAssertThrowsError(try AQICNParser.parseAQICNHTML(html: wrongCityHTML, city: chengdu)) { error in
            guard case AirQualityError.stationMismatch = error else {
                return XCTFail("Expected stationMismatch error, got \(error)")
            }
        }
    }

    func testOpenMeteoFullWeatherAndAQIParsing() throws {
        let wuhan = CityCatalog.defaultCities[1]
        let aqJSON = """
        {
          "current": {
            "time": "2026-12-05T14:00",
            "us_aqi": 84,
            "us_aqi_pm2_5": 84,
            "us_aqi_pm10": 52,
            "us_aqi_ozone": 31,
            "us_aqi_nitrogen_dioxide": 19,
            "us_aqi_sulphur_dioxide": 6,
            "us_aqi_carbon_monoxide": 4
          },
          "hourly": { "us_aqi": [84, 80, 76, 72, 68, 64] }
        }
        """.data(using: .utf8)!
        let weatherJSON = """
        {
          "current": {
            "time": "2026-12-05T14:00",
            "temperature_2m": 12.3,
            "apparent_temperature": 10.1,
            "relative_humidity_2m": 65,
            "wind_speed_10m": 14.2,
            "weather_code": 61,
            "is_day": 1
          },
          "hourly": {
            "time": ["2026-12-05T14:00","2026-12-05T15:00","2026-12-05T16:00","2026-12-05T17:00"],
            "temperature_2m": [12, 11, 10, 9],
            "precipitation_probability": [70, 60, 40, 20],
            "weather_code": [61, 61, 2, 1],
            "is_day": [1, 1, 1, 0]
          },
          "daily": {
            "time": ["2026-12-05","2026-12-06"],
            "weather_code": [61, 0],
            "temperature_2m_min": [8, 7],
            "temperature_2m_max": [14, 16],
            "sunrise": ["2026-12-05T07:05","2026-12-06T07:06"],
            "sunset": ["2026-12-05T17:20","2026-12-06T17:20"],
            "uv_index_max": [3, 5],
            "precipitation_probability_max": [70, 10]
          }
        }
        """.data(using: .utf8)!

        let snapshot = try OpenMeteoProvider.parse(
            airQualityData: aqJSON,
            weatherData: weatherJSON,
            city: wuhan
        )
        XCTAssertEqual(snapshot.aqi, 84)
        XCTAssertEqual(snapshot.weatherText, "小雨")
        XCTAssertEqual(snapshot.atmosphereMode, .lightRain)
        XCTAssertEqual(snapshot.pollutants.count, 6)
        XCTAssertEqual(snapshot.lifestyle.count, 3)
        XCTAssertEqual(snapshot.daily.count, 2)
        XCTAssertEqual(snapshot.sunriseText, "07:05")
    }

    func testPerCityCacheIsolationAndSettingsPersistence() {
        let tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("senxi-test-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = CacheStore(baseDirectory: tempDir)
        let snap1 = CityAirSnapshot(
            cityID: "chengdu",
            aqi: 48,
            observedAtText: "14:00",
            sourceName: "Open-Meteo 实时",
            sourceURL: "https://aqicn.org/city/chengdu/cn/"
        )
        store.saveSnapshot(snap1)
        XCTAssertEqual(store.loadSnapshot(for: "chengdu")?.aqi, 48)
        XCTAssertNil(store.loadSnapshot(for: "shanghai"))

        var settings = AppSettings()
        settings.themeMode = .dark
        settings.cities = Array(CityCatalog.allCities.prefix(5))
        settings.selectedCityID = settings.cities[2].id
        store.saveSettings(settings)

        let reloaded = store.loadSettings()
        XCTAssertEqual(reloaded.cities.count, 5)
        XCTAssertEqual(reloaded.themeMode, .dark)
        XCTAssertEqual(reloaded.selectedCityID, settings.cities[2].id)
    }

    func testSpectrumPositionMonotonic() {
        XCTAssertEqual(SenXiTheme.spectrumPosition(for: 0), 0.0, accuracy: 0.001)
        XCTAssertEqual(SenXiTheme.spectrumPosition(for: 50), 1.0 / 6.0, accuracy: 0.001)
        XCTAssertEqual(SenXiTheme.spectrumPosition(for: 100), 2.0 / 6.0, accuracy: 0.001)
        XCTAssertEqual(SenXiTheme.spectrumPosition(for: 200), 4.0 / 6.0, accuracy: 0.001)
        XCTAssertEqual(SenXiTheme.spectrumPosition(for: 500), 1.0, accuracy: 0.001)
    }
}
