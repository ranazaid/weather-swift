import Foundation

/// Offline stand-in for the OpenWeather client. Generates stable, believable
/// weather per city (seeded by city name) so the app is fully demoable in the
/// simulator with no API key and no network.
final class MockWeatherService: WeatherService {

    private let cities: [City] = [
        City(name: "Lahore", country: "PK", coordinate: Coordinate(latitude: 31.5497, longitude: 74.3436)),
        City(name: "Karachi", country: "PK", coordinate: Coordinate(latitude: 24.8607, longitude: 67.0011)),
        City(name: "Islamabad", country: "PK", coordinate: Coordinate(latitude: 33.6844, longitude: 73.0479)),
        City(name: "Dubai", country: "AE", coordinate: Coordinate(latitude: 25.2048, longitude: 55.2708)),
        City(name: "Istanbul", country: "TR", coordinate: Coordinate(latitude: 41.0082, longitude: 28.9784)),
        City(name: "London", country: "GB", coordinate: Coordinate(latitude: 51.5074, longitude: -0.1278)),
        City(name: "Paris", country: "FR", coordinate: Coordinate(latitude: 48.8566, longitude: 2.3522)),
        City(name: "Berlin", country: "DE", coordinate: Coordinate(latitude: 52.5200, longitude: 13.4050)),
        City(name: "Moscow", country: "RU", coordinate: Coordinate(latitude: 55.7558, longitude: 37.6173)),
        City(name: "New York", country: "US", coordinate: Coordinate(latitude: 40.7128, longitude: -74.0060)),
        City(name: "Toronto", country: "CA", coordinate: Coordinate(latitude: 43.6532, longitude: -79.3832)),
        City(name: "Tokyo", country: "JP", coordinate: Coordinate(latitude: 35.6762, longitude: 139.6503)),
        City(name: "Singapore", country: "SG", coordinate: Coordinate(latitude: 1.3521, longitude: 103.8198)),
        City(name: "Sydney", country: "AU", coordinate: Coordinate(latitude: -33.8688, longitude: 151.2093)),
        City(name: "Cape Town", country: "ZA", coordinate: Coordinate(latitude: -33.9249, longitude: 18.4241))
    ]

    /// The city shown when location access is denied or unavailable.
    var defaultCity: City { cities[0] }

    // MARK: - WeatherService

    func report(for city: City) async throws -> WeatherReport {
        try await Task.sleep(nanoseconds: 450_000_000) // simulate network latency
        return makeReport(for: city)
    }

    func report(near coordinate: Coordinate) async throws -> WeatherReport {
        try await Task.sleep(nanoseconds: 450_000_000)
        let nearest = cities.min { squaredDistance($0.coordinate, coordinate) < squaredDistance($1.coordinate, coordinate) }
        return makeReport(for: nearest ?? defaultCity)
    }

    func searchCities(matching query: String) async throws -> [City] {
        try await Task.sleep(nanoseconds: 200_000_000)
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return cities.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
    }

    // MARK: - Generation

    private func makeReport(for city: City) -> WeatherReport {
        var rng = SeededGenerator(seed: city.name)

        let condition = weightedCondition(&rng)
        let baseTemp = baseTemperature(for: city, condition: condition)

        let current = CurrentConditions(
            condition: condition,
            temperature: baseTemp,
            feelsLike: baseTemp + rng.double(in: -2...3),
            humidity: humidity(for: condition, &rng),
            windSpeed: (rng.double(in: 4...28) * 10).rounded() / 10,
            summary: condition.summaryText
        )

        let now = Date()
        let calendar = Calendar.current
        let hourStart = calendar.nextDate(after: now, matching: DateComponents(minute: 0), matchingPolicy: .nextTime) ?? now

        let hourly: [HourlyForecast] = (0..<12).map { offset in
            let date = hourStart.addingTimeInterval(TimeInterval(offset) * 3600)
            let hour = calendar.component(.hour, from: date)
            let diurnal = -4.0 * cos(Double(hour - 14) / 24.0 * 2 * .pi) // warmest mid-afternoon
            return HourlyForecast(
                date: date,
                condition: offset < 4 ? condition : drift(from: condition, step: offset, &rng),
                temperature: baseTemp + diurnal + rng.double(in: -1...1)
            )
        }

        let daily: [DailyForecast] = (1...5).map { dayOffset in
            let date = calendar.startOfDay(for: now).addingTimeInterval(TimeInterval(dayOffset) * 86_400)
            let trend = rng.double(in: -3...3)
            let dayCondition = drift(from: condition, step: dayOffset * 3, &rng)
            return DailyForecast(
                date: date,
                condition: dayCondition,
                highTemperature: baseTemp + trend + rng.double(in: 2...5),
                lowTemperature: baseTemp + trend - rng.double(in: 3...7)
            )
        }

        return WeatherReport(city: city, current: current, hourly: hourly, daily: daily)
    }

    private func weightedCondition(_ rng: inout SeededGenerator) -> WeatherCondition {
        // Clear and cloudy skies are more common than storms or snow.
        let pool: [WeatherCondition] = [
            .clear, .clear, .clear, .partlyCloudy, .partlyCloudy, .cloudy, .cloudy,
            .rain, .drizzle, .thunderstorm, .mist, .snow
        ]
        return pool[rng.int(in: 0..<pool.count)]
    }

    private func baseTemperature(for city: City, condition: WeatherCondition) -> Double {
        // Rough latitude-driven baseline, cooled a little by wet or snowy weather.
        let latitudeFactor = 1 - abs(city.coordinate.latitude) / 90
        var temp = 2 + latitudeFactor * 32
        switch condition {
        case .rain, .drizzle, .thunderstorm: temp -= 4
        case .snow: temp = min(temp, -1)
        case .mist, .cloudy: temp -= 2
        default: break
        }
        return (temp * 10).rounded() / 10
    }

    private func humidity(for condition: WeatherCondition, _ rng: inout SeededGenerator) -> Int {
        switch condition {
        case .rain, .drizzle, .thunderstorm, .mist: return rng.int(in: 70..<96)
        case .snow, .cloudy: return rng.int(in: 55..<80)
        case .clear, .partlyCloudy: return rng.int(in: 30..<60)
        }
    }

    /// Lets forecast conditions wander to neighbours of the current state so
    /// multi-day outlooks look varied but coherent.
    private func drift(from condition: WeatherCondition, step: Int, _ rng: inout SeededGenerator) -> WeatherCondition {
        let neighbours: [WeatherCondition: [WeatherCondition]] = [
            .clear: [.clear, .partlyCloudy],
            .partlyCloudy: [.clear, .partlyCloudy, .cloudy],
            .cloudy: [.partlyCloudy, .cloudy, .drizzle],
            .drizzle: [.cloudy, .drizzle, .rain],
            .rain: [.drizzle, .rain, .thunderstorm, .cloudy],
            .thunderstorm: [.rain, .thunderstorm, .cloudy],
            .snow: [.snow, .cloudy, .mist],
            .mist: [.mist, .cloudy, .partlyCloudy]
        ]
        let options = neighbours[condition] ?? [condition]
        return options[(rng.int(in: 0..<options.count) + step) % options.count]
    }

    private func squaredDistance(_ a: Coordinate, _ b: Coordinate) -> Double {
        let dLat = a.latitude - b.latitude
        let dLon = a.longitude - b.longitude
        return dLat * dLat + dLon * dLon
    }
}

// MARK: - Seeded RNG

/// Small deterministic generator (SplitMix64) so each city always shows the
/// same believable weather across launches.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: String) {
        state = seed.utf8.reduce(UInt64(0x9E37_79B9_7F4A_7C15)) { ($0 &* 31) &+ UInt64($1) }
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func double(in range: ClosedRange<Double>) -> Double {
        Double.random(in: range, using: &self)
    }

    mutating func int(in range: Range<Int>) -> Int {
        Int.random(in: range, using: &self)
    }
}

extension WeatherCondition {
    var summaryText: String {
        switch self {
        case .clear: return "Clear sky"
        case .partlyCloudy: return "Partly cloudy"
        case .cloudy: return "Overcast"
        case .drizzle: return "Light drizzle"
        case .rain: return "Rain"
        case .thunderstorm: return "Thunderstorm"
        case .snow: return "Snow"
        case .mist: return "Misty"
        }
    }
}
