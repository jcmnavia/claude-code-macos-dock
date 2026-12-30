import CoreGraphics

/// Draws Pip the duckling in a given pose and reports where its parts are.
///
/// Three nested frames are used. The rig frame has its origin on the ground between the feet with the mascot
/// facing +x. The body frame has its origin at the bottom of the body, so lift, lean and squash move
/// everything above the legs together. The head frame has its origin at the centre of the head.
///
/// Every feature has a layout for facing the viewer and one for being turned sideways, and `side` blends
/// between them. The facing-the-viewer layout is symmetric, so turning left or right can pass through it
/// without a visible jump when the drawing is mirrored.
public struct Rig {
    public static let legLength: CGFloat = 12
    /// Distance from the shoulder to the tip a wing holds things with, at its natural length.
    public static let handDistance: CGFloat = 28
    public static let reachLimits: ClosedRange<CGFloat> = 0.5...1.6

    static let nearRestFront = degrees(-112)
    static let nearRestSide = degrees(-106)
    static let farRestFront = degrees(-68)
    static let farRestSide = degrees(-106)

    public let pose: Pose
    /// 0 facing the viewer, 1 fully turned sideways.
    public let side: CGFloat
    /// 1 when turned to the right (or facing the viewer), -1 when turned to the left.
    public let facing: CGFloat

    public init(pose: Pose) {
        self.pose = pose
        side = clamp01(abs(pose.yaw))
        facing = pose.yaw < 0 ? -1 : 1
    }

    // MARK: Frames

    var hips: CGPoint { pt(0, Rig.legLength * (1 - pose.sit) + pose.lift + pose.bob) }

    public var bodyToRig: CGAffineTransform {
        CGAffineTransform(translationX: hips.x, y: hips.y)
            .rotated(by: -pose.lean)
            .scaledBy(x: 1 - pose.squash * 0.6, y: 1 + pose.squash)
    }

    var headCenterInBody: CGPoint { pt(lerp(0, 8, side), 64) + pose.headOffset }

    var headToBody: CGAffineTransform {
        // The head tilts around the neck, a little below its centre.
        CGAffineTransform(translationX: headCenterInBody.x, y: headCenterInBody.y)
            .translatedBy(x: 0, y: -20)
            .rotated(by: pose.headTilt)
            .translatedBy(x: 0, y: 20)
    }

    public var headToRig: CGAffineTransform { headToBody.concatenating(bodyToRig) }

    // MARK: Wings

    func shoulder(_ wing: Wing) -> CGPoint {
        switch wing {
        case .near: pt(lerp(-27, -7, side), lerp(30, 31, side))
        case .far: pt(lerp(27, 17, side), lerp(30, 32, side))
        }
    }

    func restAngle(_ wing: Wing) -> CGFloat {
        switch wing {
        case .near: lerp(Rig.nearRestFront, Rig.nearRestSide, side)
        case .far: lerp(Rig.farRestFront, Rig.farRestSide, side)
        }
    }

    func wingAngle(_ wing: Wing) -> CGFloat {
        switch wing {
        case .near: restAngle(.near) + pose.wingNear
        // Mirrored when facing the viewer, so both wings rise the same way; matched when turned sideways.
        case .far: lerp(Rig.farRestFront - pose.wingFar, Rig.farRestSide + pose.wingFar, side)
        }
    }

    func wingToBody(_ wing: Wing) -> CGAffineTransform {
        let reach = wing == .near ? pose.wingNearReach : pose.wingFarReach
        let thickness = clamp(1 / reach.squareRoot(), 0.8, 1.15)
        let flip: CGFloat = (wing == .far && side < 0.5) ? -1 : 1
        let s = shoulder(wing)
        return CGAffineTransform(translationX: s.x, y: s.y)
            .rotated(by: wingAngle(wing))
            .scaledBy(x: reach, y: thickness * flip)
    }

    /// Where a wing's tip is, in the rig frame. Props the mascot holds are drawn here.
    public func hand(_ wing: Wing) -> CGPoint {
        pt(Rig.handDistance, 0).applying(wingToBody(wing)).applying(bodyToRig)
    }

    // MARK: Landmarks (rig frame)

    public var beakTip: CGPoint { lerp(pt(0, -7), pt(42, -5), side).applying(headToRig) }
    public var headTop: CGPoint { pt(0, 25.5).applying(headToRig) }
    public var headCenter: CGPoint { CGPoint.zero.applying(headToRig) }
    public var bodyCenter: CGPoint { pt(lerp(0, -2, side), 24).applying(bodyToRig) }
    /// The middle of the mascot's lap, where things rest when it sits.
    public var lap: CGPoint { pt(lerp(0, 14, side), 6).applying(bodyToRig) }

    /// Converts a rig-frame point to an offset from the mascot's ground position, accounting for which way it faces.
    public func local(_ p: CGPoint) -> CGPoint { pt(p.x * facing, p.y) }

    // MARK: Drawing

    /// Draws the whole mascot at the origin of `ctx`.
    public func draw(in ctx: CGContext) {
        inFrame(ctx) {
            drawBack(in: ctx)
            drawBody(in: ctx)
            drawHead(in: ctx)
            drawFront(in: ctx)
        }
    }

    /// Runs `body` in the rig frame, mirrored when the mascot faces left. Acts that draw props between the
    /// mascot's layers call this and then the layer methods below.
    public func inFrame(_ ctx: CGContext, _ body: () -> Void) {
        ctx.saveGState()
        ctx.scaleBy(x: facing, y: 1)
        body()
        ctx.restoreGState()
    }

    /// Everything behind the body: the far wing and far leg when turned sideways, and the tail.
    public func drawBack(in ctx: CGContext) {
        if side >= 0.5 {
            drawWing(.far, in: ctx)
            drawLeg(.far, in: ctx)
        }
        drawTail(in: ctx)
    }

    /// The body and the legs in front of it.
    public func drawBody(in ctx: CGContext) {
        drawTorso(in: ctx)
        if side < 0.5 { drawLeg(.far, in: ctx) }
        drawLeg(.near, in: ctx)
    }

    /// The wings in front of the body.
    public func drawFront(in ctx: CGContext) {
        if side < 0.5 { drawWing(.far, in: ctx) }
        drawWing(.near, in: ctx)
    }

    func drawTorso(in ctx: CGContext) {
        ctx.scoped {
            ctx.concatenate(bodyToRig)
            let cx = lerp(0, -2, side)
            let path = Shape.blob([
                pt(cx, 0), pt(cx + 25, 6), pt(cx + 30, 23), pt(cx + 21, 41),
                pt(cx, 48), pt(cx - 21, 41), pt(cx - 30, 23), pt(cx - 25, 6),
            ])
            ctx.fill(path, Palette.downShade)
            ctx.clipped(to: path) {
                ctx.fill(Shape.ellipse(pt(cx + 2, 31), rx: 30, ry: 26), Palette.down)
                ctx.fill(Shape.ellipse(pt(lerp(0, 10, side), 19), rx: lerp(17, 14, side), ry: 15), Palette.belly)
            }
            ctx.stroke(path, Palette.outline, width: Palette.line)
        }
    }

    func drawTail(in ctx: CGContext) {
        guard side > 0.05 else { return }
        ctx.scoped {
            ctx.concatenate(bodyToRig)
            let pivot = pt(-24, 28)
            let hidden = pt(-2, 28)
            let points = [pt(-22, 37), pt(-42, 43), pt(-27, 20)].map {
                lerp(hidden, $0, side).rotated(by: pose.tail * side, around: pivot)
            }
            ctx.paint(Shape.roundedPolygon(points, radius: 3 * side), fill: Palette.wing)
        }
    }

    public func drawWing(_ wing: Wing, in ctx: CGContext) {
        ctx.scoped {
            ctx.concatenate(wingToBody(wing).concatenating(bodyToRig))
            let path = Shape.blob([
                pt(-5, 0), pt(0, 7), pt(12, 8), pt(24, 5), pt(31, 0), pt(24, -4.5), pt(12, -6.5), pt(0, -6),
            ])
            let behind = wing == .far && side >= 0.5
            ctx.paint(path, fill: behind ? Palette.wingShade : Palette.wing)
            // Two feather tips.
            let feather = Palette.outline.opacity(0.5)
            ctx.stroke(Shape.line(pt(17, -5.6), pt(20.5, -1.8)), feather, width: 1.5)
            ctx.stroke(Shape.line(pt(22.5, -4.6), pt(25.5, -1.2)), feather, width: 1.5)
        }
    }

    // MARK: Legs

    func footPosition(_ wing: Wing) -> CGPoint {
        // Sitting sideways stretches the legs out in front.
        switch wing {
        case .near: pt(lerp(-9, 5, side), pose.lift) + pose.footNear + pt(22 * side, 1.5 * side) * pose.sit
        case .far: pt(lerp(9, -7, side), pose.lift) + pose.footFar + pt(25 * side, 1.5 * side) * pose.sit
        }
    }

    func footToRig(_ wing: Wing) -> CGAffineTransform {
        let position = footPosition(wing)
        let tilt = (wing == .near ? pose.footNearTilt : pose.footFarTilt) + degrees(62) * pose.sit * side
        // The foot turns around the ankle.
        return CGAffineTransform(translationX: position.x, y: position.y)
            .translatedBy(x: 0, y: 4)
            .rotated(by: tilt)
            .translatedBy(x: 0, y: -4)
    }

    func drawLeg(_ wing: Wing, in ctx: CGContext) {
        let behind = wing == .far && side >= 0.5
        let color = behind ? Palette.billShade : Palette.bill
        let toRig = footToRig(wing)
        let hip = (wing == .near ? pt(lerp(-9, 4, side), 3) : pt(lerp(9, -6, side), 3)).applying(bodyToRig)
        let ankle = pt(0, 4.5).applying(toRig)
        ctx.outlinedStroke(Shape.line(hip, ankle), color, width: 3)

        ctx.scoped {
            ctx.concatenate(toRig)
            let front = [pt(-7, 0), pt(-5.5, 5.6), pt(5.5, 5.6), pt(7, 0), pt(0, 0)]
            let turned = [pt(-5, 0), pt(-4, 6), pt(5, 6.4), pt(20, 1.4), pt(8, 0)]
            let points = zip(front, turned).map { lerp($0, $1, side) }
            ctx.paint(Shape.roundedPolygon(points, radius: 2.2), fill: color)
        }
    }

    // MARK: Head

    public func drawHead(in ctx: CGContext) {
        ctx.scoped {
            ctx.concatenate(headToRig)
            drawTuft(in: ctx)

            let head = Shape.ellipse(.zero, rx: 27.5, ry: 25.5)
            ctx.fill(head, Palette.downShade)
            ctx.clipped(to: head) {
                ctx.fill(Shape.ellipse(pt(2, 5), rx: 27.5, ry: 26), Palette.down)
            }
            ctx.stroke(head, Palette.outline, width: Palette.line)

            let blush = Palette.blush.opacity(pose.blush * 0.6)
            ctx.fill(Shape.ellipse(pt(lerp(-18, -7, side), lerp(-6, -5, side)), rx: 5.4, ry: 3.3), blush)
            ctx.fill(Shape.ellipse(pt(lerp(18, 27, side), -6), rx: 5.4, ry: 3.3), blush.opacity(1 - side))

            let gaze = pt(pose.look.x * 2.4, pose.look.y * 1.8)
            drawEye(at: pt(lerp(-10.5, 3, side), lerp(4, 5, side)) + gaze, radius: lerp(5, 5.3, side), in: ctx)
            drawEye(at: pt(lerp(10.5, 21, side), lerp(4, 6, side)) + gaze, radius: lerp(5, 4.4, side), in: ctx)

            drawBill(in: ctx)
        }
    }

    func drawTuft(in ctx: CGContext) {
        let base = lerp(0, -3, side)
        for k in [-1, 0, 1] as [CGFloat] {
            let raised: CGFloat = k == 0 ? 1 : 0
            let start = pt(base + k * 2.5, 23.5)
            let bend = pt(base + k * 5 - 3 * side, 31 + raised * 2)
            let end = pt(base + k * 8 - 8 * side + pose.tuft * 10, 33 + raised * 3 - side * (k + 1) * 1.5)
            ctx.stroke(Shape.bend(start, bend, end), Palette.outline, width: 2.4)
        }
    }

    func drawEye(at center: CGPoint, radius: CGFloat, in ctx: CGContext) {
        let r = radius * (1 + 0.28 * pose.eyeWide)
        guard pose.eyeOpen > 0.2 else {
            // Closed: an arc that curves up when happy and down when sleepy.
            let bulge = lerp(-0.75, 0.95, pose.eyeHappy) * r
            let droop = lerp(0.1, -0.25, pose.eyeHappy) * r
            let lid = Shape.bend(pt(center.x - r, center.y + droop), pt(center.x, center.y + bulge), pt(center.x + r, center.y + droop))
            ctx.stroke(lid, Palette.eye, width: 2.3)
            return
        }
        ctx.fill(Shape.ellipse(center, rx: r, ry: r * pose.eyeOpen), Palette.eye)
        guard pose.eyeOpen > 0.55 else { return }
        ctx.fill(Shape.circle(center + pt(r * 0.3, r * 0.34), r * 0.36), .white)
        ctx.fill(Shape.circle(center + pt(-r * 0.36, -r * 0.34), r * 0.16), RGBA.white.opacity(0.75))
    }

    func drawBill(in ctx: CGContext) {
        let open = clamp01(pose.beakOpen)

        if open > 0.03 {
            let mouth = Shape.ellipse(
                lerp(pt(0, -10 - open * 2.5), pt(27, -10.5 - open * 3), side),
                rx: lerp(7, 12, side), ry: 2 + open * lerp(3.5, 4.5, side))
            ctx.fill(mouth, Palette.mouth)
        }

        // The lower bill drops when facing the viewer and swings on its hinge when turned sideways.
        let lowerFront = [pt(-8, -10), pt(-3.5, -9.5), pt(3.5, -9.5), pt(8, -10), pt(5, -13.4), pt(0, -14.2), pt(-5, -13.4)]
        let lowerSide = [pt(13, -8.5), pt(24, -9.5), pt(34, -9.5), pt(38, -11), pt(33, -13.8), pt(23, -14.3), pt(13, -13)]
        let hinge = pt(13, -10.5)
        let lower = zip(lowerFront, lowerSide).map { front, turned in
            lerp(front, turned, side).rotated(by: -open * degrees(24) * side, around: hinge) + pt(0, -open * 4.5 * (1 - side))
        }
        ctx.paint(Shape.blob(lower), fill: Palette.billShade)

        let upperFront = [pt(-11, -5.5), pt(-5, -2.6), pt(5, -2.6), pt(11, -5.5), pt(11, -8.5), pt(5, -11.4), pt(-5, -11.4), pt(-11, -8.5)]
        let upperSide = [pt(12, -1), pt(24, 0.8), pt(35, -0.5), pt(42, -4.5), pt(41, -8), pt(34, -10.5), pt(23, -11.2), pt(12, -11.5)]
        let upper = zip(upperFront, upperSide).map { lerp($0, $1, side) }
        ctx.paint(Shape.blob(upper), fill: Palette.bill)
    }
}
