import CoreGraphics

/// Easing curves. Every curve maps 0 to 0 and 1 to 1, and input outside 0...1 is clamped.
public enum Ease: Sendable, Hashable {
    case linear
    case inQuad, outQuad, inOutQuad
    case inCubic, outCubic, inOutCubic
    case inOutSine
    /// Overshoots the target and settles back. Good for things popping into place.
    case outBack
    /// Pulls back before moving. Good for anticipation.
    case inBack
    case outElastic
    case outBounce
    /// Stays at 0 until the very end.
    case step

    public func callAsFunction(_ raw: CGFloat) -> CGFloat {
        let t = min(max(raw, 0), 1)
        switch self {
        case .linear:
            return t
        case .inQuad:
            return t * t
        case .outQuad:
            return 1 - (1 - t) * (1 - t)
        case .inOutQuad:
            return t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
        case .inCubic:
            return t * t * t
        case .outCubic:
            return 1 - pow(1 - t, 3)
        case .inOutCubic:
            return t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
        case .inOutSine:
            return -(cos(.pi * t) - 1) / 2
        case .outBack:
            let c1: CGFloat = 1.70158, c3 = c1 + 1
            return 1 + c3 * pow(t - 1, 3) + c1 * pow(t - 1, 2)
        case .inBack:
            let c1: CGFloat = 1.70158, c3 = c1 + 1
            return c3 * t * t * t - c1 * t * t
        case .outElastic:
            if t == 0 || t == 1 { return t }
            return pow(2, -10 * t) * sin((t * 10 - 0.75) * (2 * .pi / 3)) + 1
        case .outBounce:
            let n: CGFloat = 7.5625, d: CGFloat = 2.75
            if t < 1 / d { return n * t * t }
            if t < 2 / d { let u = t - 1.5 / d; return n * u * u + 0.75 }
            if t < 2.5 / d { let u = t - 2.25 / d; return n * u * u + 0.9375 }
            let u = t - 2.625 / d
            return n * u * u + 0.984375
        case .step:
            return t >= 1 ? 1 : 0
        }
    }
}
