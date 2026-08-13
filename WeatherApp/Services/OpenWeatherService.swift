import Foundation

/// Real client for api.openweathermap.org.
///
/// The API key is read from Info.plist under `OpenWeatherAPIKey`
/// (see `AppEnvironment`). When no key is configured the app falls back to
/// `MockWeatherService`, so this class only runs with a valid key present.
///
/// Endpoints used:
/// - `/data/2.5/weather`  — current conditions
/// - `/data/2.5/forecast` — 3-hourly forecast (aggregated into 5 days)
/// - `/geo/1.0/direct`    — city name geocoding for search
final class OpenWeatherService: WeatherService {

    private let apiKey: String
    private let session: URLSession
    private let decoder = JSONDecoder()

    init(apiKey: String, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    // MARK: - WeatherService

    func report(for city: City) async throws -> WeatherReport {
        try await report(near: city.coordinate)
    }

    func report(near coordinate: Coordinate) async throws -> WeatherReport {
        async let current: OWCurrentResponse = fetch(path: "/data/2.5/weather", coordinate: coordinate)
        async let forecast: OWForecastResponse = fetch(path: "/data/2.5/forecast", coordinate: coordinate)
        return try await Self.makeReport(current: current, forecast: forecast, coordinate: coordinate)
    }

    func searchCities(matching query: String) async throws -> [City] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        var components = URLComponents(string: "https://api.openweathermap.org/geo/1.0/direct")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: "8"),
            URLQueryItem(name: "appid", value: apiKey)
        ]
        let results: [OWGeoResult] = try await fetch(url: components.url!)
        return results.map {
            City(name: $0.name,
                 country: $0.country,
                 coordinate: Coordinate(latitude: $0.lat, longitude: $0.lon))
        }
    }

    // MARK: - Networking

    private func fetch<T: Decodable>(path: String, coordinate: Coordinate) async throws -> T {
        var components = URLComponents(string: "https://api.openweathermap.org")!
        components.path = path
        components.queryItems = [
            URLQueryItem(name: "lat", value: String(coordinate.latitude)),
            URLQueryItem(name: "lon", value: String(coordinate.longitude)),
            URLQueryItem(name: "units", value: "metric"),
            URLQueryItem(name: "appid", value: apiKey)
        ]
        return try await fetch(url: components.url!)
    }

    private func fetch<T: Decodable>(url: URL) async throws -> T {
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else {
            throw WeatherServiceError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw WeatherServiceError.httpStatus(http.statusCode)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw WeatherServiceError.invalidResponse
        }
    }

    // MARK: - Mapping

    private static func makeReport(
        current: OWCurrentResponse,
        forecast: OWForecastResponse,
        coordinate: Coordinate
    ) -> WeatherReport {
        let city = City(name: current.name, country: current.sys.country ?? "", coordinate: coordinate)

        let conditions = CurrentConditions(
            condition: WeatherCondition(openWeatherID: current.weather.first?.id ?? 800),
            temperature: current.main.temp,
            feelsLike: current.main.feelsLike,
            humidity: current.main.humidity,
            windSpeed: current.wind.speed * 3.6, // m/s → km/h
            summary: (current.weather.first?.description ?? "").capitalized
        )

        let hourly = forecast.list.prefix(9).map { entry in
            HourlyForecast(
                date: Date(timeIntervalSince1970: entry.dt),
                condition: WeatherCondition(openWeatherID: entry.weather.first?.id ?? 800),
                temperature: entry.main.temp
            )
        }

        return WeatherReport(
            city: city,
            current: conditions,
            hourly: Array(hourly),
            daily: aggregateDaily(from: forecast.list)
        )
    }

    /// Collapses the 3-hourly forecast list into one entry per calendar day,
    /// using the day's extremes and the midday condition.
    private static func aggregateDaily(from entries: [OWForecastResponse.Entry]) -> [DailyForecast] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: Date(timeIntervalSince1970: entry.dt))
        }

        return grouped.keys.sorted().prefix(5).compactMap { day in
            guard let dayEntries = grouped[day], !dayEntries.isEmpty else { return nil }
            let temps = dayEntries.map(\.main.temp)
            let midday = dayEntries.min {
                abs(Date(timeIntervalSince1970: $0.dt).timeIntervalSince(day) - 12 * 3600) <
                abs(Date(timeIntervalSince1970: $1.dt).timeIntervalSince(day) - 12 * 3600)
            }
            return DailyForecast(
                date: day,
                condition: WeatherCondition(openWeatherID: midday?.weather.first?.id ?? 800),
                highTemperature: temps.max() ?? 0,
                lowTemperature: temps.min() ?? 0
            )
        }
    }
}

// MARK: - Response DTOs

struct OWCurrentResponse: Decodable {
    struct Weather: Decodable {
        let id: Int
        let description: String
    }

    struct Main: Decodable {
        let temp: Double
        let feelsLike: Double
        let humidity: Int

        enum CodingKeys: String, CodingKey {
            case temp, humidity
            case feelsLike = "feels_like"
        }
    }

    struct Wind: Decodable {
        let speed: Double
    }

    struct Sys: Decodable {
        let country: String?
    }

    let name: String
    let weather: [Weather]
    let main: Main
    let wind: Wind
    let sys: Sys
}

struct OWForecastResponse: Decodable {
    struct Entry: Decodable {
        let dt: TimeInterval
        let main: OWCurrentResponse.Main
        let weather: [OWCurrentResponse.Weather]
    }

    let list: [Entry]
}

struct OWGeoResult: Decodable {
    let name: String
    let country: String
    let lat: Double
    let lon: Double
}

// MARK: - Condition code mapping

extension WeatherCondition {
    /// Maps OpenWeather condition IDs (https://openweathermap.org/weather-conditions).
    init(openWeatherID id: Int) {
        switch id {
        case 200..<300: self = .thunderstorm
        case 300..<400: self = .drizzle
        case 500..<600: self = .rain
        case 600..<700: self = .snow
        case 700..<800: self = .mist
        case 800:       self = .clear
        case 801...802: self = .partlyCloudy
        default:        self = .cloudy
        }
    }
}
