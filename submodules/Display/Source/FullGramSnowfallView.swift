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
    private var flakes: [CALayer] = []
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
            removeFlakes()
            return
        }
        let stars = Setting.stars.value != 0
        if previousSize != bounds.size || previousStars != stars {
            removeFlakes()
            previousSize = bounds.size
            previousStars = stars
        }
        // Match the reference at 390 x 844 points, with fewer flakes in the header.
        let areaPerFlake: CGFloat = inChat ? 1500 : 2100
        let density = CGFloat(min(100, Setting.density.value)) / 100
        let count = min(420, Int((bounds.width * bounds.height * density / areaPerFlake).rounded()))
        while flakes.count > count {
            flakes.removeLast().removeFromSuperlayer()
        }
        guard flakes.count < count else { return }
        let sprite = makeSprite(stars: stars)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        while flakes.count < count {
            let depth = CGFloat.random(in: 0...1)
            let diameter = stars ? 3.5 + depth * 3 : 1.4 + depth * 1.6
            let flake = CALayer()
            flake.contents = sprite
            flake.bounds = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            flake.opacity = Float(0.17 + depth * 0.63)
            let x = CGFloat.random(in: 0...bounds.width)
            flake.position = CGPoint(x: x, y: -diameter)
            layer.addSublayer(flake)
            flakes.append(flake)

            let fall = CABasicAnimation(keyPath: "position.y")
            fall.fromValue = -diameter
            fall.toValue = bounds.height + diameter
            fall.duration = Double((bounds.height + 2 * diameter) / (20 + depth * 24))
            fall.timeOffset = Double.random(in: 0..<fall.duration)
            fall.repeatCount = .infinity
            fall.timingFunction = CAMediaTimingFunction(name: .linear)
            flake.add(fall, forKey: "fall")

            let sway = CABasicAnimation(keyPath: "position.x")
            sway.fromValue = x - 2
            sway.toValue = x + 2
            sway.autoreverses = true
            sway.duration = Double.random(in: 1.6...3.2)
            sway.timeOffset = Double.random(in: 0..<(2 * sway.duration))
            sway.repeatCount = .infinity
            sway.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            flake.add(sway, forKey: "sway")
        }
        CATransaction.commit()
    }

    private func removeFlakes() {
        for flake in flakes { flake.removeFromSuperlayer() }
        flakes.removeAll()
    }

    private func makeSprite(stars: Bool) -> CGImage? {
        let size = CGSize(width: 8, height: 8)
        return UIGraphicsImageRenderer(size: size).image { _ in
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
                UIBezierPath(ovalIn: CGRect(origin: .zero, size: size)).fill()
            }
        }.cgImage
    }
}
