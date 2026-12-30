import CoreGraphics
import Foundation
import ImageIO

/// An off-screen RGBA bitmap to draw into. The app shows its image in a layer; tests and the preview tool
/// read its pixels or write it to disk.
public final class Bitmap {
    public let size: PixelSize
    public let context: CGContext

    public init(size: PixelSize) {
        let clamped = PixelSize(width: max(size.width, 1), height: max(size.height, 1))
        self.size = clamped
        // BGRA, premultiplied: the layout Core Animation takes without converting.
        let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        context = CGContext(
            data: nil, width: clamped.width, height: clamped.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info)!
        context.setLineJoin(.round)
        context.setLineCap(.round)
        context.setShouldAntialias(true)
        context.interpolationQuality = .high
    }

    public func clear() {
        context.clear(CGRect(x: 0, y: 0, width: size.width, height: size.height))
    }

    public func makeImage() -> CGImage? { context.makeImage() }

    /// The pixel at `x`, `y` as 0xAARRGGBB (premultiplied). `y` counts up from the bottom row, like drawing does.
    public func pixel(x: Int, y: Int) -> UInt32 {
        guard x >= 0, y >= 0, x < size.width, y < size.height, let data = context.data else { return 0 }
        let row = size.height - 1 - y
        return data.load(fromByteOffset: row * context.bytesPerRow + x * 4, as: UInt32.self)
    }

    public func alpha(x: Int, y: Int) -> UInt8 {
        UInt8(truncatingIfNeeded: pixel(x: x, y: y) >> 24)
    }

    /// The smallest rectangle, in pixels with y up, containing every pixel more opaque than `threshold`.
    /// `rows` limits the search to a band of rows.
    public func inkBounds(threshold: UInt8 = 8, rows: Range<Int>? = nil) -> CGRect? {
        guard let data = context.data else { return nil }
        let band = (rows ?? 0..<size.height).clamped(to: 0..<size.height)
        var minX = Int.max, minY = Int.max, maxX = Int.min, maxY = Int.min
        for y in band {
            let base = (size.height - 1 - y) * context.bytesPerRow
            for x in 0..<size.width where data.load(fromByteOffset: base + x * 4 + 3, as: UInt8.self) > threshold {
                minX = min(minX, x)
                maxX = max(maxX, x)
                minY = min(minY, y)
                maxY = max(maxY, y)
            }
        }
        guard maxX >= minX else { return nil }
        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }

    /// True when any pixel on the outermost rows or columns has been drawn on, which means something was clipped.
    public func inkTouchesEdge(threshold: UInt8 = 8) -> Bool {
        guard let bounds = inkBounds(threshold: threshold) else { return false }
        return bounds.minX <= 0 || bounds.minY <= 0
            || Int(bounds.maxX) >= size.width || Int(bounds.maxY) >= size.height
    }

    public func writePNG(to url: URL) throws {
        guard let image = makeImage(),
              let destination = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)
        else { throw BitmapError.cannotEncode }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw BitmapError.cannotEncode }
    }
}

public enum BitmapError: Error {
    case cannotEncode
}
