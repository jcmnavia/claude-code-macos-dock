import CoreGraphics

/// The moves in between, plus work, snacks and moods.
extension Scene {
    func stand(_ c: inout PixelCanvas) {
        var p = calm()
        let glance = noise1((t / 1.6).rounded(.down) * 1.37, seed: 3)
        if glance > 0.35 { p.look.x = 2 } else if glance < -0.35 { p.look.x = -2 }
        Puppet.draw(p, on: &c)
    }

    func walk(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        let step = beat(7, 4)
        p.footLeft = [Cell(1, 0), Cell(0, 1), Cell(-1, 0), Cell(0, 0)][step]
        p.footRight = [Cell(-1, 0), Cell(0, 0), Cell(1, 0), Cell(0, 1)][step]
        p.y = step % 2 == 1 ? 1 : 0
        p.look = Cell(2, 0)
        p.sway = step < 2 ? -1 : 0
        p.left = Cell(step < 2 ? -8 : -11, 5)
        p.right = Cell(step < 2 ? 11 : 8, 5)
        if Puppet.isBlinking(t) { p.eyes = .closed }
        Puppet.draw(p, on: &c)
    }

    /// The little jump that links any two acts: dip, spring up, land soft.
    func hop(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        let f = clamp01(t / Act.hop.length)
        if f < 0.2 {
            p.squash = -1.5
        } else if f < 0.8 {
            let u = (f - 0.2) / 0.6
            p.y = Int((4 * u * (1 - u) * 8).rounded())
            p.squash = 1
            p.flap = u < 0.5 ? -2 : 2
            p.left = Cell(-13, 11); p.right = Cell(13, 11)
            p.eyes = .happy
        } else {
            p.squash = -1
            puff(0, 0, age: (f - 0.8) / 0.2, on: &c)
        }
        Puppet.draw(p, on: &c)
    }

    func hello(_ c: inout PixelCanvas) {
        var p = calm()
        p.eyes = .happy
        p.mouth = .open
        p.right = [Cell(13, 17), Cell(16, 15)][beat(6, 2)]
        p.y = [0, 1, 2, 1][beat(8, 4)]
        p.sway = [1, -1][beat(6, 2)]
        Puppet.draw(p, on: &c)
    }

    /// Dangling from the mouse pointer.
    func carried(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        p.eyes = .wide
        p.mouth = .open
        p.squash = 1
        p.flap = 2
        let kick = beat(9, 2)
        p.footLeft = Cell(kick, -1); p.footRight = Cell(-kick, kick - 1)
        p.left = Cell(-14, 13 + kick); p.right = Cell(14, 14 - kick)
        Puppet.draw(p, on: &c)
    }

    // MARK: Work

    func typing(_ c: inout PixelCanvas) {
        var p = calm()
        p.headphones = extra == .headphones
        p.look = Cell([-1, 0, 1, 0][beat(1.1, 4)], 0)
        // Bursts of typing with pauses, not an even patter.
        let isTyping = wrap(t, 3.2) < 2.5
        let k = isTyping ? beat(11, 4) : 0
        let sips = extra == .coffee && wrap(t, 7) > 5.4
        if sips { p.eyes = .closed }
        Puppet.body(p, on: &c)
        laptop(&c)
        p.left = Cell(-10, k == 1 ? 3 : 1)
        p.right = sips ? Cell(9, 7) : Cell(10, k == 3 ? 3 : 1)
        Puppet.arms(p, on: &c)
        if extra == .coffee { sips ? mug(8, 8, steam: false, on: &c) : mug(17, 0, on: &c) }
        if extra == .headphones { notes(&c) }
    }

    func reading(_ c: inout PixelCanvas) {
        var p = calm()
        p.headphones = extra == .headphones
        let progress = wrap(t, 4)
        p.look = Cell(Int(lerp(-2, 2, wrap(progress, 1.3) / 1.3).rounded()), -1)
        Puppet.body(p, on: &c)
        c.part { c in
            c.rect(-11, 0, 24, 7, Paint.red)
            c.rect(-10, 1, 10, 6, Paint.paper)
            c.rect(2, 1, 10, 6, Paint.paper)
        }
        c.rect(0, 0, 2, 7, Paint.redDark)
        for row in 0..<3 {
            c.rect(-9, 1 + row * 2, 8 - row, 1, Paint.grey)
            c.rect(3, 1 + row * 2, 6 + row, 1, Paint.grey)
        }
        if progress > 3.5 {
            // A page turning over from right to left.
            let x = [9, 5, -4, -9][min(3, Int((progress - 3.5) * 8))]
            c.part { c in for k in 0...4 { c.line(Cell(1, 1 + k), Cell(x, 3 + k), Paint.white) } }
        }
        p.left = Cell(-12, 2); p.right = Cell(12, 2)
        Puppet.arms(p, on: &c)
        if extra == .coffee { mug(18, 0, on: &c) }
        if extra == .headphones { notes(&c) }
    }

    func thinking(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 6)
        let hasIdea = cycle > 4.2
        p.look = hasIdea ? Cell(0, 1) : Cell(1, 1)
        p.mouth = hasIdea ? .open : .flat
        if hasIdea { p.eyes = .wide; p.flap = 2; p.y = cycle < 4.5 ? 2 : 0 }
        p.right = hasIdea ? Cell(13, 18) : Cell(5, 6)
        Puppet.draw(p, on: &c)
        thought(24, 38, on: &c)
        if hasIdea {
            c.part { c in c.ellipse(24.5, 39, 2.6, 2.6, Paint.yellow); c.rect(24, 35, 2, 2, Paint.steel) }
            if beat(6, 2) == 0 { for (x, y) in [(19, 39), (30, 39), (20, 42), (29, 42)] { c.dot(x, y, Paint.amber) } }
        } else {
            for k in 0..<3 { c.rect(18 + k * 5, beat(3, 3) == k ? 39 : 37, 2, 2, Paint.steelDark) }
        }
    }

    func painting(_ c: inout PixelCanvas) {
        var p = calm()
        p.x = -8
        p.headphones = extra == .headphones
        p.look = Cell(2, 0)
        c.part { c in
            c.line(Cell(16, 0), Cell(20, 28), Paint.woodDark); c.line(Cell(30, 0), Cell(26, 28), Paint.woodDark)
            c.rect(12, 8, 22, 2, Paint.wood)
            c.rect(13, 10, 20, 15, Paint.paper)
        }
        // A landscape that fills in stroke by stroke, then starts over.
        let strokes = Int(wrap(t, 16) * 6)
        for k in 0..<min(strokes, 78) {
            let x = 14 + (k * 5) % 18, row = k / 18
            switch row {
            case 0: c.rect(x, 20, 2, 4, Paint.sky)
            case 1: c.rect(x, 11, 2, 4 + (x * 3) % 4, Paint.lime)
            case 2: c.rect(x, 16 + (x % 2), 2, 4, Paint.sky)
            default: if k < 60 { c.ellipse(28, 21, 2.2, 2.2, Paint.yellow) } else { c.dot(x, 12 + k % 3, Paint.pink) }
            }
        }
        Puppet.body(p, on: &c)
        let dab = Cell(17 + swing(1.3, 2), 11 + swing(0.8, 3))
        p.right = dab
        Puppet.arm(p, .left, on: &c)
        c.moved(p.x, 0) { c in
            c.part { c in c.line(Cell(dab.x + 1, dab.y + 2), Cell(dab.x + 4, dab.y + 5), Paint.wood); c.rect(dab.x + 4, dab.y + 5, 2, 2, Paint.party[beat(0.5, 6)]) }
            c.part { c in c.ellipse(-11, 5, 4.4, 3, Paint.wood); c.dot(-13, 6, Paint.red); c.dot(-11, 6, Paint.yellow); c.dot(-9, 5, Paint.blue) }
        }
        Puppet.arm(p, .right, on: &c)
        if extra == .headphones { notes(&c) }
    }

    // MARK: Snacks

    func coffee(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 5)
        if cycle < 2.4 {
            p.right = Cell(12, 9)
            p.look = Cell(1, 0)
            Puppet.draw(p, on: &c)
            mug(14, 7, on: &c)
        } else if cycle < 3.6 {
            p.eyes = .closed
            p.mouth = .none
            p.right = Cell(8, 7)
            p.sway = -1
            Puppet.body(p, on: &c)
            Puppet.arm(p, .left, on: &c)
            mug(-1, cycle < 2.6 ? 6 : 7, steam: false, on: &c)
            Puppet.arm(p, .right, on: &c)
        } else {
            p.eyes = .happy
            p.mouth = .open
            p.flap = [1, 2][beat(5, 2)]
            p.right = Cell(12, 9)
            Puppet.draw(p, on: &c)
            mug(14, 7, on: &c)
        }
    }

    func ramen(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 3)
        let lift = cycle < 1.2 ? 0 : cycle < 1.6 ? 1 : 2
        p.look = Cell(0, lift == 2 ? 0 : -1)
        p.mouth = lift == 2 ? .blow : .smile
        if lift == 2 { p.eyes = .happy }
        Puppet.body(p, on: &c)
        let top = [6, 9, 11][lift]
        for x in [1, 3, 5] { c.line(Cell(x, 5), Cell(x - (lift == 2 ? 1 : 0), top - (lift == 2 ? beat(8, 3) : 0)), Paint.yellow) }
        c.part { c in
            c.ellipse(0.5, 6, 9, 6, Paint.red)
            c.recolor { _, y, _ in y > 6 ? 0 : nil }
            c.rect(-8, 6, 18, 1, Paint.paper)
            c.rect(-3, 0, 8, 1, Paint.redDark)
        }
        c.rect(-5, 3, 2, 1, Paint.paper); c.rect(0, 3, 2, 1, Paint.paper); c.rect(5, 3, 2, 1, Paint.paper)
        c.part { c in c.rect(-6, 7, 3, 2, Paint.white); c.dot(-5, 8, Paint.amber) }
        p.left = Cell(-10, 4)
        p.right = Cell(10, top)
        c.line(Cell(2, top), Cell(11, top + 4), Paint.woodDark)
        c.line(Cell(2, top + 1), Cell(11, top + 6), Paint.woodDark)
        Puppet.arms(p, on: &c)
        steam(-9, 11, on: &c)
    }

    func iceCream(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 12)
        let bites = min(3, Int(cycle / 3))
        let isLicking = wrap(cycle, 1.5) > 0.9
        p.look = Cell(2, 0)
        p.mouth = isLicking ? .open : .smile
        if isLicking { p.eyes = .happy }
        p.right = isLicking ? Cell(9, 5) : Cell(12, 6)
        Puppet.body(p, on: &c)
        Puppet.arm(p, .left, on: &c)
        let x = p.right.x + 2, y = p.right.y + 1
        c.part { c in
            for row in 0..<6 { c.rect(x - row / 2, y + row, 1 + (row / 2) * 2, 1, row % 2 == 0 ? Paint.wood : Paint.amber) }
        }
        let scoops = [Paint.pink, Paint.sky, Paint.coffee]
        for k in 0..<(3 - bites) {
            c.part { c in c.ellipse(CGFloat(x), CGFloat(y + 8 + k * 4), 3.4, 2.8, scoops[k]); c.dot(x - 1, y + 9 + k * 4, Paint.white) }
        }
        if bites == 3 { p.flap = 2 }
        Puppet.arm(p, .right, on: &c)
    }

    // MARK: Moods

    func nap(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        let breath = sin(t * 1.5)
        p.showsFeet = false
        p.y = -1
        p.squash = breath > 0.3 ? -1.5 : breath > -0.3 ? -2 : -2.5
        p.eyes = .closed
        p.mouth = breath > 0 ? .blow : .dot
        p.droop = 3
        p.sway = 1
        p.left = Cell(-11, 2); p.right = Cell(11, 2)
        Puppet.body(p, on: &c)
        c.part { c in
            c.rect(-12, 0, 26, 5, Paint.blue)
            c.rect(-11, 5, 24, 1, Paint.sky)
            for k in 0..<4 { c.rect(-10 + k * 6, 2, 2, 2, Paint.sky) }
        }
        snores(11, 20, on: &c)
    }

    func confetti(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 2)
        let isThrowing = cycle > 0.25 && cycle < 1.4
        p.eyes = .happy
        p.mouth = .open
        p.squash = cycle < 0.25 ? -1.5 : isThrowing ? 0.5 : 0
        p.y = cycle > 0.25 && cycle < 0.7 ? Int((sin((cycle - 0.25) / 0.45 * .pi) * 6).rounded()) : 0
        p.left = isThrowing ? Cell(-13, 18) : Cell(-10, 6)
        p.right = isThrowing ? Cell(13, 18) : Cell(10, 6)
        p.flap = isThrowing ? 2 : 0
        Puppet.draw(p, on: &c)
        for k in 0..<44 {
            var random = Rand(seed: UInt64(k) &* 97 &+ 5)
            let born = 0.25 + random.unit() * 0.2
            for burst in 0..<2 {
                let start = CGFloat(burst) * -2 + born
                let age = cycle - start
                guard age > 0, t >= cycle - start || burst == 0 else { continue }
                let side = random.sign()
                let vx = side * random.range(4...26), vy = random.range(42...78)
                let x = side * 13 + vx * min(age, 1.4) + sin(age * 5 + CGFloat(k)) * 2
                let y = 18 + vy * age - 62 * age * age
                guard y > 0, y < 62, abs(x) < 60 else { continue }
                c.rect(Int(x), Int(y), 2, beat(8, 2, offset: CGFloat(k) * 0.07) + 1, Paint.party[k % 6])
            }
        }
    }

    func flag(_ c: inout PixelCanvas) {
        var p = calm()
        let s = swing(0.8, 2)
        p.mouth = .smile
        p.look = Cell(s > 0 ? 1 : 0, 0)
        p.sway = -s
        p.right = Cell(13 + s, 13)
        Puppet.body(p, on: &c)
        Puppet.arm(p, .left, on: &c)
        let foot = Cell(14 + s, 9), tip = Cell(15 + s * 3, 44)
        c.part { c in c.line(foot, tip, Paint.wood) }
        c.part { c in
            for column in 0..<20 {
                let ripple = Int((sin(t * 7 - CGFloat(column) * 0.55) * min(2.4, CGFloat(column) * 0.3)).rounded())
                for row in 0..<13 {
                    let x = tip.x + 1 + column, y = tip.y - row + ripple
                    c.dot(x, y, (4...8).contains(row) ? Paint.paper : row < 4 ? Paint.teal : Paint.coral)
                }
            }
        }
        Puppet.arm(p, .right, on: &c)
    }

    func umbrella(_ c: inout PixelCanvas) {
        var p = calm()
        p.look = Cell([0, 2, 0, -2][beat(0.5, 4)], 1)
        p.right = Cell(12, 13)
        rain(from: 54, x: -26, width: 56, on: &c) { x in abs(x - 6) < 18 ? 45 - abs(x - 6) / 3 : 0 }
        cloud(-14, 57, Paint.steelLight, on: &c)
        cloud(6, 58, Paint.grey, on: &c)
        Puppet.body(p, on: &c)
        Puppet.arm(p, .left, on: &c)
        c.part { c in c.line(Cell(13, 9), Cell(6, 36), Paint.woodDark) }
        c.part { c in
            c.ellipse(6.5, 35, 17, 10, Paint.red)
            c.recolor { x, y, _ in
                if y < 35 || (y == 35 && (x + 11) % 9 == 0) { return 0 }
                return (x + 60) / 7 % 2 == 0 ? Paint.red : Paint.paper
            }
            c.rect(6, 46, 1, 2, Paint.woodDark)
        }
        for k in 0..<3 where beat(5, 3) == k { c.rect(-22 + k * 20, 0, 3, 1, Paint.skyDark) }
        Puppet.arm(p, .right, on: &c)
    }
}
