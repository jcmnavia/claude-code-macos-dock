import CoreGraphics

public enum Wing: Sendable {
    /// The wing on the viewer's side when the mascot is turned sideways.
    case near
    case far
}

/// Everything that can move on the mascot. Acts produce a pose every frame and the rig draws it.
///
/// Positions are in the rig frame: origin on the ground between the feet, y up, and the mascot facing +x.
/// Every field is a number or a point so that two poses can always be blended.
public struct Pose: Sendable, Equatable {
    /// -1 turned to the left, 0 facing the viewer, 1 turned to the right.
    public var yaw: CGFloat = 1
    /// Height of the whole mascot above the ground, feet included. Use it for jumps.
    public var lift: CGFloat = 0
    /// Raises or lowers the body on its legs while the feet stay planted. Use it for steps and bounces.
    public var bob: CGFloat = 0
    /// Forward lean in radians.
    public var lean: CGFloat = 0
    /// Negative squashes the body short and wide, positive stretches it tall and thin.
    public var squash: CGFloat = 0
    /// 0 standing, 1 sitting on the ground.
    public var sit: CGFloat = 0

    /// Radians. Positive lifts the beak.
    public var headTilt: CGFloat = 0
    public var headOffset: CGPoint = .zero
    /// Where the eyes point, -1...1 on each axis.
    public var look: CGPoint = .zero
    /// 1 open, 0 closed.
    public var eyeOpen: CGFloat = 1
    /// When the eyes are closed: 0 draws sleepy lids, 1 draws happy arcs.
    public var eyeHappy: CGFloat = 0
    /// Enlarges the eyes for surprise.
    public var eyeWide: CGFloat = 0
    public var beakOpen: CGFloat = 0
    public var blush: CGFloat = 0.6
    /// Sideways sway of the tuft on the head.
    public var tuft: CGFloat = 0

    /// Radians away from resting at the side. Positive swings the wing forward and up.
    public var wingNear: CGFloat = 0
    /// Length multiplier. 1 is the natural length.
    public var wingNearReach: CGFloat = 1
    public var wingFar: CGFloat = 0
    public var wingFarReach: CGFloat = 1

    /// Offset of each foot from where it stands.
    public var footNear: CGPoint = .zero
    /// Radians. Positive lifts the toes.
    public var footNearTilt: CGFloat = 0
    public var footFar: CGPoint = .zero
    public var footFarTilt: CGFloat = 0

    /// Tail wag in radians.
    public var tail: CGFloat = 0

    public init() {}

    public static let neutral = Pose()

    // Key paths are immutable values; sharing these arrays between threads is safe.
    public nonisolated(unsafe) static let scalarFields: [WritableKeyPath<Pose, CGFloat>] = [
        \.yaw, \.lift, \.bob, \.lean, \.squash, \.sit,
        \.headTilt, \.eyeOpen, \.eyeHappy, \.eyeWide, \.beakOpen, \.blush, \.tuft,
        \.wingNear, \.wingNearReach, \.wingFar, \.wingFarReach,
        \.footNearTilt, \.footFarTilt, \.tail,
    ]

    public nonisolated(unsafe) static let pointFields: [WritableKeyPath<Pose, CGPoint>] = [
        \.headOffset, \.look, \.footNear, \.footFar,
    ]

    /// Blends two poses. `t` of 0 gives `a` and 1 gives `b`.
    public static func lerp(_ a: Pose, _ b: Pose, _ t: CGFloat) -> Pose {
        if t <= 0 { return a }
        if t >= 1 { return b }
        var out = a
        for field in scalarFields { out[keyPath: field] = DocklingKit.lerp(a[keyPath: field], b[keyPath: field], t) }
        for field in pointFields { out[keyPath: field] = DocklingKit.lerp(a[keyPath: field], b[keyPath: field], t) }
        return out
    }

    /// Aims a wing so its tip lands on `target` (rig frame), stretching or shortening it within limits.
    /// Set the body fields (lift, bob, lean, squash, sit, yaw) first: the shoulder moves with them.
    public mutating func pointWing(_ wing: Wing, at target: CGPoint) {
        let rig = Rig(pose: self)
        let inBody = target.applying(rig.bodyToRig.inverted())
        let offset = inBody - rig.shoulder(wing)
        let reach = clamp(offset.length / Rig.handDistance, Rig.reachLimits.lowerBound, Rig.reachLimits.upperBound)
        let angle = offset.angle
        switch wing {
        case .near:
            wingNear = Pose.forwardAngle(angle - rig.restAngle(.near))
            wingNearReach = reach
        case .far:
            // The far wing mirrors the near one when facing the viewer and matches it when turned sideways.
            wingFar = rig.side < 0.5
                ? Pose.forwardAngle(Rig.farRestFront - angle)
                : Pose.forwardAngle(angle - Rig.farRestSide)
            wingFarReach = reach
        }
    }

    /// Wraps an angle so wings prefer swinging forward (through the front) over swinging backward.
    static func forwardAngle(_ radians: CGFloat) -> CGFloat {
        wrap(radians + .pi / 2, 2 * .pi) - .pi / 2
    }
}
