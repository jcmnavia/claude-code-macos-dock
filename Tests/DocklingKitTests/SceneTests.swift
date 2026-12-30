import CoreGraphics
import Foundation
import Testing
@testable import DocklingKit

@Suite struct SceneTests {
    static let moments: [CGFloat] = stride(from: 0, to: 9, by: 0.37).map { $0 }

    @Test(arguments: Act.allCases) func everyActFitsTheCanvasAndAlwaysShowsSomething(_ act: Act) throws {
        for t in Self.moments {
            let bounds = try #require(Scene(act, t: t).render().inkBounds)
            #expect(bounds.minX > PixelCanvas.minX && bounds.maxX < PixelCanvas.maxX, "\(act) at \(t) is cut off at the side")
            #expect(bounds.maxY <= PixelCanvas.maxY)
        }
    }

    @Test(arguments: Act.pastimes) func pastimesActuallyMove(_ act: Act) {
        let pictures = Self.moments.map { Scene(act, t: $0).render() }
        #expect(zip(pictures, pictures.dropFirst()).contains { $0 != $1 })
    }

    @Test(arguments: Mascot.allCases) func everyMascotCanDoEveryAct(_ mascot: Mascot) {
        for act in Act.allCases { #expect(Scene(act, t: 1.3, mascot: mascot).render().inkBounds != nil) }
    }

    @Test func theCastIsLargeAndNoTwoLookAlike() {
        #expect(Mascot.allCases.count >= 20)
        #expect(Mascot.eightBit.count == 8)
        let portraits = Mascot.allCases.map { Scene(.stand, t: 0.1, mascot: $0).render() }
        for i in portraits.indices { for j in portraits.indices where i < j { #expect(portraits[i] != portraits[j]) } }
        #expect(Set(Mascot.allCases.map(\.name)).count == Mascot.allCases.count)
    }

    @Test func theSameSceneDrawsTheSamePicture() {
        #expect(Scene(.confetti, t: 1).render() == Scene(.confetti, t: 1).render())
    }

    @Test func travellingLeftFlipsThePicture() {
        #expect(Scene(.plane, t: 1, facing: -1).render() != Scene(.plane, t: 1, facing: 1).render())
        #expect(Scene(.coffee, t: 1, facing: -1).render() == Scene(.coffee, t: 1, facing: 1).render())
    }

    @Test(arguments: Act.pastimes) func extrasShow(_ act: Act) {
        for extra in act.extras { #expect(Scene(act, t: 1, extra: extra).render() != Scene(act, t: 1).render()) }
    }

    @Test func thereAreTwentyFourPastimes() {
        #expect(Act.pastimes.count == 24)
        #expect(Set(Act.pastimes.map(\.title)).count == 24)
    }
}

@Suite struct CustomMascotTests {
    func picture(_ size: Int, block: Int = 1) -> CGImage {
        let bitmap = Bitmap(size: PixelSize(width: size, height: size))
        bitmap.context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        bitmap.context.fill(CGRect(x: block, y: 0, width: size - 2 * block, height: size - block))
        return bitmap.makeImage()!
    }

    @Test func aSuppliedPictureTakesTheStage() throws {
        var scene = Scene(.stand, t: 0.1)
        scene.custom = try #require(CustomMascot(name: "Mine", open: picture(20)))
        let canvas = scene.render()
        #expect(canvas.at(0, 12) == ink(0xFF0000))
        #expect(canvas != Scene(.stand, t: 0.1).render())
    }

    @Test func enlargedArtIsBroughtBackToTheGrid() throws {
        let mascot = try #require(CustomMascot(name: "Big", open: picture(640, block: 20)))
        #expect(mascot.width <= CustomMascot.largest && mascot.height <= CustomMascot.largest)
    }

    @Test func anEmptyPictureIsRefused() {
        #expect(CustomMascot(name: "Nothing", open: Bitmap(size: PixelSize(width: 8, height: 8)).makeImage()!) == nil)
    }
}
