import UIKit

/// Visual identity for each weather state: background gradient + SF Symbol.
struct WeatherTheme {
    let gradientColors: [UIColor]
    let symbolName: String

    static func theme(for condition: WeatherCondition) -> WeatherTheme {
        switch condition {
        case .clear:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.18, green: 0.51, blue: 0.93, alpha: 1),
                                 UIColor(red: 0.45, green: 0.78, blue: 0.98, alpha: 1)],
                symbolName: "sun.max.fill"
            )
        case .partlyCloudy:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.29, green: 0.52, blue: 0.80, alpha: 1),
                                 UIColor(red: 0.62, green: 0.76, blue: 0.89, alpha: 1)],
                symbolName: "cloud.sun.fill"
            )
        case .cloudy:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.38, green: 0.44, blue: 0.53, alpha: 1),
                                 UIColor(red: 0.60, green: 0.66, blue: 0.73, alpha: 1)],
                symbolName: "cloud.fill"
            )
        case .drizzle:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.33, green: 0.42, blue: 0.55, alpha: 1),
                                 UIColor(red: 0.53, green: 0.63, blue: 0.73, alpha: 1)],
                symbolName: "cloud.drizzle.fill"
            )
        case .rain:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.17, green: 0.24, blue: 0.37, alpha: 1),
                                 UIColor(red: 0.36, green: 0.47, blue: 0.60, alpha: 1)],
                symbolName: "cloud.rain.fill"
            )
        case .thunderstorm:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.11, green: 0.12, blue: 0.25, alpha: 1),
                                 UIColor(red: 0.33, green: 0.30, blue: 0.50, alpha: 1)],
                symbolName: "cloud.bolt.rain.fill"
            )
        case .snow:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.45, green: 0.58, blue: 0.72, alpha: 1),
                                 UIColor(red: 0.79, green: 0.87, blue: 0.94, alpha: 1)],
                symbolName: "cloud.snow.fill"
            )
        case .mist:
            return WeatherTheme(
                gradientColors: [UIColor(red: 0.47, green: 0.51, blue: 0.55, alpha: 1),
                                 UIColor(red: 0.70, green: 0.73, blue: 0.76, alpha: 1)],
                symbolName: "cloud.fog.fill"
            )
        }
    }
}
