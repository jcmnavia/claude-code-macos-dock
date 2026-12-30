import CoreGraphics
import Foundation

/// An opaque colour as 0xAARRGGBB. Zero is an empty cell.
public typealias Ink = UInt32

@inlinable public func ink(_ rgb: UInt32) -> Ink { 0xFF00_0000 | rgb }

/// A position on the art grid.
public struct Cell: Sendable, Hashable {
    public var x: Int
    public var y: Int
    public init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
    public static func + (a: Cell, b: Cell) -> Cell { Cell(a.x + b.x, a.y + b.y) }
}

/// A small grid of coloured cells that scenes are drawn on. One cell becomes a square block of screen pixels.
///
/// The origin is on the ground under the mascot, x to the right and y up. Row 0 is the first row above the
/// ground; rows below zero hang in front of the Dock. Figures are symmetric around x = 0.5.
public struct PixelCanvas: Sendable, Equatable {
    public static let width = 144
    public static let height = 72
    public static let originX = 72
    public static let originY = 8

    public static let minX = -originX, maxX = width - originX - 1
    public static let minY = -originY, maxY = height - originY - 1

    public private(set) var cells = [Ink](repeating: 0, count: PixelCanvas.width * PixelCanvas.height)
    /// Moves everything drawn from now on.
    public var shift = Cell(0, 0)
    /// Cells below this row are not drawn. Lets things rise out of the ground.
    public var floor = PixelCanvas.minY
    /// Who is on stage, and a counter that keeps small things like flames and wings moving.
    public var mascot = Mascot.tully
    public var custom: CustomMascot?
    public var tick = 0

    // The touched area, so outlines and stamps only visit cells that matter.
    private var loX = Int.max, hiX = Int.min, loY = Int.max, hiY = Int.min

    public init() {}

    public static func == (a: PixelCanvas, b: PixelCanvas) -> Bool { a.cells == b.cells }

    private static func index(_ x: Int, _ y: Int) -> Int? {
        guard x >= minX, x <= maxX, y >= minY, y <= maxY else { return nil }
        return (maxY - y) * width + x + originX
    }

    /// The colour at an absolute position, ignoring `shift`.
    public func at(_ x: Int, _ y: Int) -> Ink { Self.index(x, y).map { cells[$0] } ?? 0 }

    private mutating func put(_ x: Int, _ y: Int, _ color: Ink) {
        guard y >= floor, let i = Self.index(x, y) else { return }
        cells[i] = color
        loX = min(loX, x); hiX = max(hiX, x); loY = min(loY, y); hiY = max(hiY, y)
    }

    // MARK: Shapes

    public mutating func dot(_ x: Int, _ y: Int, _ color: Ink) { put(x + shift.x, y + shift.y, color) }

    /// `x`, `y` is the bottom-left cell.
    public mutating func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Ink) {
        guard w > 0, h > 0 else { return }
        for j in 0..<h { for i in 0..<w { dot(x + i, y + j, color) } }
    }

    /// With `recolor`, only changes cells that are already filled.
    public mutating func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Ink, recolor: Bool = false) {
        guard rx > 0, ry > 0 else { return }
        for y in Int((cy - ry).rounded(.down))...Int((cy + ry).rounded(.up)) {
            for x in Int((cx - rx).rounded(.down))...Int((cx + rx).rounded(.up)) {
                let u = (CGFloat(x) - cx) / rx, v = (CGFloat(y) - cy) / ry
                guard u * u + v * v <= 1 else { continue }
                if recolor && at(x + shift.x, y + shift.y) == 0 { continue }
                dot(x, y, color)
            }
        }
    }

    public mutating func line(_ a: Cell, _ b: Cell, _ color: Ink, thick: Int = 1) {
        let n = max(abs(b.x - a.x), abs(b.y - a.y), 1)
        for k in 0...n {
            let f = CGFloat(k) / CGFloat(n)
            let x = Int(lerp(CGFloat(a.x), CGFloat(b.x), f).rounded()), y = Int(lerp(CGFloat(a.y), CGFloat(b.y), f).rounded())
            rect(x, y, thick, thick, color)
        }
    }

    /// Draws rows of characters, first row on top. Characters missing from `key` are left empty.
    public mutating func sprite(_ rows: [String], x: Int, top: Int, key: [Character: Ink]) {
        for (j, row) in rows.enumerated() {
            for (i, character) in row.enumerated() {
                if let color = key[character] { dot(x + i, top - j, color) }
            }
        }
    }

    /// Changes every filled cell for which `color` returns something. Positions are relative to `shift`.
    public mutating func recolor(_ color: (Int, Int, Ink) -> Ink?) {
        guard loX <= hiX else { return }
        for y in loY...hiY {
            for x in loX...hiX {
                guard let i = Self.index(x, y), cells[i] != 0 else { continue }
                if let new = color(x - shift.x, y - shift.y, cells[i]) { cells[i] = new }
            }
        }
    }

    /// Surrounds everything drawn so far with a one-cell border.
    public mutating func outline(_ color: Ink) {
        guard loX <= hiX else { return }
        var border: [(Int, Int)] = []
        for y in (loY - 1)...(hiY + 1) {
            for x in (loX - 1)...(hiX + 1) where at(x, y) == 0 {
                if at(x - 1, y) != 0 || at(x + 1, y) != 0 || at(x, y - 1) != 0 || at(x, y + 1) != 0 { border.append((x, y)) }
            }
        }
        for (x, y) in border { put(x, y, color) }
    }

    // MARK: Pairs (drawn on the left and mirrored on the right)

    public mutating func rect2(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Ink) {
        rect(x, y, w, h, color); rect(2 - x - w, y, w, h, color)
    }

    public mutating func ellipse2(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Ink, recolor: Bool = false) {
        ellipse(cx, cy, rx, ry, color, recolor: recolor); ellipse(1 - cx, cy, rx, ry, color, recolor: recolor)
    }

    public mutating func line2(_ a: Cell, _ b: Cell, _ color: Ink, thick: Int = 1) {
        line(a, b, color, thick: thick); line(Cell(2 - a.x - thick, a.y), Cell(2 - b.x - thick, b.y), color, thick: thick)
    }

    // MARK: Layers

    /// Draws a part on its own, outlines it, and puts it on top.
    public mutating func part(outline color: Ink? = Paint.ink, _ draw: (inout PixelCanvas) -> Void) {
        var layer = PixelCanvas()
        layer.shift = shift
        layer.floor = floor
        layer.mascot = mascot
        layer.custom = custom
        layer.tick = tick
        draw(&layer)
        if let color { layer.outline(color) }
        stamp(layer)
    }

    public mutating func stamp(_ other: PixelCanvas) {
        guard other.loX <= other.hiX else { return }
        for y in other.loY...other.hiY {
            for x in other.loX...other.hiX {
                let color = other.at(x, y)
                if color != 0 { put(x, y, color) }
            }
        }
    }

    /// Runs `draw` with everything moved by `dx`, `dy`.
    public mutating func moved(_ dx: Int, _ dy: Int, _ draw: (inout PixelCanvas) -> Void) {
        let before = shift
        shift = shift + Cell(dx, dy)
        draw(&self)
        shift = before
    }

    /// Flipped left to right around the mascot's middle.
    public func mirrored() -> PixelCanvas {
        var out = PixelCanvas()
        guard loX <= hiX else { return out }
        for y in loY...hiY { for x in loX...hiX { let c = at(x, y); if c != 0 { out.put(1 - x, y, c) } } }
        return out
    }

    /// The area that has been drawn on, or nil when empty. `maxX` and `maxY` are inclusive.
    public var inkBounds: (minX: Int, minY: Int, maxX: Int, maxY: Int)? {
        loX <= hiX ? (loX, loY, hiX, hiY) : nil
    }

    // MARK: Output

    /// One image pixel per cell. Show it scaled up with nearest-neighbour filtering.
    public func makeImage() -> CGImage? {
        let data = cells.withUnsafeBufferPointer { Data(buffer: $0) }
        guard let provider = CGDataProvider(data: data as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let info = CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)
        return CGImage(
            width: Self.width, height: Self.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: Self.width * 4,
            space: space, bitmapInfo: info, provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}

/// Colours shared by Tully and the props.
public enum Paint {
    public static let ink = DocklingKit.ink(0x2B2130)
    public static let white = DocklingKit.ink(0xFFFFFF)
    public static let paper = DocklingKit.ink(0xF7F7FB)
    public static let grey = DocklingKit.ink(0xAAB4C4)
    public static let steel = DocklingKit.ink(0x8794A8)
    public static let steelLight = DocklingKit.ink(0xB9C4D4)
    public static let steelDark = DocklingKit.ink(0x5F6B80)
    public static let screen = DocklingKit.ink(0x232B3B)
    public static let red = DocklingKit.ink(0xE8504F)
    public static let redDark = DocklingKit.ink(0xB9343F)
    public static let coral = DocklingKit.ink(0xFF7E67)
    public static let pink = DocklingKit.ink(0xFF8FB8)
    public static let yellow = DocklingKit.ink(0xFFD24A)
    public static let amber = DocklingKit.ink(0xF2A033)
    public static let teal = DocklingKit.ink(0x2FB7B0)
    public static let blue = DocklingKit.ink(0x4B8FE2)
    public static let sky = DocklingKit.ink(0xCFEEFF)
    public static let skyDark = DocklingKit.ink(0x5AA9D6)
    public static let lime = DocklingKit.ink(0x7BE07B)
    public static let leaf = DocklingKit.ink(0x6FCF6A)
    public static let leafDark = DocklingKit.ink(0x3F9E58)
    public static let violetDark = DocklingKit.ink(0x8F5FC7)
    public static let wood = DocklingKit.ink(0xC98A4B)
    public static let woodDark = DocklingKit.ink(0x94602F)
    public static let coffee = DocklingKit.ink(0x7A4A2B)

    public static let party = [red, yellow, teal, blue, pink, lime]
}
