import CoreGraphics

/// One keyframe: at time `t` the track has value `v`. `ease` shapes the approach from the previous key.
public struct Key: Sendable {
    public var t: CGFloat
    public var v: CGFloat
    public var ease: Ease

    public init(_ t: CGFloat, _ v: CGFloat, _ ease: Ease = .inOutSine) {
        self.t = t
        self.v = v
        self.ease = ease
    }
}

/// A keyframed scalar over time. Holds the first value before the first key and the last value after the last.
public struct Track: Sendable {
    public let keys: [Key]

    public init(keys: [Key]) {
        self.keys = keys.sorted { $0.t < $1.t }
    }

    public init(_ points: [(CGFloat, CGFloat)], ease: Ease = .inOutSine) {
        self.init(keys: points.map { Key($0.0, $0.1, ease) })
    }

    /// Time of the last key.
    public var duration: CGFloat { keys.last?.t ?? 0 }

    public func callAsFunction(_ t: CGFloat) -> CGFloat {
        guard let first = keys.first, let last = keys.last else { return 0 }
        if t <= first.t { return first.v }
        if t >= last.t { return last.v }
        for i in 1..<keys.count where t < keys[i].t {
            let a = keys[i - 1], b = keys[i]
            let span = b.t - a.t
            guard span > 0 else { return b.v }
            return lerp(a.v, b.v, b.ease((t - a.t) / span))
        }
        return last.v
    }

    /// Evaluates with time wrapped into `0..<duration`, so the track repeats.
    public func looped(_ t: CGFloat) -> CGFloat {
        self(wrap(t, duration))
    }
}
