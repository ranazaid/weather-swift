import Foundation

enum Formatters {

    static let hour: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        return formatter
    }()

    static let weekday: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter
    }()

    static func temperature(_ value: Double) -> String {
        "\(Int(value.rounded()))°"
    }

    static func windSpeed(_ kilometresPerHour: Double) -> String {
        "\(Int(kilometresPerHour.rounded())) km/h"
    }
}
