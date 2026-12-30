import CoreGraphics
import DocklingKit

/// The mascot in a spread of poses: every angle, the expressions, and the body controls.
func rigSheet(style: Sheet.Style) -> Sheet {
    var sheet = Sheet(columns: 6, cell: PixelSize(width: 210, height: 200), scale: 1.3, style: style)

    func add(_ label: String, _ configure: (inout Pose) -> Void) {
        var pose = Pose.neutral
        configure(&pose)
        sheet.add(label) { Rig(pose: pose).draw(in: $0) }
    }

    for yaw in [1, 0.66, 0.33, 0, -0.5, -1] as [CGFloat] {
        add("yaw \(yaw)") { $0.yaw = yaw }
    }

    add("blink") { $0.eyeOpen = 0 }
    add("happy") { $0.eyeOpen = 0; $0.eyeHappy = 1 }
    add("beak open") { $0.beakOpen = 1 }
    add("wide") { $0.eyeWide = 1 }
    add("look up-right") { $0.look = pt(1, 1) }
    add("head tilt") { $0.headTilt = 0.3 }

    add("front") { $0.yaw = 0 }
    add("front blink") { $0.yaw = 0; $0.eyeOpen = 0 }
    add("front happy open") { $0.yaw = 0; $0.eyeOpen = 0; $0.eyeHappy = 1; $0.beakOpen = 1 }
    add("front sit") { $0.yaw = 0; $0.sit = 1 }
    add("front wings in") {
        $0.yaw = 0
        $0.pointWing(.near, at: pt(-4, 40))
        $0.pointWing(.far, at: pt(4, 40))
    }
    add("front look left") { $0.yaw = 0; $0.look = pt(-1, 0) }

    add("sit") { $0.sit = 1 }
    add("lean") { $0.lean = 0.25 }
    add("squash") { $0.squash = -0.2 }
    add("stretch") { $0.squash = 0.2 }
    add("lift") { $0.lift = 20 }
    add("wings forward") {
        $0.pointWing(.near, at: pt(34, 30))
        $0.pointWing(.far, at: pt(38, 24))
    }
    return sheet
}
