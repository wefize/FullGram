import UIKit

public final class FullGramSnowfallView: UIView {
    public enum Setting: String {
        case enabled, density, stars, hideInChats
        private var key: String { "FullGram.snowfall." + rawValue }
        public var value: Int {
            let defaults = UserDefaults.standard
            return defaults.object(forKey: key) == nil && self == .density ? 100 : defaults.integer(forKey: key)
        }
        @MainActor public func set(_ value: Int) {
            guard self.value != value else { return }
            UserDefaults.standard.set(value, forKey: key)
            NotificationCenter.default.post(name: FullGramSnowfallView.settingsChanged, object: nil)
        }
    }

    private static let settingsChanged = Notification.Name("FullGramSnowfallChanged")
    private let inChat: Bool
    private var particles: CAEmitterLayer?
    private var previousSize = CGSize.zero
    private var previousStars = false

    public init(inChat: Bool) {
        self.inChat = inChat
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        clipsToBounds = true
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        for name in [Self.settingsChanged, Notification.Name.NSProcessInfoPowerStateDidChange, UIAccessibility.reduceMotionStatusDidChangeNotification, UIApplication.didBecomeActiveNotification, UIApplication.didEnterBackgroundNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(environmentChanged(_:)), name: name, object: nil)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        refresh()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        refresh()
    }

    @objc private func environmentChanged(_ notification: Notification) { refresh() }

    private func refresh() {
        guard window != nil, !bounds.isEmpty, Setting.enabled.value != 0, Setting.density.value > 0,
              !(inChat && Setting.hideInChats.value != 0), !ProcessInfo.processInfo.isLowPowerModeEnabled,
              !UIAccessibility.isReduceMotionEnabled, UIApplication.shared.applicationState != .background else {
            particles?.removeFromSuperlayer()
            particles = nil
            return
        }
        let stars = Setting.stars.value != 0
        if let particles, previousSize == bounds.size, previousStars == stars {
            particles.birthRate = Float(Setting.density.value) / 100
            return
        }
        particles?.removeFromSuperlayer()
        let emitter = CAEmitterLayer()
        let cell = CAEmitterCell()
        let size = CGSize(width: 8, height: 8)
        cell.contents = UIGraphicsImageRenderer(size: size).image { _ in
            UIColor.white.setFill()
            if stars {
                let path = UIBezierPath()
                for i in 0..<8 {
                    let angle = CGFloat(i) * .pi / 4
                    let radius: CGFloat = i.isMultiple(of: 2) ? 4 : 1
                    let pt = CGPoint(x: 4 + cos(angle) * radius, y: 4 + sin(angle) * radius)
                    if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                }
                path.close()
                path.fill()
            } else {
                UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 6, height: 6)).fill()
            }
        }.cgImage
        cell.contentsScale = traitCollection.displayScale
        cell.scale = stars ? 0.6 : 0.29
        cell.scaleRange = 0.13
        cell.color = UIColor(white: 1, alpha: 0.52).cgColor
        cell.alphaRange = 0.35
        cell.velocity = 32
        cell.velocityRange = 12
        cell.emissionLongitude = .pi / 2
        cell.emissionRange = 0.22
        cell.lifetime = Float(bounds.height / 18 + 1)
        cell.birthRate = Float(bounds.width / 60)
        emitter.frame = bounds
        emitter.emitterShape = .line
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: -3)
        emitter.emitterSize = CGSize(width: bounds.width + 24, height: 1)
        emitter.emitterCells = [cell]
        emitter.birthRate = Float(Setting.density.value) / 100
        emitter.beginTime = layer.convertTime(CACurrentMediaTime(), from: nil) - Double(cell.lifetime)
        layer.addSublayer(emitter)
        particles = emitter
        previousSize = bounds.size
        previousStars = stars
    }
}
