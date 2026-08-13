import Foundation

// MARK: - Geography

struct Coordinate: Codable, Equatable {
    let latitude: Double
    let longitude: Double
}

struct City: Codable, Equatable {
    let name: String
    let country: String
    let coordinate: Coordinate

    var displayName: String { "\(name), \(country)" }
}

// MARK: - Conditions

enum WeatherCondition: String, Codable, CaseIterable {
    case clear
    case partlyCloudy
    case cloudy
    case drizzle
    case rain
    case thunderstorm
    case snow
    case mist
}

struct CurrentConditions {
    let condition: WeatherCondition
    let temperature: Double     // °C
    let feelsLike: Double       // °C
    let humidity: Int           // %
    let windSpeed: Double       // km/h
    let summary: String
}

struct HourlyForecast {
    let date: Date
    let condition: WeatherCondition
    let temperature: Double
}

struct DailyForecast {
    let date: Date
    let condition: WeatherCondition
    let highTemperature: Double
    let lowTemperature: Double
}

// MARK: - Report

struct WeatherReport {
    let city: City
    let current: CurrentConditions
    let hourly: [HourlyForecast]
    let daily: [DailyForecast]
}
