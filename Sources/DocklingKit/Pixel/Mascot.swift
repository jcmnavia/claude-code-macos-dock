/// The cast. All original characters.
public enum Mascot: String, CaseIterable, Sendable, Codable {
    // Detailed pixel art.
    case tully, pip, lolo, miso, bramble, fig, nori, puck, morel, prickle, wick, cog, crumb, gale, zuzu, olwen
    // 8-bit: big square pixels and only a few colours each.
    case gloop, wisp, dot, dibs, flop, zib, batty, clank

    public static let detailed = allCases.filter { !$0.isEightBit }
    public static let eightBit = allCases.filter { $0.isEightBit }

    public var isEightBit: Bool {
        switch self {
        case .gloop, .wisp, .dot, .dibs, .flop, .zib, .batty, .clank: true
        default: false
        }
    }

    public var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    public var kind: String {
        switch self {
        case .tully: "turnip"
        case .pip: "duckling"
        case .lolo: "axolotl"
        case .miso: "calico cat"
        case .bramble: "hedgehog"
        case .fig: "fox"
        case .nori: "penguin"
        case .puck: "frog"
        case .morel: "mushroom"
        case .prickle: "potted cactus"
        case .wick: "candle"
        case .cog: "robot"
        case .crumb: "slice of toast"
        case .gale: "snail"
        case .zuzu: "bumblebee"
        case .olwen: "owl"
        case .gloop: "slime"
        case .wisp: "ghost"
        case .dot: "ladybug"
        case .dibs: "dinosaur"
        case .flop: "floppy disk"
        case .zib: "alien"
        case .batty: "bat"
        case .clank: "knight"
        }
    }

    public var title: String { "\(name) the \(kind)" }
}
