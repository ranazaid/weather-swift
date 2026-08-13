import UIKit

final class HourlyForecastCell: UICollectionViewCell {

    static let reuseIdentifier = "HourlyForecastCell"

    private let timeLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = .white.withAlphaComponent(0.85)
        return label
    }()

    private let symbolView: UIImageView = {
        let view = UIImageView()
        view.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        view.tintColor = .white
        view.contentMode = .scaleAspectFit
        return view
    }()

    private let temperatureLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.textColor = .white
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)

        contentView.backgroundColor = .white.withAlphaComponent(0.14)
        contentView.layer.cornerRadius = 14
        contentView.layer.cornerCurve = .continuous

        let stack = UIStackView(arrangedSubviews: [timeLabel, symbolView, temperatureLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            symbolView.heightAnchor.constraint(equalToConstant: 24)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with forecast: HourlyForecast, isNow: Bool) {
        timeLabel.text = isNow ? "Now" : Formatters.hour.string(from: forecast.date)
        symbolView.image = UIImage(systemName: WeatherTheme.theme(for: forecast.condition).symbolName)
        temperatureLabel.text = Formatters.temperature(forecast.temperature)
        contentView.backgroundColor = .white.withAlphaComponent(isNow ? 0.28 : 0.14)
    }
}
