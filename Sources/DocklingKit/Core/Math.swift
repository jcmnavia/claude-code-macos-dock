import CoreGraphics

// MARK: - Scalars

@inlinable public func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }

@inlinable public func clamp(_ x: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { min(max(x, lo), hi) }

@inlinable public func clamp01(_ x: CGFloat) -> CGFloat { min(max(x, 0), 1) }

/// Maps `x` from `a...b` onto `c...d`, clamping at both ends.
@inlinable public func remap(_ x: CGFloat, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
    guard a != b else { return c }
    return c + (d - c) * clamp01((x - a) / (b - a))
}

@inlinable public func smoothstep(_ e0: CGFloat, _ e1: CGFloat, _ x: CGFloat) -> CGFloat {
    guard e0 != e1 else { return x < e0 ? 0 : 1 }
    let t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)
}

/// An envelope that rises from 0 to 1 over `attack`, stays there for `hold`, then falls back over `release`.
public func pulse(
    _ t: CGFloat, start: CGFloat, attack: CGFloat, hold: CGFloat, release: CGFloat, ease: Ease = .inOutSine
) -> CGFloat {
    let local = t - start
    if local <= 0 { return 0 }
    if local < attack { return ease(local / attack) }
    if local <= attack + hold { return 1 }
    let out = local - attack - hold
    if out < release { return 1 - ease(out / release) }
    return 0
}

/// Exponential smoothing toward `target`. Splitting `dt` into smaller steps gives the same result.
@inlinable public func approach(_ current: CGFloat, _ target: CGFloat, rate: CGFloat, dt: CGFloat) -> CGFloat {
    target + (current - target) * exp(-rate * dt)
}

/// Wraps `x` into `0..<period`.
@inlinable public func wrap(_ x: CGFloat, _ period: CGFloat) -> CGFloat {
    guard period > 0 else { return 0 }
    let r = x.truncatingRemainder(dividingBy: period)
    return r < 0 ? r + period : r
}

@inlinable public func degrees(_ d: CGFloat) -> CGFloat { d * .pi / 180 }

// MARK: - Points

extension CGPoint {
    @inlinable public static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    @inlinable public static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    @inlinable public static func * (a: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: a.x * s, y: a.y * s) }
    @inlinable public static func / (a: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: a.x / s, y: a.y / s) }
    @inlinable public static func += (a: inout CGPoint, b: CGPoint) { a = a + b }

    @inlinable public var length: CGFloat { (x * x + y * y).squareRoot() }

    @inlinable public var normalized: CGPoint {
        let l = length
        return l > 0 ? self / l : .zero
    }

    /// Angle of the vector from the +x axis, counter-clockwise, in radians.
    @inlinable public var angle: CGFloat { atan2(y, x) }

    /// Rotates counter-clockwise (y up) around the origin.
    @inlinable public func rotated(by radians: CGFloat) -> CGPoint {
        let c = cos(radians), s = sin(radians)
        return CGPoint(x: x * c - y * s, y: x * s + y * c)
    }

    @inlinable public func rotated(by radians: CGFloat, around pivot: CGPoint) -> CGPoint {
        (self - pivot).rotated(by: radians) + pivot
    }

    @inlinable public func distance(to other: CGPoint) -> CGFloat { (self - other).length }

    /// A point `length` away from the origin in the direction `radians`.
    @inlinable public static func polar(_ length: CGFloat, _ radians: CGFloat) -> CGPoint {
        CGPoint(x: cos(radians) * length, y: sin(radians) * length)
    }
}

@inlinable public func lerp(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
    CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t))
}

@inlinable public func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
