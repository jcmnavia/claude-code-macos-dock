import CoreGraphics

/// Everything a mascot can be doing.
public enum Act: String, CaseIterable, Sendable, Codable {
    // In between.
    case stand, walk, hop, hello, carried
    // Things a mascot picks for fun.
    case typing, reading, thinking, painting
    case coffee, ramen, iceCream
    case skateboard, scooter, plane, balloon, rocket
    case bubbles, guitar, headphones, juggling, kite, fishing
    case dumbbells, jumpRope
    case nap, confetti, flag, umbrella
    // What Claude Code is doing.
    case ponder, command, edit, search, browse, delegate, compact, needsYou, done, failed, spent

    public enum Group: String, CaseIterable, Sendable {
        case work = "Work", snacks = "Snacks", ride = "Ride", play = "Play", sport = "Sport", mood = "Mood"
    }

    public var group: Group? {
        switch self {
        case .typing, .reading, .thinking, .painting: .work
        case .coffee, .ramen, .iceCream: .snacks
        case .skateboard, .scooter, .plane, .balloon, .rocket: .ride
        case .bubbles, .guitar, .headphones, .juggling, .kite, .fishing: .play
        case .dumbbells, .jumpRope: .sport
        case .nap, .confetti, .flag, .umbrella: .mood
        default: nil
        }
    }

    /// The acts that can be picked from the menu and by the shuffle.
    public static let pastimes = allCases.filter { $0.group != nil }

    public var title: String {
        switch self {
        case .typing: "Typing"
        case .reading: "Reading"
        case .thinking: "Thinking"
        case .painting: "Painting"
        case .coffee: "Coffee"
        case .ramen: "Ramen"
        case .iceCream: "Ice Cream"
        case .skateboard: "Skateboard"
        case .scooter: "Scooter"
        case .plane: "Plane"
        case .balloon: "Hot-Air Balloon"
        case .rocket: "Rocket"
        case .bubbles: "Bubbles"
        case .guitar: "Guitar"
        case .headphones: "Headphones Dance"
        case .juggling: "Juggling"
        case .kite: "Kite"
        case .fishing: "Fishing"
        case .dumbbells: "Weights"
        case .jumpRope: "Jump Rope"
        case .nap: "Nap"
        case .confetti: "Confetti"
        case .flag: "Flag"
        case .umbrella: "Umbrella in the Rain"
        default: rawValue
        }
    }

    /// Cells per second along the Dock. Zero stays in place.
    public var speed: CGFloat {
        switch self {
        case .walk: 13
        case .skateboard: 38
        case .scooter: 30
        case .plane: 52
        case .balloon: 11
        case .rocket: 66
        default: 0
        }
    }

    public var travels: Bool { speed > 0 }

    /// How high above the Dock the act flies once it is up.
    public var cruise: CGFloat {
        switch self {
        case .plane: 24
        case .balloon: 18
        case .rocket: 26
        default: 0
        }
    }

    /// Seconds the act runs for when it is picked by the shuffle or the menu.
    public var length: CGFloat {
        switch self {
        case .hop: 0.42
        case .hello: 2.2
        case .walk: 5
        case .confetti: 6
        case .plane, .rocket: 16
        case .balloon: 24
        case .nap: 30
        case .fishing: 24
        case .skateboard, .scooter: 14
        case .reading, .painting, .typing: 18
        default: 14
        }
    }

    /// Extras this act can be combined with.
    public var extras: [Extra] {
        switch self {
        case .typing: [.coffee, .headphones]
        case .reading: [.coffee, .headphones]
        case .skateboard, .scooter, .painting: [.headphones]
        case .plane, .balloon, .rocket: [.bubbles]
        default: []
        }
    }
}

/// Something layered on top of an act.
public enum Extra: String, CaseIterable, Sendable, Codable {
    case coffee, headphones, bubbles
}

/// A small helper standing for one subagent.
public struct Helper: Sendable, Equatable {
    public enum Phase: Sendable, Equatable { case working, finished }
    public var id: String
    /// Picks the colour, and stays the same for the helper's whole life.
    public var look: Int
    public var phase: Phase
    /// Seconds since the phase began.
    public var age: CGFloat

    public init(id: String, look: Int, phase: Phase = .working, age: CGFloat = 0) {
        self.id = id; self.look = look; self.phase = phase; self.age = age
    }
}

/// One moment of the show. The same scene always draws the same picture.
public struct Scene: Sendable, Equatable {
    public var act: Act
    /// Seconds since the act began.
    public var t: CGFloat
    /// 1 to the right, -1 to the left. Only matters for acts that travel.
    public var facing = 1
    public var extra: Extra?
    public var helpers: [Helper] = []
    public var mascot = Mascot.tully
    public var custom: CustomMascot?

    public init(_ act: Act, t: CGFloat, mascot: Mascot = .tully, facing: Int = 1, extra: Extra? = nil, helpers: [Helper] = []) {
        self.mascot = mascot; self.act = act; self.t = t; self.facing = facing; self.extra = extra; self.helpers = helpers
    }

    public func render() -> PixelCanvas {
        var c = PixelCanvas()
        c.mascot = mascot
        c.custom = custom
        c.tick = Int(t * 12)
        draw(on: &c)
        if act.travels && facing < 0 { c = c.mirrored() }
        for (slot, helper) in helpers.prefix(5).enumerated() { drawHelper(helper, slot: slot, on: &c) }
        return c
    }

    private func draw(on c: inout PixelCanvas) {
        switch act {
        case .stand: stand(&c)
        case .walk: walk(&c)
        case .hop: hop(&c)
        case .hello: hello(&c)
        case .carried: carried(&c)
        case .typing: typing(&c)
        case .reading: reading(&c)
        case .thinking: thinking(&c)
        case .painting: painting(&c)
        case .coffee: coffee(&c)
        case .ramen: ramen(&c)
        case .iceCream: iceCream(&c)
        case .skateboard: skateboard(&c)
        case .scooter: scooter(&c)
        case .plane: plane(&c)
        case .balloon: balloon(&c)
        case .rocket: rocket(&c)
        case .bubbles: bubbles(&c)
        case .guitar: guitar(&c)
        case .headphones: headphones(&c)
        case .juggling: juggling(&c)
        case .kite: kite(&c)
        case .fishing: fishing(&c)
        case .dumbbells: dumbbells(&c)
        case .jumpRope: jumpRope(&c)
        case .nap: nap(&c)
        case .confetti: confetti(&c)
        case .flag: flag(&c)
        case .umbrella: umbrella(&c)
        case .ponder: ponder(&c)
        case .command, .edit, .search, .browse: atWork(&c)
        case .delegate: delegate(&c)
        case .compact: compact(&c)
        case .needsYou: needsYou(&c)
        case .done: done(&c)
        case .failed: failed(&c)
        case .spent: spent(&c)
        }
    }

    // MARK: Timing

    /// Counts up `rate` times a second, wrapping at `count`.
    func beat(_ rate: CGFloat, _ count: Int, offset: CGFloat = 0) -> Int {
        let n = Int(((t + offset) * rate).rounded(.down)) % count
        return n < 0 ? n + count : n
    }

    /// A sine rounded to whole cells.
    func swing(_ hz: CGFloat, _ size: CGFloat, phase: CGFloat = 0) -> Int {
        Int((sin((t * hz + phase) * 2 * .pi) * size).rounded())
    }

    /// A relaxed pose that blinks and breathes.
    func calm() -> PuppetPose {
        var p = PuppetPose()
        if Puppet.isBlinking(t) { p.eyes = .closed }
        p.squash = sin(t * 2.2) < -0.35 ? -0.5 : 0
        p.sway = swing(0.22, 1.2)
        return p
    }
}
