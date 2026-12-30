import CoreGraphics

/// The detailed mascots. Each one is a body shape, something on top, something behind, and a face.
struct Classic {
    let mascot: Mascot
    var main: Ink, shade: Ink, limb: Ink, foot: Ink

    init(_ mascot: Mascot) {
        self.mascot = mascot
        func set(_ a: UInt32, _ b: UInt32, _ c: UInt32, _ d: UInt32) -> (Ink, Ink, Ink, Ink) { (ink(a), ink(b), ink(c), ink(d)) }
        (main, shade, limb, foot) = switch mascot {
        case .pip: set(0xFFD64D, 0xF2AB2E, 0xFFC22E, 0xFF9A3D)
        case .lolo: set(0xFFB3CF, 0xEE86B2, 0xFFB3CF, 0xEE86B2)
        case .miso: set(0xFFF3E2, 0xE6CDB6, 0xFFF3E2, 0xE6CDB6)
        case .bramble: set(0xF0D2A8, 0xD6AC7C, 0xE2BC8E, 0xB98458)
        case .fig: set(0xF08A3C, 0xCC6426, 0x5A3A36, 0x5A3A36)
        case .nori: set(0x34466E, 0x26335A, 0x34466E, 0xF7A836)
        case .puck: set(0x86D65E, 0x5BAE45, 0x86D65E, 0x5BAE45)
        case .morel: set(0xFBEBD0, 0xE2C8A4, 0xFBEBD0, 0xB99470)
        case .prickle: set(0x57BE80, 0x3A9A66, 0x57BE80, 0x8C4A3A)
        case .wick: set(0xFFF6DE, 0xEAD7AE, 0xFFF6DE, 0xB9812E)
        case .cog: set(0xA9C3D6, 0x7E9BB3, 0x7E9BB3, 0x55697F)
        case .crumb: set(0xFBE3B0, 0xE9C47F, 0xC98A4B, 0x94602F)
        case .gale: set(0xB9D8F2, 0x8DB4DC, 0xB9D8F2, 0x8DB4DC)
        case .zuzu: set(0xFFD23F, 0xE8A91F, 0x4A3B4F, 0x4A3B4F)
        case .olwen: set(0xA8754F, 0x855738, 0x855738, 0xF2A033)
        default: set(0xFFF4E6, 0xEAD3CF, 0xB98BE8, 0x8F5FC7)
        }
    }

    func draw(_ p: PuppetPose, on c: inout PixelCanvas) {
        let top = p.crown - p.y
        behind(p, top, on: &c)
        if p.showsFeet { feet(p, on: &c) }
        above(p, top, on: &c)
        torso(p, top, on: &c)
        if p.headphones { Puppet.headphones(p, on: &c) }
        hat(p, top, on: &c)
        c.moved(p.look.x, p.look.y + Int(p.squash.rounded())) { c in face(p, on: &c) }
    }

    // MARK: Parts

    private func feet(_ p: PuppetPose, on c: inout PixelCanvas) {
        if mascot == .gale {
            // A snail's single foot ripples along instead of stepping.
            c.part { c in c.rect(-10 + p.footLeft.x, 0, 22, 2, shade); c.rect(9 + p.footRight.x, 0, 4, 1, shade) }
            return
        }
        let wide = mascot == .pip || mascot == .nori || mascot == .puck
        c.part { c in
            c.rect((wide ? -5 : -4) + p.footLeft.x, p.footLeft.y, wide ? 4 : 3, 2, foot)
            c.rect(3 + p.footRight.x, p.footRight.y, wide ? 4 : 3, 2, foot)
        }
    }

    /// Tails, wings, gills, spines and shells.
    private func behind(_ p: PuppetPose, _ top: Int, on c: inout PixelCanvas) {
        let wag = p.sway + p.flap
        switch mascot {
        case .pip:
            c.part { c in c.line(Cell(-9, 5), Cell(-13, 8 + p.flap), main, thick: 2); c.line(Cell(-9, 4), Cell(-12, 6), shade, thick: 2) }
        case .lolo:
            c.part { c in c.line(Cell(6, 3), Cell(13, 4 + p.flap), main, thick: 3); c.rect(13, 6 + p.flap, 3, 1, shade) }
            for k in 0..<3 {
                let y = top - 10 + k * 4, tip = y + (k - 1) * 3 + p.flap - p.droop
                c.part { c in c.line2(Cell(-9, y), Cell(-14, tip), ink(0xD9468F), thick: 2); c.rect2(-15, tip + 1, 1, 1, ink(0xFF7DB4)) }
            }
        case .miso:
            c.part { c in
                c.line(Cell(7, 3), Cell(14, 4), ink(0x4B3F4E), thick: 2)
                c.line(Cell(14, 4), Cell(15 + p.sway, 12 - p.droop * 2), ink(0x4B3F4E), thick: 2)
            }
        case .bramble:
            c.part { c in
                c.ellipse(0.5, CGFloat(top) / 2 + 3, 11.6, CGFloat(top) / 2 - 0.5, ink(0x6E4A3B))
                for k in 0...8 {
                    let q = CGPoint.polar(15 - CGFloat(p.droop) + CGFloat(max(0, p.flap)) * 0.7, .pi * (0.02 + CGFloat(k) * 0.12))
                    c.line(Cell(0, 11), Cell(Int(q.x.rounded()), 11 + Int((q.y * 0.86).rounded())), ink(k % 2 == 0 ? 0x6E4A3B : 0x8A6049), thick: 2)
                }
            }
        case .fig:
            c.part { c in
                c.ellipse(14, 6 + CGFloat(wag) * 0.5, 4.6, 4, main)
                c.ellipse(17, 11 + CGFloat(wag), 3.6, 4.6, main)
                c.recolor { _, y, _ in y > 12 + wag ? Paint.paper : nil }
            }
        case .gale:
            c.part { c in
                c.ellipse(-9, 10, 8.4, 8.4, Paint.coral)
                c.recolor { x, y, _ in
                    let dx = CGFloat(x) + 9, dy = CGFloat(y) - 10
                    let r = (dx * dx + dy * dy).squareRoot(), a = atan2(dy, dx) / (2 * .pi)
                    return wrap(r / 3.4 - a, 1) < 0.4 ? ink(0xC94F55) : nil
                }
            }
        case .zuzu:
            let up = c.tick % 2 == 0 ? 2 : -1
            c.part { c in c.ellipse2(-12, CGFloat(14 + up - p.droop * 2), 5, 3.6, Paint.sky); c.ellipse2(-11, CGFloat(9 + up / 2 - p.droop), 3.4, 2.4, Paint.sky) }
        default: break
        }
    }

    /// Ears, leaves and antennae that start behind the head.
    private func above(_ p: PuppetPose, _ top: Int, on c: inout PixelCanvas) {
        let s = p.sway, d = p.droop, f = p.flap
        func ears(width: Int, height: Int, outer: Ink, inner: Ink, right: Ink? = nil) {
            let h = max(2, height + f - d * 2)
            for side in [-1, 1] {
                c.part { c in
                    for row in 0..<(h + 5) {
                        let w = max(1, width - row * width / (h + 5))
                        let x = side < 0 ? -9 + row / 3 + (row > 5 ? s / 2 : 0) : 11 - row / 3 - w + (row > 5 ? s / 2 : 0)
                        c.rect(x, top - 5 + row, w, 1, side > 0 ? right ?? outer : outer)
                        if row > 2 && w > 3 { c.rect(x + 1, top - 5 + row, w - 2, 1, inner) }
                    }
                }
            }
        }
        switch mascot {
        case .tully:
            let base = top - 1, tip = base + 6 - d
            c.part { c in
                c.line(Cell(0, base), Cell(s / 2, tip - 1), Paint.leafDark, thick: 2)
                c.ellipse(CGFloat(s) + 0.5, CGFloat(tip) + 2.5 - CGFloat(d) * 0.6, 2, max(1.6, 4 - CGFloat(d) * 0.8), Paint.leaf)
                c.ellipse(CGFloat(s) - 4.5, CGFloat(tip + f) - CGFloat(d) * 0.7, 4.5, 2.4, Paint.leaf)
                c.ellipse(CGFloat(s) + 6, CGFloat(tip + 1 + f) - CGFloat(d) * 0.9, 4.5, 2.6, Paint.leaf)
                c.rect(s - 6, tip + f - Int(CGFloat(d) * 0.7), 4, 1, Paint.leafDark)
                c.rect(s + 4, tip + 1 + f - Int(CGFloat(d) * 0.9), 4, 1, Paint.leafDark)
            }
        case .pip:
            c.part { c in
                c.line(Cell(0, top - 1), Cell(s, top + 5 + f - d), shade)
                c.line(Cell(1, top - 1), Cell(3 + s, top + 4 + f - d), shade)
                c.line(Cell(-1, top - 1), Cell(-3 + s, top + 3 + f - d), shade)
            }
        case .miso: ears(width: 7, height: 4, outer: ink(0xF0A04B), inner: Paint.pink, right: ink(0x4B3F4E))
        case .fig: ears(width: 8, height: 7, outer: main, inner: ink(0x5A3A36))
        case .olwen: ears(width: 5, height: 3, outer: shade, inner: shade)
        case .cog:
            c.part { c in
                c.rect(0, top - 1, 2, 5 - d, Paint.steelDark)
                c.ellipse(0.5 + CGFloat(s) * 0.5, CGFloat(top + 5 - d), 2.2, 2.2, c.tick / 6 % 2 == 0 ? Paint.red : Paint.coral)
            }
            c.part { c in c.rect2(-12, 9, 3, 5, Paint.steelDark) }
        case .gale:
            for side in [-1, 1] {
                let x = side < 0 ? -3 : 4
                c.part { c in
                    c.line(Cell(x, top - 2), Cell(x + side * 2 + s, top + 6 + f - d * 2), main, thick: 1)
                    c.rect(x + side * 2 + s, top + 6 + f - d * 2, 2, 2, Paint.coral)
                }
            }
        case .zuzu:
            for side in [-1, 1] {
                c.part { c in
                    let x = side < 0 ? -3 : 4
                    c.line(Cell(x, top - 1), Cell(x + side * 3 + s, top + 5 + f - d * 2), limb)
                    c.rect(x + side * 3 + s, top + 5 + f - d * 2, 2, 2, limb)
                }
            }
        default: break
        }
    }

    private func torso(_ p: PuppetPose, _ top: Int, on c: inout PixelCanvas) {
        let sq = p.squash, cy = 11.5 + sq, rx = 9.6 - sq * 0.6, ry = 8.4 + sq
        /// A round head and body in one, narrower at the bottom.
        func pear(_ rx: CGFloat, base: CGFloat, _ paint: @escaping (Int, Int) -> Ink? = { _, _ in nil }) {
            c.part { c in
                c.ellipse(0.5, cy, rx, ry, main)
                c.ellipse(0.5, 5.5, base - sq * 0.4, 4.4, main)
                c.recolor { x, y, _ in paint(x, y) ?? (CGFloat(x) > rx - 2 || y < 3 ? shade : nil) }
            }
        }
        /// True inside an ellipse centred on the middle.
        func oval(_ x: Int, _ y: Int, _ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Bool {
            let u = (CGFloat(x) - cx) / rx, v = (CGFloat(y) - cy) / ry
            return u * u + v * v <= 1
        }
        switch mascot {
        case .pip:
            pear(rx, base: 7) { x, y in oval(x, y, 1, 4, 5, 3.6) ? ink(0xFFF1B8) : nil }
        case .lolo:
            pear(rx + 1, base: 5.5) { x, y in oval(x, y, 0.5, 4, 3.6, 3.4) ? ink(0xFFE6EE) : nil }
        case .miso:
            pear(rx, base: 6) { x, y in
                if y > top - 7 && x < -2 - (y % 2) { return ink(0xF0A04B) }
                if y > top - 6 && x > 4 + (y % 2) { return ink(0x4B3F4E) }
                return oval(x, y, -7, 5, 3, 2.4) ? ink(0xF0A04B) : nil
            }
        case .bramble:
            pear(rx - 0.6, base: 6) { x, y in y > top - 5 - (((x % 3) + 3) % 3 == 0 ? 1 : 0) ? ink(0x8A6049) : nil }
        case .fig:
            pear(rx, base: 5.6) { x, y in
                let cheek = y < 11 + Int(sq) && abs(CGFloat(x) - 0.5) > CGFloat(y - 7) * 0.9 && y > 4
                return cheek || oval(x, y, 0.5, 4, 3.2, 3.6) ? Paint.paper : nil
            }
        case .nori:
            pear(rx, base: 7.4) { x, y in
                oval(x, y, -3.4, 11.5 + sq, 4.6, 4.4) || oval(x, y, 4.4, 11.5 + sq, 4.6, 4.4) || oval(x, y, 0.5, 5.5, 5.8, 5) ? Paint.paper : nil
            }
        case .puck:
            c.part { c in c.ellipse2(-5, CGFloat(top) - 1, 4, 4, main) }
            pear(rx + 0.8, base: 7) { x, y in
                if oval(x, y, 0.5, 4, 5.4, 4) { return ink(0xE9F7C4) }
                return y > top - 5 && abs(x - 1) < 8 && (x * 5 + y * 3) % 11 == 0 ? shade : nil
            }
            c.ellipse2(-5, CGFloat(top) - 1, 3, 3, main)
        case .morel:
            pear(rx - 1.8, base: 6.4)
        case .prickle:
            c.part { c in
                c.ellipse(0.5, cy + 0.5, rx - 1.2, ry + 0.6, main)
                c.rect(-7, 5, 16, 6, main)
                c.recolor { x, y, _ in
                    let rib = ((x % 5) + 5) % 5
                    if rib == 3 { return shade }
                    return rib == 1 && y % 4 == 1 ? ink(0xE9F7C4) : nil
                }
            }
            c.part { c in
                for row in 0..<5 { c.rect(-6 - row / 2, 1 + row, 14 + row / 2 * 2, 1, ink(0xD0694C)) }
                c.rect(-9, 5, 20, 2, ink(0xE58563))
            }
        case .wick:
            c.part { c in
                c.rect(-8, 1, 18, top - 2, main)
                c.rect(-7, top - 1, 16, 1, main)
                c.recolor { x, y, _ in x > 7 ? shade : (x + 9) % 4 < 2 && y > top - 4 - ((x + 8) / 4 % 3) ? Paint.white : nil }
            }
            c.part { c in c.rect(-11, 1, 24, 1, Paint.amber); c.rect(-9, 2, 20, 1, Paint.yellow) }
        case .cog:
            c.part { c in
                c.rect(-9, 3, 20, top - 4, main)
                c.rect(-8, 2, 18, top - 2, main)
                c.recolor { x, y, _ in x > 8 || y < 4 ? shade : y > top - 2 ? ink(0xCFE0EC) : nil }
            }
            c.part { c in c.rect(-7, 7, 16, 9 + Int(sq), Paint.screen) }
            c.rect(-5, 4, 2, 1, Paint.red); c.rect(-2, 4, 2, 1, Paint.yellow); c.rect(1, 4, 5, 1, Paint.steelDark)
        case .crumb:
            c.part { c in
                c.rect(-7, 2, 16, top - 7, ink(0xC98A4B))
                c.ellipse2(-4.5, CGFloat(top) - 5, 5.4, 4.6, ink(0xC98A4B))
                c.rect(-5, top - 6, 12, 5, ink(0xC98A4B))
                c.rect(-5, 4, 12, top - 9, main)
                c.ellipse2(-3.8, CGFloat(top) - 5.4, 4, 3.2, main)
                c.rect(-4, top - 7, 10, 4, main)
                c.recolor { x, y, color in color == main && (x * 7 + y * 5) % 19 == 0 ? shade : nil }
            }
        case .gale:
            pear(rx - 1, base: 6.6) { x, y in oval(x, y, 1.5, 4, 4.4, 3) ? ink(0xE3F1FC) : nil }
        case .zuzu:
            pear(rx, base: 6) { _, y in y < 8 && (y / 2) % 2 == 1 ? limb : nil }
        case .olwen:
            pear(rx, base: 7) { x, y in
                if oval(x, y, -3.6, 11.5 + sq, 4.8, 4.6) || oval(x, y, 4.6, 11.5 + sq, 4.8, 4.6) { return ink(0xF7E3C2) }
                guard oval(x, y, 0.5, 4, 5.4, 4) else { return nil }
                return (x + y + 20) % 4 == 0 && y % 2 == 0 ? shade : ink(0xE3BF92)
            }
        default:
            let cap = Int((cy + 4).rounded(.down))
            pear(rx, base: 5.5) { x, y in
                guard y > cap - (((x % 3) + 3) % 3 == 0 ? 1 : 0) else { return nil }
                return CGFloat(x) > rx - 2 ? Paint.violetDark : ink(0xB98BE8)
            }
        }
    }

    /// Things worn on top of the head, over the headphones.
    private func hat(_ p: PuppetPose, _ top: Int, on c: inout PixelCanvas) {
        let s = p.sway, d = p.droop, f = p.flap
        switch mascot {
        case .morel:
            let y = top - 4 - d / 2
            c.part { c in
                c.ellipse(0.5 + CGFloat(s) * 0.4, CGFloat(y), 13.5, 11 + CGFloat(f) * 0.5, Paint.teal)
                c.recolor { x, row, _ in
                    if row < y { return 0 }
                    if row == y { return ink(0x1E8A86) }
                    return (abs(x + 6) < 3 && abs(row - y - 5) < 2) || (abs(x - 4) < 3 && abs(row - y - 7) < 2) || (abs(x - 9) < 2 && abs(row - y - 3) < 2) || (abs(x + 10) < 2 && row == y + 2) ? ink(0xD7F5EE) : nil
                }
            }
        case .prickle:
            c.part { c in
                c.ellipse2(-1.5 + CGFloat(0), CGFloat(top) + 2 - CGFloat(d) * 0.4, 2.4, 2, Paint.pink)
                c.ellipse(0.5 + CGFloat(s) * 0.4, CGFloat(top) + 3.6 + CGFloat(f) * 0.5 - CGFloat(d) * 0.7, 2.2, 2.2, Paint.pink)
                c.rect(0, top + 1, 2, 2, Paint.yellow)
            }
        case .wick:
            c.rect(0, top, 2, 2, Paint.ink)
            let flicker = [0, 1, 0, -1][c.tick / 2 % 4], tall = max(2, 6 + f - d * 2 + c.tick / 2 % 2)
            c.part(outline: Paint.red) { c in
                c.ellipse(0.5, CGFloat(top) + 3.5, 2.8, 2.6, Paint.amber)
                c.line(Cell(0, top + 4), Cell(flicker + s / 2, top + 1 + tall), Paint.amber, thick: 2)
                c.rect(0, top + 2, 2, 3, Paint.yellow)
            }
        case .crumb:
            let x = -2 + s
            c.part { c in c.rect(x, top - 4, 6, 4, Paint.yellow); c.rect(x + 1, top - 5 - min(2, d + 1), 2, 2, Paint.yellow); c.rect(x, top - 1, 6, 1, ink(0xFFF0A6)) }
        case .nori:
            c.part { c in
                c.rect(-7, 5, 16, 2, Paint.red)
                c.line(Cell(-7, 5), Cell(-11 - max(0, -s), 3 + f - min(d, 2)), Paint.red, thick: 2)
            }
        default: break
        }
    }

    // MARK: Face

    private func face(_ p: PuppetPose, on c: inout PixelCanvas) {
        let eye = mascot == .cog ? ink(0x7DF3E1) : Paint.ink
        let glint = mascot == .cog ? eye : Paint.white
        // A frog's eyes sit on top of its head.
        let lift = mascot == .puck ? 7 + Int(p.squash.rounded()) : 0
        if mascot == .puck { c.ellipse2(-3.5, 18.5 + p.squash, 3, 3, Paint.paper) }
        for x in [-4, 4] {
            let y = 10 + lift
            switch p.eyes {
            case .open: c.rect(x, y, 2, 3, eye); c.dot(x, y + 2, glint)
            case .wide: c.rect(x, y, 2, 4, eye); c.dot(x, y + 3, glint)
            case .closed: c.rect(x - 1, y, 4, 1, eye)
            case .happy: c.rect(x, y + 2, 2, 1, eye); c.dot(x - 1, y + 1, eye); c.dot(x + 2, y + 1, eye)
            }
        }
        if p.goggles {
            c.moved(0, lift) { c in
                for x in [-5, 3] {
                    c.part { c in c.rect(x, 9, 4, 5, Paint.sky); c.rect(x + 1, 10, 2, 3, Paint.ink); c.dot(x + 1, 12, Paint.white) }
                }
            }
        }
        if ![.cog, .nori, .olwen].contains(mascot) { c.rect2(-7, 9, 2, 1, mascot == .puck ? ink(0xF7A59A) : ink(0xFFA3A3)) }

        switch mascot {
        case .pip, .nori, .olwen: beak(p, on: &c)
        case .miso, .fig, .bramble:
            c.rect(0, 9, 2, 1, mascot == .miso ? Paint.pink : Paint.ink)
            if mascot == .miso { c.rect2(-12, 10, 3, 1, Paint.steelDark); c.rect2(-12, 8, 3, 1, Paint.steelDark) }
            switch p.mouth {
            case .open: c.rect(-1, 7, 4, 1, ink(0xA8434F)); c.rect(0, 6, 2, 1, ink(0xA8434F))
            case .blow: c.rect(0, 7, 2, 1, ink(0xA8434F))
            case .flat: c.rect(-1, 7, 4, 1, Paint.ink)
            case .none: break
            case .dot, .smile: c.rect2(-1, 8, 1, 1, Paint.ink); c.rect(0, 7, 2, 1, Paint.ink)
            }
        case .puck:
            switch p.mouth {
            case .open: c.rect(-3, 9, 8, 1, Paint.ink); c.rect(-2, 8, 6, 1, ink(0xA8434F)); c.rect(-1, 7, 4, 1, Paint.pink)
            case .blow: c.rect(0, 8, 2, 2, ink(0xA8434F))
            case .none: break
            default: c.rect(-3, 9, 8, 1, Paint.ink); c.rect2(-4, 10, 1, 1, Paint.ink)
            }
        default:
            switch p.mouth {
            case .dot: c.rect(0, 9, 2, 1, eye)
            case .smile: c.dot(-1, 9, eye); c.rect(0, 8, 2, 1, eye); c.dot(2, 9, eye)
            case .open: c.rect(-1, 9, 4, 1, eye); c.rect(-1, 8, 4, 1, ink(0xA8434F)); c.rect(0, 7, 2, 1, ink(0xA8434F))
            case .blow: c.rect(0, 8, 2, 2, ink(0xA8434F))
            case .flat: c.rect(-1, 8, 4, 1, eye)
            case .none: break
            }
        }
    }

    private func beak(_ p: PuppetPose, on c: inout PixelCanvas) {
        guard p.mouth != .none else { return }
        let isOpen = p.mouth == .open || p.mouth == .blow
        let half = mascot == .pip ? 3 : 1
        // A wide bill needs to sit lower to stay clear of the eyes.
        c.moved(0, mascot == .pip ? -1 : 0) { c in c.part { c in
            if isOpen { c.rect(1 - half, 6, half * 2, 2, ink(0xA8434F)) }
            c.rect(1 - half, 8, half * 2, 2, Paint.amber)
            if mascot != .pip { c.rect(0, 7, 2, 1, Paint.amber) } else if !isOpen { c.rect(-1, 7, 4, 1, ink(0xE0701E)) }
        } }
    }
}
