import CoreGraphics
import Testing
@testable import DocklingKit

/// Renders drawing code into a small bitmap where one world unit is `scale` pixels and the world origin
/// sits at the horizontal centre, `groundPixels` above the bottom edge.
struct Studio {
    let bitmap: Bitmap
    let scale: CGFloat
    let groundPixels: CGFloat

    init(width: Int = 300, height: Int = 300, scale: CGFloat = 1.5, groundPixels: CGFloat = 45) {
        bitmap = Bitmap(size: PixelSize(width: width, height: height))
        self.scale = scale
        self.groundPixels = groundPixels
    }

    func render(_ draw: (CGContext) -> Void) {
        bitmap.clear()
        let ctx = bitmap.context
        ctx.saveGState()
        ctx.translateBy(x: CGFloat(bitmap.size.width) / 2, y: groundPixels)
        ctx.scaleBy(x: scale, y: scale)
        draw(ctx)
        ctx.restoreGState()
    }

    /// Bounding box of everything drawn, in world units.
    var inkBounds: CGRect? {
        guard let px = bitmap.inkBounds() else { return nil }
        return CGRect(
            x: (px.minX - CGFloat(bitmap.size.width) / 2) / scale, y: (px.minY - groundPixels) / scale,
            width: px.width / scale, height: px.height / scale)
    }
}

func render(_ pose: Pose) -> Studio {
    let studio = Studio()
    studio.render { Rig(pose: pose).draw(in: $0) }
    return studio
}

@Suite struct PoseTests {
    /// A pose with every field moved away from neutral.
    static var scrambled: Pose {
        var p = Pose.neutral
        for (i, field) in Pose.scalarFields.enumerated() { p[keyPath: field] += CGFloat(i + 1) * 0.25 }
        for (i, field) in Pose.pointFields.enumerated() { p[keyPath: field] = CGPoint(x: CGFloat(i) + 1, y: -CGFloat(i) - 2) }
        return p
    }

    @Test func lerpReturnsTheEndpoints() {
        #expect(Pose.lerp(.neutral, Self.scrambled, 0) == .neutral)
        #expect(Pose.lerp(.neutral, Self.scrambled, 1) == Self.scrambled)
    }

    @Test func lerpBlendsHalfway() {
        var b = Pose.neutral
        b.lift = 10
        b.look = CGPoint(x: 1, y: -1)
        let mid = Pose.lerp(.neutral, b, 0.5)
        #expect(mid.lift == 5)
        #expect(mid.look == CGPoint(x: 0.5, y: -0.5))
    }

    @Test func everyStoredFieldTakesPartInBlending() {
        // Adding a field to Pose without registering it would silently stop it from animating.
        let stored = Mirror(reflecting: Pose.neutral).children.count
        #expect(stored == Pose.scalarFields.count + Pose.pointFields.count)
    }
}

@Suite struct RigTests {
    @Test func theMascotIsAboutAHundredUnitsTall() throws {
        // The head tops out near 100; the tuft of feathers adds a little more.
        let bounds = try #require(render(.neutral).inkBounds)
        #expect(bounds.height > 95 && bounds.height < 120)
    }

    @Test func bobMovesTheBodyButLeavesTheFeetPlanted() throws {
        var pose = Pose.neutral
        pose.bob = 6
        let standing = try #require(render(.neutral).inkBounds)
        let bobbed = try #require(render(pose).inkBounds)
        #expect(abs(bobbed.minY) < 2.5)
        #expect(bobbed.maxY - standing.maxY > 4)
    }

    @Test func theFeetRestOnTheGround() throws {
        let bounds = try #require(render(.neutral).inkBounds)
        #expect(abs(bounds.minY) < 2.5)
    }

    @Test func facingTheViewerIsSymmetric() {
        var pose = Pose.neutral
        pose.yaw = 0
        let bitmap = render(pose).bitmap
        var ink = 0, mismatched = 0
        for y in 0..<bitmap.size.height {
            for x in 0..<(bitmap.size.width / 2) {
                let left = Int(bitmap.alpha(x: x, y: y)), right = Int(bitmap.alpha(x: bitmap.size.width - 1 - x, y: y))
                if left > 0 || right > 0 { ink += 1 }
                if abs(left - right) > 48 { mismatched += 1 }
            }
        }
        #expect(ink > 2000)
        #expect(Double(mismatched) / Double(ink) < 0.01)
    }

    @Test func facingLeftIsTheMirrorImageOfFacingRight() {
        var right = Pose.neutral, left = Pose.neutral
        right.yaw = 1
        left.yaw = -1
        let a = render(right).bitmap, b = render(left).bitmap
        var mismatched = 0
        for y in 0..<a.size.height {
            for x in 0..<a.size.width where abs(Int(a.alpha(x: x, y: y)) - Int(b.alpha(x: a.size.width - 1 - x, y: y))) > 48 {
                mismatched += 1
            }
        }
        #expect(mismatched < 40)
    }

    @Test func facingRightPutsTheBeakOnTheRight() throws {
        var pose = Pose.neutral
        pose.yaw = 1
        let studio = render(pose)
        // Look only at the head: the rows more than 55 units above the ground.
        let headRows = Int(studio.groundPixels + 55 * studio.scale)..<studio.bitmap.size.height
        let px = try #require(studio.bitmap.inkBounds(rows: headRows))
        let left = (px.minX - CGFloat(studio.bitmap.size.width) / 2) / studio.scale
        let right = (px.maxX - CGFloat(studio.bitmap.size.width) / 2) / studio.scale
        #expect(right > 40)
        #expect(left > -30)
    }

    @Test func sittingLowersTheWholeBody() throws {
        var sitting = Pose.neutral
        sitting.sit = 1
        let standing = try #require(render(.neutral).inkBounds)
        let seated = try #require(render(sitting).inkBounds)
        #expect(standing.maxY - seated.maxY > 8)
        #expect(abs(seated.minY) < 2.5)
    }

    @Test func liftRaisesTheMascotOffTheGround() throws {
        var pose = Pose.neutral
        pose.lift = 30
        let bounds = try #require(render(pose).inkBounds)
        #expect(bounds.minY > 25)
    }

    @Test func closingTheEyesChangesTheDrawing() {
        var closed = Pose.neutral
        closed.eyeOpen = 0
        let a = render(.neutral).bitmap, b = render(closed).bitmap
        var changed = 0
        for y in 0..<a.size.height {
            for x in 0..<a.size.width where a.pixel(x: x, y: y) != b.pixel(x: x, y: y) { changed += 1 }
        }
        #expect(changed > 20 && changed < 1500)
    }

    @Test(arguments: [CGPoint(x: 30, y: 20), CGPoint(x: 20, y: 45), CGPoint(x: -5, y: 5)])
    func pointingAWingPutsItsTipOnTheTarget(_ target: CGPoint) {
        var pose = Pose.neutral
        pose.yaw = 1
        pose.pointWing(.near, at: target)
        let hand = Rig(pose: pose).hand(.near)
        #expect(hand.distance(to: target) < 1.0)
    }

    @Test func aWingCannotStretchForever() {
        var pose = Pose.neutral
        pose.yaw = 1
        pose.pointWing(.near, at: CGPoint(x: 400, y: 30))
        let hand = Rig(pose: pose).hand(.near)
        #expect(hand.x < 70)
    }

    @Test func bothWingsCanMeetInFrontWhenFacingTheViewer() {
        var pose = Pose.neutral
        pose.yaw = 0
        let target = CGPoint(x: 0, y: 40)
        pose.pointWing(.near, at: target)
        pose.pointWing(.far, at: target)
        let rig = Rig(pose: pose)
        #expect(rig.hand(.near).distance(to: target) < 1.0)
        #expect(rig.hand(.far).distance(to: target) < 1.0)
    }

    @Test func theBeakTipFollowsTheHeadWhenItTilts() {
        var up = Pose.neutral
        up.yaw = 1
        up.headTilt = 0.4
        var level = Pose.neutral
        level.yaw = 1
        #expect(Rig(pose: up).beakTip.y > Rig(pose: level).beakTip.y + 5)
    }
}
