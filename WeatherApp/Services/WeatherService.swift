import Foundation

/// Abstraction over any weather backend. The app talks only to this protocol,
/// so the real API client and the offline mock are interchangeable.
protocol WeatherService {
    func report(for city: City) async throws -> WeatherReport
    func report(near coordinate: Coordinate) async throws -> WeatherReport
    func searchCities(matching query: String) async throws -> [City]
}

enum WeatherServiceError: LocalizedError {
    case invalidResponse
    case httpStatus(Int)
    case cityNotFound
    case missingAPIKey

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The weather service returned an unreadable response."
        case .httpStatus(let code):
            return "The weather service failed with status code \(code)."
        case .cityNotFound:
            return "No city matched that search."
        case .missingAPIKey:
            return "No OpenWeather API key is configured."
        }
    }
}
