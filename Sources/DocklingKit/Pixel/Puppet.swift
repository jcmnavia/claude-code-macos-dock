import CoreGraphics

/// How the mascot is standing, holding and feeling. Hands and feet move with `x` and `y`.
public struct PuppetPose: Sendable, Equatable {
    public enum Eyes: Sendable { case open, closed, happy, wide }
    public enum Mouth: Sendable { case dot, smile, open, blow, flat, none }

    public var x = 0
    public var y = 0
    /// Negative is short and wide, positive tall and thin. Half steps move the top by one cell.
    public var squash: CGFloat = 0
    public var eyes = Eyes.open
    /// Moves the face, which is how Tully looks and turns.
    public var look = Cell(0, 0)
    public var mouth = Mouth.dot
    /// Sideways bend of whatever is on top: leaves, ears, a flame.
    public var sway = 0
    /// Lowers it: 0 perky, 3 fully wilted.
    public var droop = 0
    /// Raises its tips.
    public var flap = 0
    /// Left and right hands, relative to the ground point.
    public var left = Cell(-10, 5)
    public var right = Cell(10, 5)
    public var footLeft = Cell(0, 0)
    public var footRight = Cell(0, 0)
    public var showsFeet = true
    public var headphones = false
    public var goggles = false

    public init() {}

    /// The row just above the body, where the stem starts.
    public var crown: Int { y + 20 + Int((squash * 2).rounded()) }
}

/// Draws whoever is on stage (`canvas.mascot`) in a given pose. Every mascot shares the same skeleton: eyes
/// about 11 cells up, shoulders at 8, and a crown at 20, so any prop fits any mascot.
public enum Puppet {
    /// Irregular but repeatable blinking.
    public static func isBlinking(_ t: CGFloat, seed: UInt64 = 7) -> Bool {
        let period: CGFloat = 3.1
        let n = (t / period).rounded(.down)
        var random = Rand(seed: seed &+ UInt64(max(0, n)))
        let start = 0.3 + 2.3 * random.unit()
        let local = t - n * period
        return local >= start && local < start + 0.14
    }

    /// Everything except the arms, so props can go between the body and the hands.
    public static func body(_ p: PuppetPose, on c: inout PixelCanvas) {
        let mascot = c.mascot, custom = c.custom
        c.moved(p.x, p.y) { c in
            if let custom { custom.draw(p, on: &c) } else if let retro = mascot.retro { retro.draw(p, on: &c) } else { Classic(mascot).draw(p, on: &c) }
        }
    }

    public static func arms(_ p: PuppetPose, on c: inout PixelCanvas) {
        arm(p, .left, on: &c)
        arm(p, .right, on: &c)
    }

    public enum Side: Sendable { case left, right }

    /// The colour of the mascot's hands.
    public static func limb(_ c: PixelCanvas) -> Ink { c.custom?.limb ?? c.mascot.retro?.limb ?? Classic(c.mascot).limb }

    public static func arm(_ p: PuppetPose, _ side: Side, on c: inout PixelCanvas) {
        let color = limb(c)
        c.moved(p.x, p.y) { c in
            c.part { c in
                switch side {
                case .left: c.line(Cell(-9, 8), p.left, color, thick: 2)
                case .right: c.line(Cell(9, 8), p.right, color, thick: 2)
                }
            }
        }
    }

    public static func draw(_ p: PuppetPose, on c: inout PixelCanvas) {
        body(p, on: &c)
        arms(p, on: &c)
    }

    static func headphones(_ p: PuppetPose, on c: inout PixelCanvas) {
        let top = p.crown - p.y
        c.part { c in
            c.line2(Cell(-9, 13), Cell(-6, top - 1), Paint.red)
            c.rect(-5, top, 12, 1, Paint.red)
            c.rect2(-11, 9, 3, 5, Paint.redDark)
        }
    }

    /// A small helper: an 8-bit mascot at half size.
    public static func mini(_ index: Int, y: Int, eyes: PuppetPose.Eyes, sway: Int, on c: inout PixelCanvas) {
        let cast = Mascot.eightBit
        var big = PixelCanvas()
        big.mascot = cast[((index % cast.count) + cast.count) % cast.count]
        var pose = PuppetPose()
        pose.eyes = eyes
        pose.sway = sway
        body(pose, on: &big)
        for row in 0..<18 {
            for column in -8...8 {
                let color = big.at(column * 2, row * 2)
                if color != 0 { c.dot(column, row + y, color) }
            }
        }
    }
}
