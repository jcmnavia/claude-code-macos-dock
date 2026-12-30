import CoreGraphics

/// Decides what the mascot does next and where it is. Distances are in cells along the Dock.
public struct Director: Sendable {
    public private(set) var act = Act.stand
    public private(set) var t: CGFloat = 0
    public private(set) var x: CGFloat
    public private(set) var altitude: CGFloat = 0
    public private(set) var facing = 1
    public private(set) var extra: Extra?

    /// How far the mascot may go.
    public var range: ClosedRange<CGFloat> { didSet { if act != .carried { x = clamp(x, range.lowerBound, range.upperBound) } } }
    /// Leaves out acts that travel or fly.
    public var staysPut = false

    /// The act picked by the user, which repeats until another is picked. Nil shuffles.
    public private(set) var chosen: Act?

    private var random: Rand
    private var next: (act: Act, extra: Extra?)?
    private var limit: CGFloat = 3
    private var recent: [Act] = []
    private var quiet: CGFloat = 0
    private var isFalling = false
    private var fallSpeed: CGFloat = 0

    /// Seconds without anything happening before the mascot falls asleep.
    public static let bedtime: CGFloat = 300
    private static let claudeActs: Set<Act> = [.ponder, .command, .edit, .search, .browse, .delegate, .compact, .needsYou, .done, .failed, .spent]
    private static let deskActs: Set<Act> = [.command, .edit, .search, .browse]

    public init(range: ClosedRange<CGFloat>, seed: UInt64) {
        self.range = range
        random = Rand(seed: seed)
        x = (range.lowerBound + range.upperBound) / 2
    }

    // MARK: Requests

    /// Repeats `act` until told otherwise. Nil goes back to shuffling.
    public mutating func choose(_ act: Act?) {
        chosen = act
        quiet = 0
        next = act.map { ($0, nil) } ?? (.stand, nil)
        limit = 0
    }

    public mutating func poke() {
        guard act != .carried else { return }
        quiet = 0
        if altitude < 0.5 { begin(.hello) }
    }

    public mutating func pickUp() { quiet = 0; next = nil; begin(.carried) }

    public mutating func carry(toX newX: CGFloat, altitude newAltitude: CGFloat) {
        guard act == .carried else { return }
        x = newX
        altitude = max(0, newAltitude)
    }

    public mutating func drop() {
        guard act == .carried else { return }
        isFalling = true
        fallSpeed = 0
    }

    /// Puts the mascot in the middle of the Dock. Used once, when the Dock has just been found.
    public mutating func carryToMiddle() { x = (range.lowerBound + range.upperBound) / 2 }

    // MARK: Time

    /// Moves on by `dt` seconds. `wanted` is what Claude Code is doing, if anything.
    public mutating func advance(_ dt: CGFloat, wanted: Act? = nil, helpers: Int = 0) {
        t += dt
        if act == .carried {
            guard isFalling else { return }
            fallSpeed += 160 * dt
            altitude = max(0, altitude - fallSpeed * dt)
            if altitude == 0 {
                isFalling = false
                x = clamp(x, range.lowerBound, range.upperBound)
                next = (chosen ?? .stand, nil)
                begin(.hop)
            }
            return
        }
        quiet = wanted == nil ? quiet + dt : 0

        if act == .hop {
            if t >= Act.hop.length { let up = next ?? (.stand, nil); next = nil; begin(up.act, extra: up.extra) }
        } else if let wanted {
            follow(wanted, helpers: helpers)
        } else if Self.claudeActs.contains(act) {
            go(chosen ?? .stand)
        } else {
            amuse()
        }
        move(dt, isLeaving: next != nil && act != .hop, inHurry: wanted != nil)
    }

    private mutating func follow(_ wanted: Act, helpers: Int) {
        if act.cruise > 0 && altitude > 0.5 { next = (wanted, nil); return }
        // Helpers stand to the left and the monitor to the right, so walk over to where they fit.
        let left = helpers > 0 ? CGFloat(min(helpers, 5)) * 11 + 6 : 0
        let right: CGFloat = Self.deskActs.contains(wanted) ? 34 : 0
        let room = (range.lowerBound + left)...max(range.lowerBound + left, range.upperBound - right)
        if range.upperBound - range.lowerBound > left + right, wanted != .needsYou, !staysPut, !room.contains(x) {
            if act != .walk { begin(.walk) }
            facing = x < room.lowerBound ? 1 : -1
            return
        }
        guard act != wanted else { return }
        let isUrgent = [.needsYou, .done, .failed, .spent].contains(wanted)
        if Self.claudeActs.contains(act) && t < 1.2 && !isUrgent { return }
        if Self.deskActs.contains(act) && Self.deskActs.contains(wanted) { begin(wanted) } else { go(wanted) }
    }

    private mutating func amuse() {
        if let up = next, altitude <= 0.5 { go(up.act, extra: up.extra); return }
        guard next == nil else { return }
        if let chosen {
            if act != chosen && (act != .hello || t >= limit) { go(chosen) }
            return
        }
        guard t >= limit else { return }
        if act == .nap && quiet > Self.bedtime { return }
        if act != .stand { next = (.stand, nil); return }
        if quiet > Self.bedtime { go(.nap); return }

        let options = ([.walk] + Act.pastimes).filter { !recent.contains($0) && !(staysPut && $0.travels) }
        guard let pick = random.weighted(options.map { ($0, $0 == .walk ? 3 : $0 == .nap ? 0.4 : 1) }) else { return }
        recent = Array((recent + [pick]).suffix(8))
        go(pick, extra: random.chance(0.35) ? random.pick(pick.extras) : nil)
    }

    /// Changes act by way of a little hop, which hides props coming and going.
    private mutating func go(_ act: Act, extra: Extra? = nil) {
        let isPlain = act == .stand && self.act == .walk || act == .walk && self.act == .stand
        if isPlain || self.act == .stand && act == .stand { next = nil; begin(act, extra: extra); return }
        begin(.hop)
        next = (act, extra)
    }

    private mutating func begin(_ act: Act, extra: Extra? = nil) {
        self.act = act
        self.extra = extra
        t = 0
        limit = act == .stand ? random.range(2.5...7) : act.length
        if act.travels {
            // Head for whichever end is farther away.
            facing = x - range.lowerBound > range.upperBound - x ? -1 : 1
        }
    }

    private mutating func move(_ dt: CGFloat, isLeaving: Bool, inHurry: Bool) {
        if act.travels {
            x += CGFloat(facing) * act.speed * (inHurry && act == .walk ? 2.2 : 1) * dt * min(1, t / 0.5)
            if x >= range.upperBound { x = range.upperBound; facing = -1 }
            if x <= range.lowerBound { x = range.lowerBound; facing = 1 }
        }
        let target = isLeaving ? 0 : act.cruise
        let step = (inHurry ? 60 : 20) * dt
        altitude = altitude < target ? min(target, altitude + step) : max(target, altitude - step)
    }
}
