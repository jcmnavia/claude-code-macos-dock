import CoreGraphics
import Foundation
import ImageIO

/// A mascot made from a picture the user supplied: `name.png`, and optionally `name-blink.png` for closed eyes.
/// The picture is the body without arms, standing on its bottom edge on a transparent background.
public struct CustomMascot: Sendable, Equatable {
    public static let largest = 40

    public let name: String
    let width: Int
    let height: Int
    /// Top row first.
    let open: [Ink]
    let closed: [Ink]?
    let limb: Ink

    public init?(name: String, open: CGImage, closed: CGImage? = nil) {
        guard let picture = Self.read(open) else { return nil }
        self.name = name
        (width, height, self.open) = picture
        let blink = closed.flatMap(Self.read)
        self.closed = blink.flatMap { $0.0 == picture.0 && $0.1 == picture.1 ? $0.2 : nil }
        // Arms take the colour used most.
        var counts: [Ink: Int] = [:]
        for color in picture.2 where color != 0 { counts[color, default: 0] += 1 }
        limb = counts.max { ($0.value, $0.key) < ($1.value, $1.key) }?.key ?? Paint.grey
    }

    public init?(file: URL) {
        func load(_ url: URL) -> CGImage? {
            CGImageSourceCreateWithURL(url as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
        }
        guard let open = load(file) else { return nil }
        let name = file.deletingPathExtension().lastPathComponent
        self.init(name: name, open: open, closed: load(file.deletingLastPathComponent().appendingPathComponent("\(name)-blink.png")))
    }

    /// Every usable picture in a folder, by name.
    public static func all(in folder: URL) -> [CustomMascot] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { $0.pathExtension.lowercased() == "png" && !$0.deletingPathExtension().lastPathComponent.hasSuffix("-blink") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap(CustomMascot.init(file:))
    }

    /// Reads a picture onto the art grid. Enlarged pixel art is brought back down to at most `largest` cells.
    private static func read(_ image: CGImage) -> (Int, Int, [Ink])? {
        let longest = max(image.width, image.height)
        guard longest > 0, longest <= 8192 else { return nil }
        let factor = (longest + largest - 1) / largest
        let width = max(1, image.width / factor), height = max(1, image.height / factor)
        let bitmap = Bitmap(size: PixelSize(width: width, height: height))
        bitmap.context.interpolationQuality = .none
        bitmap.context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        var cells: [Ink] = []
        for y in stride(from: height - 1, through: 0, by: -1) {
            for x in 0..<width {
                let pixel = bitmap.pixel(x: x, y: y)
                cells.append(pixel >> 24 > 127 ? pixel | 0xFF00_0000 : 0)
            }
        }
        return cells.contains { $0 != 0 } ? (width, height, cells) : nil
    }

    func draw(_ p: PuppetPose, on c: inout PixelCanvas) {
        let cells = p.eyes == .closed || p.eyes == .happy ? closed ?? open : open
        let tall = max(4, height + Int((p.squash * 2).rounded()))
        for row in 0..<tall {
            let source = height - 1 - row * height / tall
            for x in 0..<width where cells[source * width + x] != 0 {
                c.dot(x - width / 2 + 1, row, cells[source * width + x])
            }
        }
        if p.headphones { Puppet.headphones(p, on: &c) }
    }
}
