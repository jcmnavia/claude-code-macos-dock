import CoreGraphics

/// An 8-bit mascot: a sprite of big square pixels in three colours, plus a dark one for the border and eyes.
///
/// One sprite pixel is two cells wide and tall. Column 5 of 11 is the middle, and the eyes sit in columns 3 and 7.
struct Retro {
    /// The body, bottom row last. `a`, `b` and `c` are the three colours.
    var rows: [String]
    /// Drawn above the body; moves with `sway`, `flap` and `droop`.
    var topper: [String] = []
    var a: Ink, b: Ink, c: Ink
    var dark = ink(0x20182B)
    var eye: Ink?
    var limb: Ink
    /// Row the body starts on: 2 leaves room for feet, 0 rests on the ground.
    var base = 2

    func draw(_ p: PuppetPose, on canvas: inout PixelCanvas) {
        let squash = Int(p.squash.rounded())
        // Squashing drops a row from the middle of the sprite and stretching repeats one.
        var body = rows
        if squash < 0 { for _ in 0..<min(-squash, 2) where body.count > 5 { body.remove(at: body.count - 3) } }
        if squash > 0 { body.insert(body[body.count - 3], at: body.count - 3) }

        var grid: [Cell: Ink] = [:]
        func add(_ lines: [String], bottom: Int, dx: Int = 0) {
            for (j, line) in lines.enumerated() {
                let row = bottom + lines.count - 1 - j
                let start = -(line.count - 11) / 2 + dx
                for (i, character) in line.enumerated() {
                    let color: Ink? = switch character { case "a": a; case "b": b; case "c": c; case "k": dark; default: nil }
                    if let color { grid[Cell(start + i, row)] = color }
                }
            }
        }
        if p.showsFeet && base > 0 {
            for (foot, column) in [(p.footLeft, 3), (p.footRight, 6)] {
                let row = foot.y > 0 ? 1 : foot.y < -1 ? -1 : 0
                for i in 0..<2 { grid[Cell(column + i + Int((CGFloat(foot.x) / 2).rounded()), row)] = b }
            }
        }
        let lean = Int((CGFloat(p.sway) / 2).rounded()), drop = min(topper.count, p.droop / 2) - (p.flap > 1 ? 1 : 0)
        add(topper, bottom: base / 2 + body.count - drop, dx: topper.isEmpty ? 0 : lean)
        add(body, bottom: base / 2)

        var border: [Cell: Ink] = [:]
        for cell in grid.keys {
            for step in [Cell(1, 0), Cell(-1, 0), Cell(0, 1), Cell(0, -1)] where grid[cell + step] == nil { border[cell + step] = dark }
        }
        for (cell, color) in border { canvas.rect(-10 + cell.x * 2, cell.y * 2, 2, 2, color) }
        for (cell, color) in grid { canvas.rect(-10 + cell.x * 2, cell.y * 2, 2, 2, color) }

        if p.headphones { Puppet.headphones(p, on: &canvas) }
        face(p, dy: squash < 0 ? -2 : squash > 0 ? 2 : 0, on: &canvas)
    }

    private func face(_ p: PuppetPose, dy: Int, on canvas: inout PixelCanvas) {
        let color = eye ?? dark
        // The face moves in whole sprite pixels.
        let dx = abs(p.look.x) >= 2 ? p.look.x.signum() * 2 : 0
        canvas.moved(dx, dy) { canvas in
            for x in [-4, 4] {
                switch p.eyes {
                case .open: canvas.rect(x, 10, 2, 4, color)
                case .wide: canvas.rect(x, 8, 2, 6, color)
                case .closed: canvas.rect(x, 10, 2, 2, color)
                case .happy: canvas.rect(x, 12, 2, 2, color); canvas.rect(x < 0 ? x - 2 : x + 2, 10, 2, 2, color)
                }
                if p.goggles {
                    canvas.part(outline: nil) { canvas in canvas.rect(x - 2, 8, 6, 8, dark); canvas.rect(x, 10, 2, 4, Paint.sky) }
                }
            }
            switch p.mouth {
            case .open: canvas.rect(-2, 6, 6, 2, color); canvas.rect(0, 4, 2, 2, color)
            case .smile: canvas.rect(0, 6, 2, 2, color); canvas.rect(-2, 8, 2, 2, color); canvas.rect(2, 8, 2, 2, color)
            case .blow, .dot: canvas.rect(0, 8, 2, 2, color)
            case .flat: canvas.rect(-2, 8, 6, 2, color)
            case .none: break
            }
        }
    }
}


extension Mascot {
    var retro: Retro? { isEightBit ? Mascot.sprites[self] : nil }

    private static let sprites: [Mascot: Retro] = [
        .gloop: Retro(
            rows: [
                "....aaa....", "..aaaaaaa..", ".aacaaaaaa.", ".acaaaaaaa.", ".aaaaaaaaa.",
                ".aaaaaaaaa.", "aaaaaaaabaa", "aabaaaaabba", "abbaaaaaaaa", "aaaabaaaaaa",
            ],
            topper: [".....a....."],
            a: ink(0x6BE07A), b: ink(0x35A856), c: ink(0xE4FFD9), limb: ink(0x6BE07A), base: 0),
        .wisp: Retro(
            rows: [
                "....aaa....", "..aaaaaaa..", ".aaaaaaaaa.", ".aaaaaaaaa.", ".aaaaaaaaa.",
                ".aaaaaaaab.", "..aaaaaabb.", "...aaaabb..", ".....abb...", "......bb.b.", ".......bb..",
            ].dropLast(1).map { $0 },
            topper: [".......c...", "....bbb....", "...bbbbb..."],
            a: ink(0xBFE3FF), b: ink(0x7AA7F0), c: ink(0xFFE27A), limb: ink(0xBFE3FF), base: 0),
        .dot: Retro(
            rows: [
                "...bbbbb...", "..ccccccc..", ".ccccccccc.", ".ccccccccc.", ".ccccccccc.",
                ".aaaabaaaa.", ".abaabaaba.", ".aaaabaaaa.", "..abababa..",
            ],
            topper: ["..b.....b..", "...b...b..."],
            a: ink(0xF0483E), b: ink(0x4A2A3A), c: ink(0xFFD9B8), limb: ink(0x4A2A3A)),
        .dibs: Retro(
            rows: [
                "...aaaaaa..", "b.aaaaaaaa.", "..aaaaaaaa.", "b.aaaaaaaa.", "..aaaaaaaa.",
                "b.aaacccca.", "aaaacccca..", ".aaacccca..", "..aaaccaa..",
            ],
            topper: ["....b.b...."],
            a: ink(0xFF9F45), b: ink(0x2FA89B), c: ink(0xFFE9B0), limb: ink(0xFF9F45)),
        .flop: Retro(
            rows: [
                "aaabbbbbaa.", "aaabbabbaaa", "aaabbbbbaaa", "aaaaaaaaaaa", "accccccccca",
                "accccccccca", "accccccccca", "accccccccca", "aaaaaaaaaaa",
            ],
            a: ink(0x4F6FE3), b: ink(0xB9C4D4), c: ink(0xFFF8E8), limb: ink(0x4F6FE3)),
        .zib: Retro(
            rows: [
                "..aaaaaaa..", ".aaaaaaaaa.", "aaaaaaaaaaa", "aaaaaaaaaaa", ".aaaaaaaaa.",
                "..aaaaaaa..", "...bbbbb...", "..bbcccbb..", "..bbbbbbb..",
            ],
            topper: [".c.......c.", "..a.....a..", "...a...a..."],
            a: ink(0x5FD9D0), b: ink(0x8C5BD6), c: ink(0xFFE05C), limb: ink(0x5FD9D0)),
        .batty: Retro(
            rows: [
                "....aaaaaaa....", "...aaaaaaaaa...", "bb.aaaaaaaaa.bb", "bbbaaaaaaaaabbb", "bbbaaaaaaaaabbb",
                "bbbaaaaaaaaabbb", "b.baaacccaaab.b", "....acccccaa...", ".....aaaaa.....",
            ],
            topper: ["..a.....a..", "..ab...ba.."],
            a: ink(0x7B5BC4), b: ink(0x4E3A8C), c: ink(0xC9B4F2), eye: ink(0xFFE97A), limb: ink(0x7B5BC4)),
        .clank: Retro(
            rows: [
                "...aaaaa...", "..aaaaaaa..", ".aaaaaaaaa.", ".accccccca.", ".accccccca.",
                ".aaaaaaaaa.", "..bbbabbb..", ".bbbaaabbb.", "..bbbabbb..",
            ],
            topper: ["...bb......", "..bbbb.....", "....bb....."],
            a: ink(0xB4C3D6), b: ink(0xE2493F), c: ink(0x2C2440), eye: ink(0xFFF3B0), limb: ink(0xB4C3D6)),
    ]
}
