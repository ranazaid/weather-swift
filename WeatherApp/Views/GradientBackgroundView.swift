import UIKit

/// Full-screen gradient whose colors crossfade when the weather state changes.
final class GradientBackgroundView: UIView {

    override class var layerClass: AnyClass { CAGradientLayer.self }

    private var gradientLayer: CAGradientLayer { layer as! CAGradientLayer }

    override init(frame: CGRect) {
        super.init(frame: frame)
        gradientLayer.startPoint = CGPoint(x: 0.1, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.9, y: 1)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setColors(_ colors: [UIColor], animated: Bool) {
        let cgColors = colors.map(\.cgColor)
        guard animated, let current = gradientLayer.colors else {
            gradientLayer.colors = cgColors
            return
        }
        let crossfade = CABasicAnimation(keyPath: "colors")
        crossfade.fromValue = current
        crossfade.toValue = cgColors
        crossfade.duration = 0.9
        crossfade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        gradientLayer.colors = cgColors
        gradientLayer.add(crossfade, forKey: "colors")
    }
}
