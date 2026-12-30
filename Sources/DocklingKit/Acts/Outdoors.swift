import CoreGraphics

/// Rides, play and sport.
extension Scene {
    // MARK: Rides (drawn heading right; the scene is flipped for left)

    func wheel(_ x: Int, _ y: Int, _ r: CGFloat, _ color: Ink, on c: inout PixelCanvas) {
        c.part { c in c.ellipse(CGFloat(x), CGFloat(y), r, r, color) }
        let spoke = [Cell(1, 0), Cell(0, 1), Cell(-1, 0), Cell(0, -1)][beat(14, 4)]
        c.dot(x, y, Paint.steelLight)
        c.dot(x + spoke.x, y + spoke.y, Paint.steelLight)
    }

    func skateboard(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        p.headphones = extra == .headphones
        let cycle = wrap(t, 4.2)
        // Push, push, crouch, ollie, land.
        var air = 0
        var tilt = 0
        if cycle > 2.9 && cycle < 3.6 {
            let u = (cycle - 2.9) / 0.7
            air = Int((4 * u * (1 - u) * 15).rounded())
            tilt = u < 0.45 ? 2 : u < 0.7 ? 0 : -1
        }
        let isCrouching = cycle > 2.6 && cycle <= 2.9
        let isLanding = cycle >= 3.6 && cycle < 3.8
        p.y = 4 + air
        p.squash = isCrouching ? -2 : isLanding ? -1.5 : air > 0 ? 1 : 0
        p.look = Cell(2, 0)
        p.sway = -2
        p.flap = air > 0 ? 2 : 0
        p.mouth = air > 0 ? .open : .smile
        p.eyes = air > 0 ? .happy : Puppet.isBlinking(t) ? .closed : .open
        p.left = air > 0 ? Cell(-14, 16) : Cell(-13, 11 + swing(1, 1))
        p.right = air > 0 ? Cell(14, 16) : Cell(13, 11 - swing(1, 1))
        let push = wrap(cycle, 1.3)
        if cycle < 2.6 && push < 0.45 { p.footLeft = Cell(-3 - Int(push * 10), -4) }
        speedLines(&c)
        c.moved(0, air) { c in
            c.part { c in
                for x in -10...11 { c.dot(x, 3 + (x > 4 ? tilt : x < -4 ? -min(tilt, 0) : 0), Paint.teal) }
                c.dot(-11, 4, Paint.teal); c.dot(12, 4 + tilt, Paint.teal)
            }
            c.part { c in c.rect(-8, 0, 2, 2, Paint.coral); c.rect(7, max(0, tilt), 2, 2, Paint.coral) }
        }
        Puppet.draw(p, on: &c)
        if extra == .headphones { notes(&c) }
        if isLanding { puff(0, 0, age: (cycle - 3.6) / 0.2, on: &c) }
    }

    func scooter(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        p.headphones = extra == .headphones
        let push = wrap(t, 1.6)
        p.x = -4
        p.y = 4
        p.look = Cell(2, 0)
        p.sway = -2
        p.mouth = .smile
        if Puppet.isBlinking(t) { p.eyes = .closed }
        if push < 0.6 { p.footLeft = Cell(-2 - Int(push * 9), push < 0.45 ? -4 : -2); p.squash = -0.5 }
        speedLines(&c)
        c.part { c in c.rect(-12, 3, 26, 1, Paint.red); c.line(Cell(14, 3), Cell(11, 19), Paint.red, thick: 1) }
        wheel(-11, 2, 2.4, Paint.steelDark, on: &c)
        wheel(15, 2, 2.4, Paint.steelDark, on: &c)
        Puppet.body(p, on: &c)
        c.part { c in c.rect(8, 19, 6, 1, Paint.steelDark) }
        if beat(3, 2) == 0 { c.dot(15, 19, Paint.yellow) }
        p.left = Cell(-1, 11); p.right = Cell(12, 14)
        Puppet.arm(p, .right, on: &c)
        if extra == .headphones { notes(&c) }
    }

    func plane(_ c: inout PixelCanvas) {
        if extra == .bubbles { bubbleTrail(&c) }
        let bob = swing(0.7, 1.4)
        c.moved(0, bob) { c in
            var p = PuppetPose()
            p.showsFeet = false
            p.goggles = true
            p.x = -3; p.y = 6
            p.look = Cell(2, 0)
            p.sway = -3
            p.mouth = wrap(t, 5) > 3.5 ? .open : .smile
            c.part { c in c.line(Cell(-18, 8), Cell(-23, 17), Paint.red, thick: 3) }
            Puppet.body(p, on: &c)
            // A scarf streaming back.
            c.part { c in
                for k in 0..<13 { c.rect(-12 - k, 14 + Int((sin(t * 11 - CGFloat(k) * 0.6) * min(2, CGFloat(k) * 0.3)).rounded()), 1, 2, Paint.yellow) }
            }
            c.part { c in
                c.ellipse(0, 6, 21, 6.4, Paint.red)
                c.recolor { x, y, _ in y < 4 ? Paint.redDark : (y == 6 && x < 12) ? Paint.paper : nil }
                c.rect(17, 3, 4, 7, Paint.steel)
            }
            c.part { c in c.rect(-10, 4, 18, 3, Paint.paper); c.rect(-10, 4, 18, 1, Paint.steelLight) }
            let blade = beat(18, 3)
            c.part { c in c.rect(22, [-1, 2, 5][blade], 1, [15, 9, 3][blade], Paint.wood) }
            c.rect(22, 6, 2, 1, Paint.yellow)
        }
        for k in 0..<2 {
            let gone = Int(wrap(t * 0.9 + CGFloat(k) * 0.5, 1) * 26)
            c.rect(-30 - gone, 5 + k * 6, 6, 1, Paint.grey)
        }
    }

    func balloon(_ c: inout PixelCanvas) {
        if extra == .bubbles { bubbleTrail(&c) }
        let bob = swing(0.3, 1.3)
        c.moved(0, bob + 1) { c in
            c.line(Cell(-9, 8), Cell(-13, 42), Paint.woodDark)
            c.line(Cell(10, 8), Cell(14, 42), Paint.woodDark)
            c.part { c in
                c.ellipse(0.5, 49, 19, 11, Paint.coral)
                c.recolor { x, y, _ in
                    let band = abs(x) / 5
                    if y < 40 { return Paint.redDark }
                    return band % 2 == 0 ? Paint.coral : Paint.paper
                }
            }
            c.rect(-6, 56, 4, 1, Paint.white)
            if wrap(t, 2.4) < 0.7 {
                c.part(outline: Paint.amber) { c in c.rect(0, 35, 2, 2 + beat(12, 2), Paint.yellow) }
            }
            var p = calm()
            p.showsFeet = false
            p.y = 3
            p.squash = min(p.squash, 0) - 0.5
            p.look = Cell([2, 0, -2, 0][beat(0.4, 4)], 0)
            p.mouth = .smile
            Puppet.body(p, on: &c)
            c.part { c in
                c.rect(-10, 0, 22, 8, Paint.wood)
                c.recolor { x, y, _ in y == 7 ? Paint.woodDark : (x + y * 2 + 40) % 4 == 0 ? Paint.woodDark : nil }
            }
            p.left = Cell(-9, 5)
            p.right = wrap(t, 6) > 3.6 ? [Cell(14, 14), Cell(16, 12)][beat(5, 2)] : Cell(9, 5)
            c.part { c in c.rect(-10, 8, 2, 2, Puppet.limb(c)) }
            if wrap(t, 6) > 3.6 { Puppet.arm(p, .right, on: &c) } else { c.part { c in c.rect(10, 8, 2, 2, Puppet.limb(c)) } }
        }
    }

    func rocket(_ c: inout PixelCanvas) {
        if extra == .bubbles { bubbleTrail(&c) }
        let shake = beat(14, 2)
        for k in 0..<4 {
            let life = wrap(t * 2 + CGFloat(k) * 0.25, 1)
            c.ellipse(-30 - life * 26, 7 + CGFloat((k * 5) % 5) - 2, 3.2 * (1 - life * 0.7), 2.6 * (1 - life * 0.7), Paint.steelLight)
        }
        c.moved(0, shake) { c in
            let flame = 5 + beat(16, 3) * 3
            c.part(outline: Paint.red) { c in
                c.ellipse(-20, 7, CGFloat(flame) + 3, 3.4, Paint.amber)
                c.ellipse(-19, 7, CGFloat(flame), 1.8, Paint.yellow)
            }
            var p = PuppetPose()
            p.showsFeet = false
            p.y = 11
            p.look = Cell(2, 0)
            p.sway = -4
            p.eyes = wrap(t, 4) < 2.4 ? .happy : .open
            p.mouth = .open
            p.left = Cell(-13, 14 + shake); p.right = Cell(14, 15 - shake)
            Puppet.body(p, on: &c)
            c.part { c in c.line(Cell(-17, 9), Cell(-22, 15), Paint.red, thick: 3); c.line(Cell(-17, 3), Cell(-22, -1), Paint.red, thick: 3) }
            c.part { c in
                c.ellipse(1, 7, 21, 6.2, Paint.paper)
                c.recolor { x, y, _ in x > 13 ? Paint.red : x < -14 ? Paint.steel : y < 4 ? Paint.steelLight : nil }
            }
            for x in [-6, 2] { c.part { c in c.ellipse(CGFloat(x), 7, 1.6, 1.6, Paint.sky) } }
            Puppet.arms(p, on: &c)
        }
    }

    // MARK: Play

    func bubbles(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 3)
        let isBlowing = cycle > 0.5 && cycle < 1.7
        p.look = Cell(2, 0)
        p.mouth = isBlowing ? .blow : .smile
        p.squash = isBlowing ? -0.5 : cycle <= 0.5 ? 0.5 : p.squash
        p.right = Cell(11, 8)
        Puppet.body(p, on: &c)
        Puppet.arm(p, .left, on: &c)
        c.part { c in c.rect(13, 9, 1, 4, Paint.pink) }
        c.part(outline: nil) { c in for (x, y) in [(12, 13), (12, 14), (15, 13), (15, 14), (13, 15), (14, 15), (13, 12), (14, 12)] { c.dot(x, y, Paint.pink) } }
        if isBlowing { let r = 1 + (cycle - 0.5) * 2; bubble(16 + r, 14, r, on: &c) }
        for k in 0..<7 {
            let life = wrap(t / 5 + CGFloat(k) / 7, 1)
            guard t > life * 5 else { continue }
            let r = 1.4 + CGFloat((k * 5) % 4) * 0.8
            let x = 18 + sin(life * 6 + CGFloat(k) * 2) * 5 + life * CGFloat(6 + (k * 7) % 22)
            let y = 15 + life * 42
            if life > 0.95 {
                for (dx, dy) in [(-3, 0), (3, 0), (0, 3), (0, -3)] { c.dot(Int(x) + dx, Int(y) + dy, Paint.skyDark) }
            } else { bubble(x, y, r, on: &c) }
        }
        Puppet.arm(p, .right, on: &c)
    }

    func guitar(_ c: inout PixelCanvas) {
        var p = calm()
        let s = swing(0.9, 1)
        p.x = s
        p.eyes = wrap(t, 5) > 2 ? .happy : p.eyes
        p.mouth = wrap(t, 5) > 3.5 ? .open : .smile
        p.sway = -s * 2
        p.footRight = Cell(0, beat(3.6, 2))
        Puppet.body(p, on: &c)
        c.moved(p.x, 0) { c in
            c.part { c in c.line(Cell(3, 5), Cell(20, 14), Paint.woodDark, thick: 2); c.rect(20, 14, 4, 4, Paint.wood) }
            c.part { c in c.ellipse(-4, 3.5, 5.4, 4.2, Paint.amber); c.ellipse(2, 5.5, 3.8, 3.4, Paint.amber) }
            c.ellipse(-0.5, 4.5, 1.6, 1.6, Paint.woodDark)
            c.line(Cell(-6, 2), Cell(20, 16), Paint.paper)
        }
        p.left = Cell(-5, 3 + [0, 2, 3, 1][beat(7.2, 4)])
        p.right = Cell(12 + beat(0.9, 3) * 2, 9 + beat(0.9, 3))
        Puppet.arms(p, on: &c)
        notes(&c)
    }

    func headphones(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        let k = beat(4.4, 8)
        p.headphones = true
        p.eyes = .happy
        p.mouth = k < 4 ? .smile : .open
        p.x = [0, 2, 3, 2, 0, -2, -3, -2][k]
        p.squash = k % 2 == 0 ? -1 : 0.5
        p.sway = -p.x
        p.left = k < 4 ? Cell(-12, 5) : Cell(-13, 17 + k % 2)
        p.right = k < 4 ? Cell(12, 17 + k % 2) : Cell(12, 5)
        p.footLeft = Cell(0, k >= 5 && k <= 6 ? 2 : 0)
        p.footRight = Cell(0, k >= 1 && k <= 2 ? 2 : 0)
        Puppet.draw(p, on: &c)
        notes(&c)
    }

    func juggling(_ c: inout PixelCanvas) {
        var p = calm()
        let period: CGFloat = 1.5
        p.look = Cell(swing(1 / 0.75, 1), 1)
        p.mouth = .smile
        let lift = beat(4, 2)
        p.left = Cell(-13, 9 + lift); p.right = Cell(13, 10 - lift)
        Puppet.draw(p, on: &c)
        for k in 0..<3 {
            let u = wrap(t / period + CGFloat(k) / 3, 1)
            // Over the top in one direction, then a quick pass back underneath the arc.
            let forward = u < 0.5
            let v = forward ? u * 2 : (u - 0.5) * 2
            let x = forward ? lerp(-13, 15, v) : lerp(15, -13, v)
            let y = 13 + 4 * v * (1 - v) * (forward ? 36 : 25)
            c.part { c in c.ellipse(x.rounded(), y.rounded(), 2.4, 2.4, [Paint.red, Paint.yellow, Paint.teal][k]) }
            c.dot(Int(x.rounded()) - 1, Int(y.rounded()) + 1, Paint.white)
        }
    }

    func kite(_ c: inout PixelCanvas) {
        var p = calm()
        p.x = -14
        let kx = 30 + sin(t * 0.9) * 8 + sin(t * 2.3) * 2, ky = 47 + sin(t * 1.4) * 5
        p.look = Cell(2, 1)
        p.mouth = .smile
        p.sway = -2 + swing(1.2, 1)
        p.right = Cell(12, 14 + swing(0.8, 1))
        Puppet.draw(p, on: &c)
        let hand = CGPoint(x: -1, y: CGFloat(p.right.y + 1)), end = CGPoint(x: kx, y: ky)
        var last = hand
        for k in 1...16 {
            let u = CGFloat(k) / 16
            var q = lerp(hand, end, u)
            q.y -= sin(u * .pi) * 6
            c.line(Cell(Int(last.x), Int(last.y)), Cell(Int(q.x), Int(q.y)), Paint.steelDark)
            last = q
        }
        for k in 0..<12 {
            let x = Int(kx - 2 - CGFloat(k) * 0.9 + sin(t * 6 - CGFloat(k) * 0.7) * 1.8), y = Int(ky) - 7 - k
            c.rect(x, y, k % 4 == 0 ? 3 : 1, 1, k % 4 == 0 ? Paint.yellow : Paint.steelDark)
        }
        c.part { c in
            for row in -7...7 {
                let half = row >= 0 ? (7 - row) * 6 / 7 : (7 + row) * 6 / 7
                for x in -half...half { c.dot(Int(kx) + x, Int(ky) + row, (x < 0) == (row < 0) ? Paint.coral : Paint.yellow) }
            }
        }
    }

    func fishing(_ c: inout PixelCanvas) {
        var p = calm()
        let cycle = wrap(t, 8)
        let bites = cycle > 5 && cycle < 6
        let caught = cycle >= 6
        p.x = -8
        p.y = -1
        p.footLeft = Cell(0, -2); p.footRight = Cell(0, -2)
        p.look = caught ? Cell(2, 1) : Cell(2, bites ? 0 : -1)
        p.eyes = bites ? .wide : caught ? .happy : p.eyes
        p.mouth = bites ? .open : caught ? .open : .dot
        p.right = caught ? Cell(12, 14) : Cell(12, 8)
        if bites { p.x += beat(12, 2) }
        Puppet.body(p, on: &c)
        Puppet.arm(p, .left, on: &c)
        let tip = caught ? Cell(18, 38) : bites ? Cell(24, 18 + beat(12, 2)) : Cell(24, 24)
        c.part { c in c.line(Cell(p.x + 13, p.right.y), tip, Paint.wood) }
        if caught {
            let sway = swing(1.6, 2)
            c.line(tip, Cell(20 + sway, 27), Paint.steelDark)
            c.moved(20 + sway, 20) { c in
                let flip = beat(9, 2)
                c.part { c in
                    c.ellipse(0, 3, 3, 4.6, Paint.teal)
                    c.line(Cell(0, -2), Cell(-3 + flip, -4), Paint.teal, thick: 2)
                    c.line(Cell(0, -2), Cell(3 - flip, -4), Paint.teal, thick: 2)
                }
                c.dot(-1, 5, Paint.ink); c.rect(0, 1, 2, 2, Paint.sky)
            }
        } else {
            let float = bites ? -4 - beat(12, 2) : -2 + swing(0.7, 1)
            c.line(tip, Cell(24, float + 3), Paint.steelDark)
            c.part { c in c.rect(23, float, 3, 2, Paint.white); c.rect(23, float + 2, 3, 1, Paint.red) }
        }
        Puppet.arm(p, .right, on: &c)
    }

    // MARK: Sport

    func dumbbells(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        // Holds on the effort peak and between lifts give the rhythm.
        let cycle = wrap(t, 4)
        let height: Int
        switch cycle {
        case ..<0.9: height = 3; p.squash = -0.5
        case ..<1.1: height = 6; p.squash = -1.5; p.eyes = .closed
        case ..<1.9: height = 16; p.eyes = .closed; p.mouth = .flat; p.x = beat(12, 2)
        case ..<2.05: height = 24; p.squash = -1
        case ..<3.4: height = 33; p.eyes = .happy; p.mouth = .open; p.squash = 0.5
        default: height = 14; p.squash = -1
        }
        if cycle >= 0.9 && cycle < 1.9 { p.droop = 1 }
        Puppet.body(p, on: &c)
        let handY = min(height, 30)
        p.left = Cell(-13, handY); p.right = Cell(13, handY)
        c.moved(p.x, 0) { c in
            c.part { c in c.rect(-22, handY, 46, 2, Paint.steel) }
            for x in [-24, 21] {
                c.part { c in c.rect(x, handY - 4, 4, 10, Paint.steelDark) }
                c.part { c in c.rect(x + (x < 0 ? -3 : 4), handY - 2, 3, 6, Paint.red) }
            }
        }
        Puppet.arms(p, on: &c)
        if cycle >= 1.1 && cycle < 1.9 {
            let drip = beat(8, 5)
            c.rect(12, 22 - drip, 1, 2, Paint.skyDark); c.rect(-12, 20 - drip, 1, 2, Paint.skyDark)
        }
    }

    func jumpRope(_ c: inout PixelCanvas) {
        var p = PuppetPose()
        let phase = wrap(t * 1.7, 1)
        // The rope is under the feet at phase 0.
        let near = min(phase, 1 - phase)
        p.y = near < 0.2 ? Int(((1 - near / 0.2 * near / 0.2) * 6).rounded()) : 0
        p.squash = near < 0.2 ? 0.5 : near < 0.3 ? -1 : 0
        p.flap = phase < 0.2 ? 2 : phase > 0.8 ? -1 : 0
        p.eyes = wrap(t, 6) > 3 ? .happy : .open
        p.mouth = .smile
        let angle = phase * 2 * .pi
        let drop = -cos(angle)
        let isBehind = phase < 0.5
        func rope(_ c: inout PixelCanvas) {
            var last = Cell(-15, 9)
            for k in 1...18 {
                let u = CGFloat(k) / 18
                let bulge = sin(u * .pi).squareRoot()
                let reach = drop < 0 ? 9 : 31
                let q = Cell(Int(lerp(-15, 16, u).rounded()) + Int((sin(u * 2 * .pi) * -3).rounded()), 9 + Int((drop * CGFloat(reach) * bulge).rounded()))
                c.line(last, q, Paint.coral)
                last = q
            }
        }
        if isBehind { rope(&c) }
        Puppet.body(p, on: &c)
        p.left = Cell(-14, 8 - p.y); p.right = Cell(14, 8 - p.y)
        Puppet.arms(p, on: &c)
        if !isBehind { rope(&c) }
    }
}
