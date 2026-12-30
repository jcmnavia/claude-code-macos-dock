import CoreGraphics
import DocklingKit
import Foundation

/// Renders contact sheets to PNG so the drawing can be checked without launching the app.
///
///     dockling-preview acts [--only typing,coffee] [--columns 6] [--step 0.6] [--extra headphones] [--helpers 3] [--out file.png]
///     dockling-preview cast [--who pip,wick] [--only typing,plane] [--columns 6] [--out file.png]
///     dockling-preview gif --only plane [--seconds 6] [--extra bubbles] [--out file.gif]
///     dockling-preview icon --size 512 --out icon.png
///     dockling-preview rig [--out file.png] [--dark]
@main
enum Preview {
    static func main() {
        let arguments = Arguments(Array(CommandLine.arguments.dropFirst()))
        let style: Sheet.Style = arguments.flag("--dark") ? .dark : .light

        switch arguments.command ?? "rig" {
        case "rig":
            write(rigSheet(style: style), to: arguments.option("--out") ?? "preview-out/rig.png")
        case "acts":
            let bitmap = actSheet(
                acts(arguments), columns: Int(arguments.number("--columns") ?? 6), every: arguments.number("--step") ?? 0.6,
                start: arguments.number("--start") ?? 0.1, zoom: Int(arguments.number("--zoom") ?? 2),
                helpers: Int(arguments.number("--helpers") ?? 0), extra: arguments.option("--extra").flatMap(Extra.init))
            save(bitmap, to: arguments.option("--out") ?? "preview-out/acts.png")
        case "cast":
            let cast = arguments.option("--who").map { $0.split(separator: ",").compactMap { Mascot(rawValue: String($0)) } } ?? Mascot.allCases
            save(
                castSheet(
                    cast, acts: arguments.option("--only") == nil ? [.stand] : acts(arguments), t: arguments.number("--start") ?? 0.1,
                    zoom: Int(arguments.number("--zoom") ?? 3), columns: Int(arguments.number("--columns") ?? 6)),
                to: arguments.option("--out") ?? "preview-out/cast.png")
        case "gif":
            for act in acts(arguments) {
                let path = arguments.option("--out") ?? "preview-out/\(act.rawValue).gif"
                do {
                    try writeGIF(
                        act, seconds: arguments.number("--seconds") ?? 6, zoom: Int(arguments.number("--zoom") ?? 3),
                        extra: arguments.option("--extra").flatMap(Extra.init), helpers: Int(arguments.number("--helpers") ?? 0),
                        to: URL(fileURLWithPath: path))
                    print("wrote \(path)")
                } catch { fail("could not write \(path): \(error)", code: 1) }
            }
        case "icon":
            save(iconBitmap(pixels: Int(arguments.number("--size") ?? 512)), to: arguments.option("--out") ?? "preview-out/icon.png")
        case let other:
            fail("unknown command '\(other)'. Try: acts, cast, gif, icon, rig", code: 2)
        }
    }

    static func acts(_ arguments: Arguments) -> [Act] {
        guard let names = arguments.option("--only") else { return Act.allCases }
        return names.split(separator: ",").map { name in
            guard let act = Act(rawValue: String(name)) else { fail("no act called '\(name)'", code: 2) }
            return act
        }
    }

    static func write(_ sheet: Sheet, to path: String) { save(sheet.render(), to: path) }

    static func save(_ bitmap: Bitmap, to path: String) {
        let url = URL(fileURLWithPath: path)
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        do {
            try bitmap.writePNG(to: url)
            print("wrote \(url.path) (\(bitmap.size.width)x\(bitmap.size.height))")
        } catch {
            fail("could not write \(url.path): \(error)", code: 1)
        }
    }

    static func fail(_ message: String, code: Int32) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(code)
    }
}

struct Arguments {
    let values: [String]

    init(_ values: [String]) { self.values = values }

    /// The first argument that is not an option.
    var command: String? { values.first { !$0.hasPrefix("--") } }

    func option(_ name: String) -> String? {
        guard let index = values.firstIndex(of: name), index + 1 < values.count else { return nil }
        return values[index + 1]
    }

    func number(_ name: String) -> CGFloat? {
        option(name).flatMap(Double.init).map { CGFloat($0) }
    }

    func flag(_ name: String) -> Bool { values.contains(name) }
}
