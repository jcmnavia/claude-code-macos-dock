import CoreGraphics

/// A colour as plain numbers, so palettes can be constants shared across threads.
public struct RGBA: Sendable, Equatable {
    public var r: CGFloat
    public var g: CGFloat
    public var b: CGFloat
    public var a: CGFloat

    public init(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            CGFloat((hex >> 16) & 0xFF) / 255, CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, alpha)
    }

    /// The same colour with its alpha multiplied by `k`.
    public func opacity(_ k: CGFloat) -> RGBA { RGBA(r, g, b, a * clamp01(k)) }

    public func mix(_ other: RGBA, _ t: CGFloat) -> RGBA {
        RGBA(lerp(r, other.r, t), lerp(g, other.g, t), lerp(b, other.b, t), lerp(a, other.a, t))
    }

    public static let white = RGBA(1, 1, 1)
    public static let black = RGBA(0, 0, 0)
    public static let clear = RGBA(0, 0, 0, 0)
}

extension CGContext {
    public func fill(_ path: CGPath, _ color: RGBA) {
        guard color.a > 0 else { return }
        addPath(path)
        setFillColor(red: color.r, green: color.g, blue: color.b, alpha: color.a)
        fillPath()
    }

    public func stroke(_ path: CGPath, _ color: RGBA, width: CGFloat) {
        guard color.a > 0, width > 0 else { return }
        addPath(path)
        setStrokeColor(red: color.r, green: color.g, blue: color.b, alpha: color.a)
        setLineWidth(width)
        strokePath()
    }

    /// Fills a shape and draws its outline on top.
    public func paint(_ path: CGPath, fill: RGBA, stroke: RGBA = Palette.outline, width: CGFloat = Palette.line) {
        self.fill(path, fill)
        self.stroke(path, stroke, width: width)
    }

    /// Runs `body` with the graphics state saved and restored around it.
    public func scoped(_ body: () -> Void) {
        saveGState()
        body()
        restoreGState()
    }

    /// Runs `body` with drawing clipped to `path`.
    public func clipped(to path: CGPath, _ body: () -> Void) {
        saveGState()
        addPath(path)
        clip()
        body()
        restoreGState()
    }

    /// A line with an outline around it: a wide dark stroke with a narrower coloured one on top.
    public func outlinedStroke(_ path: CGPath, _ color: RGBA, width: CGFloat, outline: RGBA = Palette.outline) {
        stroke(path, outline, width: width + Palette.line * 1.6)
        stroke(path, color, width: width)
    }
}

/// Path builders. Everything is in whatever coordinate space the context is currently in.
public enum Shape {
    public static func ellipse(_ c: CGPoint, rx: CGFloat, ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    public static func circle(_ c: CGPoint, _ r: CGFloat) -> CGPath { ellipse(c, rx: r, ry: r) }

    public static func roundedRect(_ rect: CGRect, radius: CGFloat) -> CGPath {
        let r = max(0, min(radius, rect.width / 2, rect.height / 2))
        return CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)
    }

    public static func line(_ a: CGPoint, _ b: CGPoint) -> CGPath {
        let path = CGMutablePath()
        path.move(to: a)
        path.addLine(to: b)
        return path
    }

    public static func polyline(_ points: [CGPoint], closed: Bool = false) -> CGPath {
        let path = CGMutablePath()
        guard let first = points.first else { return path }
        path.move(to: first)
        for p in points.dropFirst() { path.addLine(to: p) }
        if closed { path.closeSubpath() }
        return path
    }

    /// A closed smooth curve passing through every point. `smooth` of 0 gives straight edges.
    public static func blob(_ points: [CGPoint], smooth: CGFloat = 1) -> CGPath {
        let path = CGMutablePath()
        let n = points.count
        guard n >= 3 else { return polyline(points, closed: true) }
        path.move(to: points[0])
        for i in 0..<n {
            let p0 = points[(i - 1 + n) % n], p1 = points[i], p2 = points[(i + 1) % n], p3 = points[(i + 2) % n]
            path.addCurve(to: p2, control1: p1 + (p2 - p0) * (smooth / 6), control2: p2 - (p3 - p1) * (smooth / 6))
        }
        path.closeSubpath()
        return path
    }

    /// An open smooth curve passing through every point.
    public static func curve(_ points: [CGPoint], smooth: CGFloat = 1) -> CGPath {
        let path = CGMutablePath()
        let n = points.count
        guard n >= 2 else { return path }
        path.move(to: points[0])
        for i in 0..<(n - 1) {
            let p0 = points[max(i - 1, 0)], p1 = points[i], p2 = points[i + 1], p3 = points[min(i + 2, n - 1)]
            path.addCurve(to: p2, control1: p1 + (p2 - p0) * (smooth / 6), control2: p2 - (p3 - p1) * (smooth / 6))
        }
        return path
    }

    /// A polygon with its corners rounded off.
    public static func roundedPolygon(_ points: [CGPoint], radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let n = points.count
        guard n >= 3 else { return polyline(points, closed: true) }
        guard radius > 0.01 else { return polyline(points, closed: true) }
        path.move(to: lerp(points[n - 1], points[0], 0.5))
        for i in 0..<n {
            path.addArc(tangent1End: points[i], tangent2End: points[(i + 1) % n], radius: radius)
        }
        path.closeSubpath()
        return path
    }

    /// A quadratic curve from `a` to `b` bending toward `control`.
    public static func bend(_ a: CGPoint, _ control: CGPoint, _ b: CGPoint) -> CGPath {
        let path = CGMutablePath()
        path.move(to: a)
        path.addQuadCurve(to: b, control: control)
        return path
    }
}

/// Colours and line weight shared by the mascot and its props.
public enum Palette {
    /// Outline width in world units.
    public static let line: CGFloat = 2.6
    public static let outline = RGBA(hex: 0x3D2B1F)

    public static let down = RGBA(hex: 0xFFD64D)
    public static let downShade = RGBA(hex: 0xF7B52E)
    public static let belly = RGBA(hex: 0xFFF1B8)
    public static let wing = RGBA(hex: 0xFFC93A)
    public static let wingShade = RGBA(hex: 0xF0A422)
    public static let bill = RGBA(hex: 0xFF9A3D)
    public static let billShade = RGBA(hex: 0xEE7B22)
    public static let mouth = RGBA(hex: 0x8E2F2F)
    public static let eye = RGBA(hex: 0x2A1B12)
    public static let blush = RGBA(hex: 0xFF8A9A)
}
