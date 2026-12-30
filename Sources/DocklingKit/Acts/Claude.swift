import CoreGraphics

/// Acting out what Claude Code is doing.
extension Scene {
    func ponder(_ c: inout PixelCanvas) {
        var p = calm()
        p.look = Cell([1, 1, -1, 0][beat(0.5, 4)], 1)
        p.right = Cell(5, 6)
        p.mouth = .flat
        Puppet.draw(p, on: &c)
        thought(24, 38, on: &c)
        for k in 0..<3 { c.rect(18 + k * 5, beat(3, 3) == k ? 39 : 37, 2, 2, [Paint.teal, Paint.blue, Paint.violetDark][k]) }
    }

    /// The mascot at the laptop with a monitor alongside that shows the kind of work.
    func atWork(_ c: inout PixelCanvas) {
        var p = calm()
        p.look = Cell(wrap(t, 4) < 2.6 ? 2 : 0, 0)
        let isReading = act == .search || act == .browse
        let k = beat(isReading ? 3 : 11, 4)
        Puppet.body(p, on: &c)
        laptop(&c)
        p.left = Cell(-10, k == 1 && !isReading ? 3 : 1)
        p.right = Cell(10, k == 3 ? 3 : 1)
        Puppet.arms(p, on: &c)

        c.part { c in c.rect(27, 0, 8, 1, Paint.steelDark); c.rect(30, 1, 2, 5, Paint.steelDark) }
        c.part { c in c.rect(16, 6, 30, 21, Paint.steel) }
        c.rect(17, 7, 28, 19, act == .command ? Paint.screen : Paint.paper)
        c.moved(17, 7) { c in
            switch act {
            case .command: terminal(&c)
            case .edit: diff(&c)
            case .search: page(&c)
            default: browser(&c)
            }
        }
    }

    private static let lineLengths = [14, 20, 9, 17, 22, 12, 19, 7]

    // The screen is 28 by 19 cells with its origin at the bottom-left.

    private func terminal(_ c: inout PixelCanvas) {
        let typed = Int(t * 16)
        let perLine = 20
        let line = typed / perLine
        for row in 0..<5 {
            let n = line - 4 + row
            let real = line < 4 ? row : n
            guard real <= line else { continue }
            let y = 15 - row * 3 - 1
            let full = Self.lineLengths[real % 8]
            let shown = real == line ? min(full, typed % perLine) : full
            c.rect(2, y, 2, 1, Paint.lime)
            c.rect(5, y, min(shown, 21), 1, real % 3 == 1 ? Paint.steelLight : Paint.sky)
            if real == line && beat(5, 2) == 0 { c.rect(6 + min(shown, 20), y, 1, 2, Paint.white) }
        }
    }

    private func diff(_ c: inout PixelCanvas) {
        let cycle = wrap(t, 2.6)
        for row in 0..<5 {
            let y = 15 - row * 3 - 1
            let length = Self.lineLengths[(row + Int(t / 2.6)) % 8]
            if row == 2 {
                let isOld = cycle < 1.1
                let width = isOld ? 18 - Int(max(0, cycle - 0.5) * 30) : min(20, Int((cycle - 1.1) * 26))
                c.rect(0, y - 1, 28, 3, isOld ? ink(0xFFD9D9) : ink(0xD6F5DA))
                if width > 0 { c.rect(4, y, width, 1, isOld ? Paint.red : Paint.leafDark) }
                c.rect(1, y, 2, 1, isOld ? Paint.red : Paint.leafDark)
            } else {
                c.rect(4, y, length, 1, Paint.grey)
            }
        }
    }

    private func page(_ c: inout PixelCanvas) {
        let row = beat(2.4, 5)
        c.rect(1, 16 - row * 3 - 1, 26, 3, ink(0xFFEFA8))
        for k in 0..<6 { c.rect(3, 16 - k * 3, Self.lineLengths[(k + Int(t / 2.5)) % 8], 1, k == row ? Paint.amber : Paint.grey) }
        c.part { c in c.ellipse(21, CGFloat(16 - row * 3), 2.6, 2.6, Paint.sky); c.line(Cell(23, 13 - row * 3), Cell(25, 11 - row * 3), Paint.woodDark) }
    }

    private func browser(_ c: inout PixelCanvas) {
        c.rect(0, 16, 28, 3, Paint.steelLight)
        for (k, color) in [Paint.red, Paint.yellow, Paint.lime].enumerated() { c.dot(1 + k * 2, 17, color) }
        c.rect(8, 17, 18, 1, Paint.white)
        let cycle = wrap(t, 3)
        if cycle < 0.9 {
            c.rect(0, 15, Int(cycle / 0.9 * 28), 1, Paint.blue)
            return
        }
        let scroll = min(6, Int((cycle - 0.9) * 4))
        func block(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Ink) {
            for row in y..<(y + h) where row >= 0 && row < 15 { c.rect(x, row, w, 1, color) }
        }
        block(2, 7 + scroll, 24, 7, Paint.sky)
        block(5, 8 + scroll, 6, 4, Paint.lime)
        block(18, 10 + scroll, 3, 3, Paint.yellow)
        block(2, 4 + scroll, 20, 1, Paint.grey)
        block(2, 2 + scroll, 15, 1, Paint.grey)
        block(2, -5 + scroll, 11, 5, Paint.pink)
        block(15, -5 + scroll, 11, 5, Paint.teal)
    }

    /// Sends a paper plane over to the helpers.
    func delegate(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 2.4)
        let isWinding = cycle < 0.6
        p.look = Cell(-2, isWinding ? 0 : 1)
        p.mouth = isWinding ? .dot : .smile
        p.left = isWinding ? Cell(-5, 14) : Cell(-14, 12)
        p.squash = isWinding ? -0.5 : 0.5
        Puppet.draw(p, on: &c)
        let u = isWinding ? 0 : (cycle - 0.6) / 1.8
        let x = isWinding ? -9 : -16 - Int(u * 44), y = isWinding ? 17 : 16 + Int(sin(u * .pi) * 14 - u * 2)
        c.part { c in
            c.sprite(["...wwwww", ".wwwwgg.", "wwwwg...", "...wg..."], x: x, top: y + 3, key: ["w": Paint.white, "g": Paint.steelLight])
        }
    }

    /// Jumping on a stack of paper until it is flat.
    func compact(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        let cycle = wrap(t, 3.6)
        let jumps = min(3, Int(cycle / 0.9))
        let u = wrap(cycle, 0.9) / 0.9
        let height = [14, 10, 6, 3][jumps]
        let isDown = u < 0.16
        let stack = isDown && jumps > 0 ? height - 1 : height
        p.y = stack + (isDown ? 0 : Int((4 * u * (1 - u) * 13).rounded()))
        p.squash = isDown ? -2 : 0.5
        p.flap = u < 0.5 ? -1 : 2
        p.eyes = isDown ? .closed : .open
        p.mouth = .smile
        p.left = isDown ? Cell(-12, 6) : Cell(-13, 14); p.right = isDown ? Cell(12, 6) : Cell(13, 14)
        c.part { c in c.rect(-13, 0, 28, max(1, stack), Paint.paper) }
        for row in stride(from: 1, to: max(1, stack), by: 2) { c.rect(-11 + row % 3, row, 22 - (row * 5) % 7, 1, row % 4 == 1 ? Paint.grey : Paint.steelLight) }
        Puppet.draw(p, on: &c)
        if isDown && jumps > 0 { puff(0, 0, age: u / 0.16 * 0.9, on: &c); for x in [-18, 19] { c.rect(x, 3, 1, 3, Paint.amber) } }
    }

    /// Claude is waiting for an answer: the mascot holds up a sign.
    func needsYou(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 3)
        p.y = cycle < 0.6 ? Int(abs(sin(cycle / 0.3 * .pi) * 4).rounded()) : 0
        p.eyes = cycle < 0.6 ? .wide : p.eyes
        p.mouth = cycle < 0.6 ? .open : .dot
        p.left = [Cell(-13, 15), Cell(-15, 13)][cycle < 1.5 ? beat(6, 2) : 1]
        p.right = Cell(13, 15)
        Puppet.body(p, on: &c)
        Puppet.arm(p, .left, on: &c)
        c.moved(0, p.y) { c in
            c.part { c in c.rect(14, 10, 2, 16, Paint.wood) }
            c.part { c in c.rect(7, 26, 16, 15, Paint.yellow) }
            c.sprite([".iiii.", "ii..ii", "....ii", "...ii.", "..ii..", "..ii..", "......", "..ii..", "..ii.."], x: 12, top: 38, key: ["i": Paint.ink])
        }
        Puppet.arm(p, .right, on: &c)
    }

    func done(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        let u = wrap(t, 0.6) / 0.6
        p.y = t < 1.2 ? Int((4 * u * (1 - u) * 9).rounded()) : 0
        p.squash = t < 1.2 ? (u < 0.1 ? -1.5 : 0.5) : 0
        p.eyes = .happy
        p.mouth = .open
        p.flap = u < 0.5 ? 0 : 2
        p.left = Cell(-13, 17); p.right = Cell(13, 17)
        Puppet.draw(p, on: &c)
        for k in 0..<10 {
            let angle = CGFloat(k) / 10 * 2 * .pi, age = min(1, t / 1.1)
            guard age < 1 else { break }
            let q = CGPoint.polar(18 + age * 14, angle)
            if q.y > -22 { c.rect(Int(q.x), Int(q.y) + 24, 2, 2, Paint.party[k % 6]) }
        }
        c.part { c in c.line(Cell(19, 30), Cell(22, 27), Paint.leaf, thick: 2); c.line(Cell(22, 27), Cell(28, 34), Paint.leaf, thick: 2) }
    }

    func failed(_ c: inout PixelCanvas) {
        var p = calm()
        p.droop = 3
        p.mouth = .flat
        p.look = Cell(0, -1)
        p.squash = -1
        rain(from: 38, x: -14, width: 30, on: &c) { x in abs(x) < 9 ? 26 : 0 }
        Puppet.draw(p, on: &c)
        cloud(-7 + swing(0.3, 1), 42, Paint.grey, on: &c)
    }

    /// Out of usage: asleep at the laptop until things reset.
    func spent(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        p.eyes = .closed
        p.mouth = .none
        p.droop = 3
        p.y = -2
        p.squash = sin(t * 1.5) > 0 ? -1.5 : -2
        p.showsFeet = false
        Puppet.body(p, on: &c)
        laptop(&c)
        c.part { c in c.rect(-10, 1, 3, 2, Puppet.limb(c)); c.rect(9, 1, 3, 2, Puppet.limb(c)) }
        snores(11, 18, on: &c)
        c.part { c in c.ellipse(24, 5, 4.6, 4.6, Paint.white); c.rect(21, 0, 1, 1, Paint.red); c.rect(27, 0, 1, 1, Paint.red); c.rect(21, 10, 2, 1, Paint.red); c.rect(26, 10, 2, 1, Paint.red) }
        c.rect(24, 5, 1, 3, Paint.ink)
        let hand = [Cell(2, 0), Cell(1, -2), Cell(-1, -2), Cell(-2, 0)][beat(0.5, 4)]
        c.line(Cell(24, 5), Cell(24 + hand.x, 5 + hand.y), Paint.red)
    }

    // MARK: Helpers

    /// Helpers stand to the left, first one closest.
    static func helperX(_ slot: Int) -> Int { -22 - slot * 11 }

    /// Seconds a finished helper stays before it has sunk back into the ground.
    public static let farewell: CGFloat = 1.6

    func drawHelper(_ helper: Helper, slot: Int, on c: inout PixelCanvas) {
        var y = 0
        var eyes = PuppetPose.Eyes.open
        let t = helper.age
        switch helper.phase {
        case .working:
            if t < 0.5 { y = Int(lerp(-18, 0, Ease.outBack(t / 0.5)).rounded()) }
            if Puppet.isBlinking(t, seed: UInt64(helper.look + 11)) { eyes = .closed }
        case .finished:
            eyes = .happy
            y = t < 0.9 ? Int(abs(sin(t / 0.45 * .pi) * 4).rounded()) : Int(lerp(0, -18, Ease.inQuad((t - 0.9) / 0.6)).rounded())
        }
        c.moved(Self.helperX(slot), 0) { c in
            c.floor = 0
            Puppet.mini(helper.look, y: y, eyes: eyes, sway: Int((sin(t * 3 + CGFloat(slot)) * 1.2).rounded()), on: &c)
            if helper.phase == .working && t > 0.6 {
                let tap = Int(t * 9 + CGFloat(slot) * 1.7) % 3
                c.part { c in c.rect(-3, 0, 7, 3, Paint.steel); c.rect(-3, 2, 7, 1, Paint.steelLight) }
                if tap < 2 { c.dot(tap == 0 ? -4 : 4, 3, Paint.steelLight) }
            }
            c.floor = PixelCanvas.minY
        }
    }
}
