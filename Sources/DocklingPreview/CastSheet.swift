import CoreGraphics
import DocklingKit

/// The whole cast, one row each, doing the given acts. With one act, the cast is laid out in a grid.
func castSheet(_ cast: [Mascot], acts: [Act], t: CGFloat, zoom: Int, columns: Int) -> Bitmap {
    let cells = acts.count == 1 ? cast.map { ($0, acts[0]) } : cast.flatMap { mascot in acts.map { (mascot, $0) } }
    let perRow = acts.count == 1 ? columns : acts.count
    // Trimmed to the part of the stage a single mascot uses.
    let left = 34, cropWidth = 82, gap = 3
    let width = cropWidth * zoom, height = PixelCanvas.height * zoom
    let rows = (cells.count + perRow - 1) / perRow
    let bitmap = Bitmap(size: PixelSize(width: perRow * (width + gap) + gap, height: rows * (height + gap) + gap))
    let ctx = bitmap.context
    ctx.interpolationQuality = .none
    ctx.setFillColor(red: 0.45, green: 0.5, blue: 0.56, alpha: 1)
    ctx.fill(CGRect(x: 0, y: 0, width: bitmap.size.width, height: bitmap.size.height))
    for (index, (mascot, act)) in cells.enumerated() {
        let frame = CGRect(
            x: gap + index % perRow * (width + gap), y: bitmap.size.height - (index / perRow + 1) * (height + gap),
            width: width, height: height)
        ctx.saveGState()
        ctx.clip(to: frame)
        ctx.setFillColor(red: 0.89, green: 0.92, blue: 0.95, alpha: 1)
        ctx.fill(frame)
        ctx.setFillColor(red: 0.74, green: 0.78, blue: 0.83, alpha: 1)
        ctx.fill(CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: CGFloat(PixelCanvas.originY * zoom)))
        if let image = Scene(act, t: t, mascot: mascot).render().makeImage() {
            ctx.draw(image, in: CGRect(
                x: frame.minX - CGFloat(left * zoom), y: frame.minY,
                width: CGFloat(PixelCanvas.width * zoom), height: CGFloat(PixelCanvas.height * zoom)))
        }
        ctx.restoreGState()
    }
    return bitmap
}
