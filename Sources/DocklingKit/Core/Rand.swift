import CoreGraphics

/// A small seedable generator (SplitMix64). Seeding makes behaviour reproducible in tests and previews.
public struct Rand: Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed &+ 0x9E37_79B9_7F4A_7C15
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        return Rand.mix(state)
    }

    @usableFromInline static func mix(_ value: UInt64) -> UInt64 {
        var z = value
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Uniform in `0..<1`.
    public mutating func unit() -> CGFloat {
        CGFloat(next() >> 11) / CGFloat(UInt64(1) << 53)
    }

    public mutating func range(_ r: ClosedRange<CGFloat>) -> CGFloat {
        r.lowerBound + (r.upperBound - r.lowerBound) * unit()
    }

    public mutating func int(_ r: ClosedRange<Int>) -> Int {
        r.lowerBound + Int(next() % UInt64(r.upperBound - r.lowerBound + 1))
    }

    public mutating func chance(_ probability: CGFloat) -> Bool { unit() < probability }

    /// -1 or 1.
    public mutating func sign() -> CGFloat { chance(0.5) ? 1 : -1 }

    public mutating func pick<T>(_ items: [T]) -> T? {
        items.isEmpty ? nil : items[int(0...(items.count - 1))]
    }

    /// Picks an item with probability proportional to its weight. Items with zero weight are never picked.
    public mutating func weighted<T>(_ items: [(T, CGFloat)]) -> T? {
        let total = items.reduce(0) { $0 + max($1.1, 0) }
        guard total > 0 else { return nil }
        var roll = unit() * total
        var fallback: T?
        for (item, weight) in items where weight > 0 {
            if roll < weight { return item }
            roll -= weight
            fallback = item
        }
        return fallback
    }
}

/// Smooth 1D value noise in -1...1. Deterministic for a given `x` and `seed`.
public func noise1(_ x: CGFloat, seed: UInt64 = 0) -> CGFloat {
    let cell = floor(x)
    let f = x - cell
    let i = Int64(cell)
    let a = latticeValue(i, seed), b = latticeValue(i &+ 1, seed)
    return a + (b - a) * (f * f * (3 - 2 * f))
}

private func latticeValue(_ i: Int64, _ seed: UInt64) -> CGFloat {
    let h = Rand.mix(UInt64(bitPattern: i) &* 0x9E37_79B9_7F4A_7C15 ^ (seed &* 0xD6E8_FEB8_6659_FD93 &+ 0x2545_F491_4F6C_DD1D))
    return CGFloat(h >> 11) / CGFloat(UInt64(1) << 53) * 2 - 1
}
