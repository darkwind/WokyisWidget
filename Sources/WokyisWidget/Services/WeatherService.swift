import Foundation
import Observation

struct HourlyWeatherPoint: Identifiable, Sendable {
    let id: String
    let hourLabel: String
    let temperature: Double
    let weatherCode: Int
    let isDay: Bool
}

enum AirQualityGrade: String, Sendable {
    case good = "좋음"
    case moderate = "보통"
    case bad = "나쁨"
    case veryBad = "매우나쁨"
    case unknown = "-"

    static func fromPM10(_ value: Double?) -> AirQualityGrade {
        guard let value else { return .unknown }
        switch value {
        case ..<31: return .good
        case ..<81: return .moderate
        case ..<151: return .bad
        default: return .veryBad
        }
    }

    static func fromPM25(_ value: Double?) -> AirQualityGrade {
        guard let value else { return .unknown }
        switch value {
        case ..<16: return .good
        case ..<36: return .moderate
        case ..<76: return .bad
        default: return .veryBad
        }
    }
}

struct WeatherSnapshot: Sendable {
    let temperature: Double
    let apparentTemperature: Double
    let humidity: Int
    let windSpeedKmh: Double
    let weatherCode: Int
    let isDay: Bool
    let dailyMax: Double
    let dailyMin: Double
    let precipitationProbability: Int
    let pm10: Double?
    let pm25: Double?
    let hourly: [HourlyWeatherPoint]
    let updatedAt: Date

    var conditionText: String {
        Self.description(for: weatherCode)
    }

    var symbolName: String {
        Self.symbol(for: weatherCode, isDay: isDay)
    }

    var pm10Grade: AirQualityGrade { AirQualityGrade.fromPM10(pm10) }
    var pm25Grade: AirQualityGrade { AirQualityGrade.fromPM25(pm25) }

    static func description(for code: Int) -> String {
        switch code {
        case 0: return "맑음"
        case 1: return "대체로 맑음"
        case 2: return "구름 조금"
        case 3: return "흐림"
        case 45, 48: return "안개"
        case 51, 53, 55: return "이슬비"
        case 56, 57: return "어는 이슬비"
        case 61, 63, 65: return "비"
        case 66, 67: return "어는 비"
        case 71, 73, 75, 77: return "눈"
        case 80, 81, 82: return "소나기"
        case 85, 86: return "눈보라"
        case 95: return "뇌우"
        case 96, 99: return "우박 뇌우"
        default: return "맑음"
        }
    }

    static func symbol(for code: Int, isDay: Bool) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55, 56, 57: return "cloud.drizzle.fill"
        case 61, 63, 65, 66, 67, 80, 81, 82: return "cloud.rain.fill"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return isDay ? "sun.max.fill" : "moon.stars.fill"
        }
    }
}

@MainActor
@Observable
final class WeatherService {
    var snapshot: WeatherSnapshot?
    var isLoading: Bool = false
    var errorMessage: String?

    private var currentCity: WeatherCity
    private var refreshTask: Task<Void, Never>?

    init(city: WeatherCity) {
        self.currentCity = city
    }

    func start() {
        guard refreshTask == nil else { return }
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.refresh()
                try? await Task.sleep(for: .seconds(900))
            }
        }
    }

    func stop() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    func updateCity(_ city: WeatherCity) {
        guard city != currentCity else { return }
        currentCity = city
        Task {
            await refresh()
        }
    }

    func refresh() async {
        let city = currentCity
        isLoading = true
        defer { isLoading = false }

        do {
            async let forecastResult = Self.fetchForecast(lat: city.latitude, lon: city.longitude)
            async let airQualityResult = Self.fetchAirQuality(lat: city.latitude, lon: city.longitude)

            let forecast = try await forecastResult
            let air = try? await airQualityResult

            let nowHourPrefix = Self.currentHourPrefix()
            var hourlyPoints: [HourlyWeatherPoint] = []
            if let times = forecast.hourly?.time,
               let temps = forecast.hourly?.temperature_2m,
               let codes = forecast.hourly?.weather_code,
               let isDays = forecast.hourly?.is_day {
                let startIndex = times.firstIndex(where: { $0 >= nowHourPrefix }) ?? 0
                let endIndex = min(times.count, startIndex + 6)
                for idx in startIndex..<endIndex where idx < temps.count && idx < codes.count {
                    let timeStr = times[idx]
                    let hourPart = timeStr.count >= 13 ? String(timeStr.dropFirst(11).prefix(2)) + "시" : timeStr
                    let dayFlag = idx < isDays.count ? (isDays[idx] == 1) : true
                    hourlyPoints.append(HourlyWeatherPoint(
                        id: timeStr,
                        hourLabel: idx == startIndex ? "지금" : hourPart,
                        temperature: temps[idx],
                        weatherCode: codes[idx],
                        isDay: dayFlag
                    ))
                }
            }

            self.snapshot = WeatherSnapshot(
                temperature: forecast.current.temperature_2m,
                apparentTemperature: forecast.current.apparent_temperature,
                humidity: Int(forecast.current.relative_humidity_2m.rounded()),
                windSpeedKmh: forecast.current.wind_speed_10m,
                weatherCode: forecast.current.weather_code,
                isDay: forecast.current.is_day == 1,
                dailyMax: forecast.daily.temperature_2m_max.first ?? forecast.current.temperature_2m,
                dailyMin: forecast.daily.temperature_2m_min.first ?? forecast.current.temperature_2m,
                precipitationProbability: forecast.daily.precipitation_probability_max.first ?? 0,
                pm10: air?.current.pm10,
                pm25: air?.current.pm2_5,
                hourly: hourlyPoints,
                updatedAt: Date()
            )
            self.errorMessage = nil
        } catch {
            self.errorMessage = "날씨 불러오기 실패"
        }
    }

    static func searchCities(query: String) async -> [WeatherCity] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encoded)&count=6&language=ko") else {
            return []
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(GeocodingResponse.self, from: data)
            return (decoded.results ?? []).map { item in
                let regionParts = [item.admin1, item.country].compactMap { $0 }.filter { $0 != item.name }
                return WeatherCity(
                    name: item.name,
                    region: regionParts.joined(separator: ", "),
                    latitude: item.latitude,
                    longitude: item.longitude
                )
            }
        } catch {
            return []
        }
    }

    private static func currentHourPrefix() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:00"
        return formatter.string(from: Date())
    }

    private static func fetchForecast(lat: Double, lon: Double) async throws -> OpenMeteoForecastResponse {
        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=auto&forecast_days=2"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(OpenMeteoForecastResponse.self, from: data)
    }

    private static func fetchAirQuality(lat: Double, lon: Double) async throws -> OpenMeteoAirQualityResponse {
        let urlString = "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=\(lat)&longitude=\(lon)&current=pm10,pm2_5"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(OpenMeteoAirQualityResponse.self, from: data)
    }
}

private struct OpenMeteoForecastResponse: Decodable, Sendable {
    struct Current: Decodable, Sendable {
        let temperature_2m: Double
        let relative_humidity_2m: Double
        let apparent_temperature: Double
        let is_day: Int
        let weather_code: Int
        let wind_speed_10m: Double
    }
    struct Daily: Decodable, Sendable {
        let temperature_2m_max: [Double]
        let temperature_2m_min: [Double]
        let precipitation_probability_max: [Int]
    }
    struct Hourly: Decodable, Sendable {
        let time: [String]
        let temperature_2m: [Double]
        let weather_code: [Int]
        let is_day: [Int]
    }
    let current: Current
    let daily: Daily
    let hourly: Hourly?
}

private struct OpenMeteoAirQualityResponse: Decodable, Sendable {
    struct Current: Decodable, Sendable {
        let pm10: Double?
        let pm2_5: Double?
    }
    let current: Current
}

private struct GeocodingResponse: Decodable, Sendable {
    struct Item: Decodable, Sendable {
        let name: String
        let country: String?
        let admin1: String?
        let latitude: Double
        let longitude: Double
    }
    let results: [Item]?
}
