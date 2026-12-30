import CoreGraphics
import CoreText
import DocklingKit
import Foundation

/// A grid of small pictures written out as one PNG, for looking at many poses or frames at once.
struct Sheet {
    struct Style {
        var background: RGBA
        var ground: RGBA
        var label: RGBA

        static let light = Style(background: RGBA(hex: 0xE9EEF3), ground: RGBA(hex: 0xC3CCD6), label: RGBA(hex: 0x51606F))
        static let dark = Style(background: RGBA(hex: 0x1D2530), ground: RGBA(hex: 0x38424F), label: RGBA(hex: 0x9FB0C2))
    }

    let columns: Int
    let cell: PixelSize
    /// Pixels per world unit inside a cell.
    let scale: CGFloat
    /// Height of the ground line above the bottom of a cell, in pixels.
    let groundPixels: CGFloat
    let style: Style
    private(set) var cells: [(label: String, focusX: CGFloat, draw: (CGContext) -> Void)] = []

    init(columns: Int, cell: PixelSize, scale: CGFloat, groundPixels: CGFloat = 26, style: Style = .light) {
        self.columns = columns
        self.cell = cell
        self.scale = scale
        self.groundPixels = groundPixels
        self.style = style
    }

    /// Adds a cell. `draw` runs in world units with the ground at y = 0, centred horizontally on `focusX`.
    mutating func add(_ label: String, focusX: CGFloat = 0, draw: @escaping (CGContext) -> Void) {
        cells.append((label, focusX, draw))
    }

    func render() -> Bitmap {
        let rows = max(1, (cells.count + columns - 1) / columns)
        let gap = 2
        let bitmap = Bitmap(size: PixelSize(
            width: columns * (cell.width + gap) + gap, height: rows * (cell.height + gap) + gap))
        let ctx = bitmap.context
        ctx.setFillColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: bitmap.size.width, height: bitmap.size.height))

        for (index, entry) in cells.enumerated() {
            let column = index % columns, row = index / columns
            let origin = CGPoint(
                x: gap + column * (cell.width + gap),
                y: bitmap.size.height - (row + 1) * (cell.height + gap))
            let frame = CGRect(x: origin.x, y: origin.y, width: CGFloat(cell.width), height: CGFloat(cell.height))

            ctx.saveGState()
            ctx.clip(to: frame)
            ctx.fill(CGPath(rect: frame, transform: nil), style.background)
            // The strip below the ground line stands in for the Dock.
            ctx.fill(CGPath(rect: CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: groundPixels), transform: nil), style.ground)

            ctx.saveGState()
            ctx.translateBy(x: frame.midX - entry.focusX * scale, y: frame.minY + groundPixels)
            ctx.scaleBy(x: scale, y: scale)
            entry.draw(ctx)
            ctx.restoreGState()

            drawLabel(entry.label, at: CGPoint(x: frame.minX + 5, y: frame.maxY - 13), in: ctx)
            ctx.restoreGState()
        }
        return bitmap
    }

    private func drawLabel(_ text: String, at point: CGPoint, in ctx: CGContext) {
        let font = CTFontCreateWithName("Menlo" as CFString, 10, nil)
        let color = CGColor(srgbRed: style.label.r, green: style.label.g, blue: style.label.b, alpha: 1)
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        ctx.textPosition = point
        CTLineDraw(line, ctx)
    }
}
