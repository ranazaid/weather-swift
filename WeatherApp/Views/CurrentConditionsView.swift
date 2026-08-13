import UIKit

/// Hero section of the main screen: big symbol, temperature, summary,
/// and a feels-like / humidity / wind detail strip.
final class CurrentConditionsView: UIView {

    private let symbolView: UIImageView = {
        let view = UIImageView()
        view.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 84, weight: .medium)
        view.tintColor = .white
        view.contentMode = .scaleAspectFit
        view.setContentHuggingPriority(.required, for: .vertical)
        return view
    }()

    private let temperatureLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 82, weight: .thin)
        label.textColor = .white
        return label
    }()

    private let summaryLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 20, weight: .medium)
        label.textColor = .white.withAlphaComponent(0.9)
        return label
    }()

    private let detailStrip = UIStackView()

    private let feelsLikeItem = DetailItemView(title: "Feels like")
    private let humidityItem = DetailItemView(title: "Humidity")
    private let windItem = DetailItemView(title: "Wind")

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureLayout()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func configureLayout() {
        let mainStack = UIStackView(arrangedSubviews: [symbolView, temperatureLabel, summaryLabel, detailStrip])
        mainStack.axis = .vertical
        mainStack.alignment = .center
        mainStack.spacing = 8
        mainStack.setCustomSpacing(20, after: summaryLabel)
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mainStack)

        detailStrip.axis = .horizontal
        detailStrip.distribution = .fillEqually
        detailStrip.spacing = 1
        detailStrip.backgroundColor = .white.withAlphaComponent(0.16)
        detailStrip.layer.cornerRadius = 14
        detailStrip.layer.cornerCurve = .continuous
        detailStrip.clipsToBounds = true
        [feelsLikeItem, humidityItem, windItem].forEach(detailStrip.addArrangedSubview)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor),
            detailStrip.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            detailStrip.heightAnchor.constraint(equalToConstant: 72)
        ])
    }

    func update(with conditions: CurrentConditions, theme: WeatherTheme, animated: Bool) {
        let apply = {
            self.symbolView.image = UIImage(systemName: theme.symbolName)
            self.summaryLabel.text = conditions.summary
        }

        temperatureLabel.text = Formatters.temperature(conditions.temperature)
        feelsLikeItem.value = Formatters.temperature(conditions.feelsLike)
        humidityItem.value = "\(conditions.humidity)%"
        windItem.value = Formatters.windSpeed(conditions.windSpeed)

        guard animated else {
            apply()
            return
        }

        UIView.transition(with: self, duration: 0.5, options: .transitionCrossDissolve, animations: apply)

        // Small pop on the symbol as the state changes.
        symbolView.transform = CGAffineTransform(scaleX: 0.85, y: 0.85)
        UIView.animate(withDuration: 0.6, delay: 0,
                       usingSpringWithDamping: 0.55, initialSpringVelocity: 0.4) {
            self.symbolView.transform = .identity
        }
    }
}

// MARK: - Detail item

private final class DetailItemView: UIView {

    var value: String? {
        get { valueLabel.text }
        set { valueLabel.text = newValue }
    }

    private let titleLabel = UILabel()
    private let valueLabel = UILabel()

    init(title: String) {
        super.init(frame: .zero)

        titleLabel.text = title.uppercased()
        titleLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        titleLabel.textColor = .white.withAlphaComponent(0.7)

        valueLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        valueLabel.textColor = .white

        let stack = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
