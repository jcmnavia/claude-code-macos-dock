import CoreGraphics
import DocklingKit
import Foundation
import ImageIO

/// Every act (or the named ones) as a row of moments, enlarged without smoothing.
func actSheet(_ acts: [Act], columns: Int, every step: CGFloat, start: CGFloat, zoom: Int, helpers: Int, extra: Extra?) -> Bitmap {
    let gap = 4
    let cellWidth = PixelCanvas.width * zoom, cellHeight = PixelCanvas.height * zoom
    let bitmap = Bitmap(size: PixelSize(
        width: columns * (cellWidth + gap) + gap, height: acts.count * (cellHeight + gap) + gap))
    let ctx = bitmap.context
    ctx.interpolationQuality = .none
    ctx.setFillColor(red: 0.45, green: 0.5, blue: 0.56, alpha: 1)
    ctx.fill(CGRect(x: 0, y: 0, width: bitmap.size.width, height: bitmap.size.height))
    for (row, act) in acts.enumerated() {
        for column in 0..<columns {
            let frame = CGRect(
                x: gap + column * (cellWidth + gap), y: bitmap.size.height - (row + 1) * (cellHeight + gap),
                width: cellWidth, height: cellHeight)
            ctx.setFillColor(red: 0.89, green: 0.92, blue: 0.95, alpha: 1)
            ctx.fill(frame)
            ctx.setFillColor(red: 0.74, green: 0.78, blue: 0.83, alpha: 1)
            ctx.fill(CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: CGFloat(PixelCanvas.originY * zoom)))
            let t = start + CGFloat(column) * step
            let crew = (0..<helpers).map { Helper(id: "\($0)", look: $0, phase: $0 == 3 ? .finished : .working, age: $0 == 3 ? 0.25 : t + 1) }
            let scene = Scene(act, t: t, extra: extra.flatMap { act.extras.contains($0) ? $0 : nil }, helpers: crew)
            if let image = scene.render().makeImage() { ctx.draw(image, in: frame) }
        }
    }
    return bitmap
}

/// A looping GIF of one act.
func writeGIF(_ act: Act, seconds: CGFloat, zoom: Int, extra: Extra?, helpers: Int, to url: URL) throws {
    let rate: CGFloat = 12.5
    let count = Int(seconds * rate)
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, "com.compuserve.gif" as CFString, count, nil) else {
        throw BitmapError.cannotEncode
    }
    CGImageDestinationSetProperties(destination, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    let crew = (0..<helpers).map { Helper(id: "\($0)", look: $0) }
    for frame in 0..<count {
        let t = CGFloat(frame) / rate
        let bitmap = Bitmap(size: PixelSize(width: PixelCanvas.width * zoom, height: PixelCanvas.height * zoom))
        bitmap.context.interpolationQuality = .none
        bitmap.context.setFillColor(red: 0.89, green: 0.92, blue: 0.95, alpha: 1)
        bitmap.context.fill(CGRect(x: 0, y: 0, width: bitmap.size.width, height: bitmap.size.height))
        bitmap.context.setFillColor(red: 0.74, green: 0.78, blue: 0.83, alpha: 1)
        bitmap.context.fill(CGRect(x: 0, y: 0, width: bitmap.size.width, height: PixelCanvas.originY * zoom))
        let scene = Scene(act, t: t, extra: extra, helpers: crew.map { var h = $0; h.age = t; return h })
        if let image = scene.render().makeImage() {
            bitmap.context.draw(image, in: CGRect(x: 0, y: 0, width: bitmap.size.width, height: bitmap.size.height))
        }
        if let image = bitmap.makeImage() {
            CGImageDestinationAddImage(destination, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / rate]] as CFDictionary)
        }
    }
    guard CGImageDestinationFinalize(destination) else { throw BitmapError.cannotEncode }
}

/// The app icon: Tully's portrait on a rounded tile.
func iconBitmap(pixels: Int) -> Bitmap {
    let bitmap = Bitmap(size: PixelSize(width: pixels, height: pixels))
    let ctx = bitmap.context
    let side = CGFloat(pixels), inset = side * 0.1
    let tile = CGRect(x: inset, y: inset, width: side - inset * 2, height: side - inset * 2)
    ctx.fill(Shape.roundedRect(tile, radius: tile.width * 0.225), RGBA(hex: 0xBFE8E4))
    var pose = PuppetPose()
    pose.mouth = .smile
    var canvas = PixelCanvas()
    Puppet.draw(pose, on: &canvas)
    guard let image = canvas.makeImage() else { return bitmap }
    ctx.interpolationQuality = .none
    let zoom = tile.width * 0.8 / 36
    let origin = CGPoint(
        x: side / 2 - (CGFloat(PixelCanvas.originX) + 1) * zoom,
        y: tile.midY - (CGFloat(PixelCanvas.originY) + 16) * zoom)
    ctx.draw(image, in: CGRect(x: origin.x, y: origin.y, width: CGFloat(PixelCanvas.width) * zoom, height: CGFloat(PixelCanvas.height) * zoom))
    return bitmap
}
