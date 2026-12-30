import CoreGraphics

/// Props used by more than one act.
extension Scene {
    func laptop(_ c: inout PixelCanvas) {
        c.part { c in
            c.rect(-6, 1, 14, 7, Paint.steel)
            c.rect(-6, 7, 14, 1, Paint.steelLight)
            c.rect(0, 3, 2, 2, Paint.sky)
            c.rect(-9, 0, 20, 1, Paint.steelDark)
        }
    }

    /// A mug whose bottom-left cell is at `x`, `y`.
    func mug(_ x: Int, _ y: Int, steam: Bool = true, on c: inout PixelCanvas) {
        c.part { c in
            c.rect(x, y, 5, 6, Paint.paper)
            c.rect(x, y + 5, 5, 1, Paint.coffee)
            c.rect(x + 6, y + 2, 1, 3, Paint.paper)
            c.dot(x + 5, y + 1, Paint.paper); c.dot(x + 5, y + 5, Paint.paper)
            c.rect(x + 1, y + 2, 2, 2, Paint.teal)
        }
        if steam { self.steam(x + 1, y + 8, on: &c) }
    }

    func steam(_ x: Int, _ y: Int, on c: inout PixelCanvas) {
        let k = beat(4, 6)
        for column in 0..<2 {
            for step in 0..<3 {
                let rise = (step * 2 + k + column * 3) % 6
                let bend = (rise / 2 + column) % 2
                c.dot(x + column * 3 + bend, y + rise, Paint.grey)
            }
        }
    }

    static let noteShape = ["..ii", "..i.i", "..i..", "iii..", "iii.."]

    /// Music notes drifting up on both sides.
    func notes(_ c: inout PixelCanvas) {
        for k in 0..<3 {
            let life = wrap(t * 0.55 + CGFloat(k) / 3, 1)
            let side = k % 2 == 0 ? 1 : -1
            let x = side * (15 + Int(life * 5)) + Int((sin(life * 9) * 1.6).rounded())
            c.sprite(Self.noteShape, x: x - 2, top: 18 + Int(life * 22), key: ["i": [Paint.blue, Paint.pink, Paint.teal][k]])
        }
    }

    func bubble(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, on c: inout PixelCanvas) {
        let cx = x.rounded(), cy = y.rounded()
        if r < 1.6 {
            c.part(outline: Paint.skyDark) { c in c.rect(Int(cx), Int(cy), 2, 2, Paint.sky) }
            return
        }
        c.part(outline: Paint.skyDark) { c in c.ellipse(cx, cy, r, r, Paint.sky) }
        c.dot(Int(cx) - 1, Int(cy) + 1, Paint.white)
    }

    /// Bubbles streaming away behind a flying machine.
    func bubbleTrail(_ c: inout PixelCanvas) {
        for k in 0..<5 {
            let life = wrap(t * 0.5 + CGFloat(k) * 0.2, 1)
            bubble(-16 - life * 40, 22 + sin(life * 7 + CGFloat(k)) * 4 + life * 10, 1.5 + CGFloat(k % 3) * 0.8, on: &c)
        }
    }

    func cloud(_ x: Int, _ y: Int, _ color: Ink, on c: inout PixelCanvas) {
        c.part { c in
            c.ellipse(CGFloat(x), CGFloat(y), 6, 4, color)
            c.ellipse(CGFloat(x + 8), CGFloat(y + 1), 7, 5, color)
            c.ellipse(CGFloat(x + 16), CGFloat(y), 6, 4, color)
            c.rect(x - 4, y - 4, 24, 3, color)
        }
    }

    func rain(from top: Int, x: Int, width: Int, on c: inout PixelCanvas, falls: (Int) -> Int = { _ in 0 }) {
        for k in 0..<(width / 3) {
            let column = x + k * 3 + (k * 7) % 2
            let bottom = falls(column)
            let span = max(top - bottom, 1)
            let y = top - (Int(t * 34) + k * 11) % span
            if y - 1 >= bottom { c.rect(column, y - 1, 1, 2, Paint.skyDark) }
        }
    }

    /// The letter Z drifting up while asleep.
    func snores(_ x: Int, _ y: Int, on c: inout PixelCanvas) {
        for k in 0..<3 {
            let life = wrap(t * 0.3 + CGFloat(k) / 3, 1)
            let small = life < 0.4
            let rows = small ? ["zzz", ".z.", "zzz"] : ["zzzz", "..z.", ".z..", "zzzz"]
            c.sprite(rows, x: x + Int(life * 9) + Int((sin(life * 8) * 1.3).rounded()), top: y + Int(life * 18), key: ["z": Paint.steel])
        }
    }

    /// Short dashes that say "moving fast".
    func speedLines(_ c: inout PixelCanvas, x: Int = -22) {
        for k in 0..<3 {
            let gone = beat(10, 8, offset: CGFloat(k) * 0.31)
            c.rect(x - gone, 4 + k * 6, 5 - gone / 2, 1, Paint.grey)
        }
    }

    func puff(_ x: Int, _ y: Int, age: CGFloat, on c: inout PixelCanvas) {
        guard age >= 0, age < 1 else { return }
        for side in [-1, 1] {
            c.ellipse(CGFloat(x) + CGFloat(side) * (6 + age * 7) + 0.5, CGFloat(y) + 1 + age * 2, 2.2 * (1 - age), 1.8 * (1 - age), Paint.steelLight)
        }
    }

    /// A white thought bubble with two small ones leading to it. Returns nothing; draw its contents after.
    func thought(_ x: Int, _ y: Int, on c: inout PixelCanvas) {
        c.part { c in c.ellipse(CGFloat(x), CGFloat(y), 10, 6.4, Paint.white) }
        c.part { c in c.rect(x - 9, y - 9, 3, 2, Paint.white) }
        c.part { c in c.rect(x - 12, y - 13, 1, 1, Paint.white) }
    }
}
