import CoreGraphics

/// Maps between the screen and the world the mascot lives in.
///
/// The world is measured in units where the mascot is about 100 tall. World x is 0 at the left edge of the
/// stage window and world y is 0 on the ground, so acts never need to know where the Dock actually is.
public struct StageGeometry: Sendable, Equatable {
    /// The stage window's frame in screen coordinates.
    public var stageFrame: CGRect
    public var ground: Ground
    /// Points per world unit.
    public var scale: CGFloat

    public init(stageFrame: CGRect, ground: Ground, scale: CGFloat) {
        self.stageFrame = stageFrame
        self.ground = ground
        self.scale = scale
    }

    public func worldToScreen(_ p: CGPoint) -> CGPoint {
        CGPoint(x: stageFrame.minX + p.x * scale, y: ground.y + p.y * scale)
    }

    public func screenToWorld(_ p: CGPoint) -> CGPoint {
        CGPoint(x: (p.x - stageFrame.minX) / scale, y: (p.y - ground.y) / scale)
    }

    /// The walkable stretch of ground in world units.
    public var walkRange: ClosedRange<CGFloat> {
        (ground.xRange.lowerBound - stageFrame.minX) / scale...(ground.xRange.upperBound - stageFrame.minX) / scale
    }

    public var worldWidth: CGFloat { stageFrame.width / scale }

    /// Room above the ground, in world units.
    public var skyHeight: CGFloat { (stageFrame.maxY - ground.y) / scale }
}

public struct PixelSize: Sendable, Hashable {
    public var width: Int
    public var height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

/// Where the bitmap that holds this frame's drawing goes on the stage.
///
/// The canvas follows the mascot. Its origin is snapped to whole pixels so the bitmap is never resampled,
/// and the leftover fraction goes into `worldToCanvas`, so motion stays smooth to the sub-pixel.
public struct CanvasPlacement: Sendable, Equatable {
    /// Canvas origin in stage pixels. Always whole numbers.
    public let originPixels: CGPoint
    public let pixelSize: PixelSize
    /// World units to canvas pixels.
    public let worldToCanvas: CGAffineTransform
    /// The canvas layer's frame in stage points.
    public let frameInStage: CGRect

    public init(worldRect: CGRect, geometry: StageGeometry, backingScale: CGFloat) {
        let pixelsPerUnit = geometry.scale * backingScale
        let groundInStage = geometry.ground.y - geometry.stageFrame.minY

        let exactX = worldRect.minX * pixelsPerUnit
        let exactY = (groundInStage + worldRect.minY * geometry.scale) * backingScale
        let origin = CGPoint(x: exactX.rounded(.down), y: exactY.rounded(.down))

        // One spare pixel covers the fraction lost to snapping, so the size never changes as the canvas slides.
        let size = PixelSize(
            width: Int((worldRect.width * pixelsPerUnit).rounded(.up)) + 1,
            height: Int((worldRect.height * pixelsPerUnit).rounded(.up)) + 1)

        originPixels = origin
        pixelSize = size
        worldToCanvas = CGAffineTransform(
            a: pixelsPerUnit, b: 0, c: 0, d: pixelsPerUnit,
            tx: -origin.x, ty: groundInStage * backingScale - origin.y)
        frameInStage = CGRect(
            x: origin.x / backingScale, y: origin.y / backingScale,
            width: CGFloat(size.width) / backingScale, height: CGFloat(size.height) / backingScale)
    }
}
