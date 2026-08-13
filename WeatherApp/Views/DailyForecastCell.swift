import UIKit

final class DailyForecastCell: UITableViewCell {

    static let reuseIdentifier = "DailyForecastCell"

    private let dayLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .medium)
        label.textColor = .white
        return label
    }()

    private let symbolView: UIImageView = {
        let view = UIImageView()
        view.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        view.tintColor = .white
        view.contentMode = .scaleAspectFit
        return view
    }()

    private let lowLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .regular)
        label.textColor = .white.withAlphaComponent(0.65)
        label.textAlignment = .right
        return label
    }()

    private let highLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.textColor = .white
        label.textAlignment = .right
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        backgroundColor = .clear
        selectionStyle = .none

        [dayLabel, symbolView, lowLabel, highLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview($0)
        }

        NSLayoutConstraint.activate([
            dayLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            dayLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            dayLabel.widthAnchor.constraint(equalToConstant: 120),

            symbolView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor, constant: -8),
            symbolView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            symbolView.widthAnchor.constraint(equalToConstant: 30),

            highLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            highLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            highLabel.widthAnchor.constraint(equalToConstant: 46),

            lowLabel.trailingAnchor.constraint(equalTo: highLabel.leadingAnchor, constant: -12),
            lowLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            lowLabel.widthAnchor.constraint(equalToConstant: 46)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with forecast: DailyForecast, isFirst: Bool) {
        dayLabel.text = isFirst ? "Tomorrow" : Formatters.weekday.string(from: forecast.date)
        symbolView.image = UIImage(systemName: WeatherTheme.theme(for: forecast.condition).symbolName)
        lowLabel.text = Formatters.temperature(forecast.lowTemperature)
        highLabel.text = Formatters.temperature(forecast.highTemperature)
    }
}
