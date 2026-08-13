import Foundation

/// Composition root. Picks the real OpenWeather client when an API key is
/// configured in Info.plist (`OpenWeatherAPIKey`), otherwise the offline mock
/// so the project runs out of the box with zero setup.
enum AppEnvironment {

    static let weatherService: WeatherService = {
        if let key = Bundle.main.object(forInfoDictionaryKey: "OpenWeatherAPIKey") as? String,
           !key.isEmpty {
            return OpenWeatherService(apiKey: key)
        }
        return MockWeatherService()
    }()

    /// City shown on first launch before any location fix or search.
    static let fallbackCity = City(
        name: "Lahore",
        country: "PK",
        coordinate: Coordinate(latitude: 31.5497, longitude: 74.3436)
    )
}
