import CoreGraphics
import Testing
@testable import DocklingKit

/// Numbers in these tests were measured on a real Mac: 1728x1117 screen, Dock at the bottom,
/// tile size 40, eleven items and one separator.
@Suite struct DockLayoutTests {
    let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    let visible = CGRect(x: 0, y: 60, width: 1728, height: 1024)

    @Test func estimateMatchesTheMeasuredDockWidthAndPosition() {
        let dock = DockLayout.estimate(screenFrame: screen, visibleFrame: visible, tileSize: 40, itemCount: 11, separatorCount: 1)
        #expect(dock.edge == .bottom)
        #expect(dock.isHidden == false)
        #expect(abs(dock.bar.width - 486) < 0.5)
        #expect(abs(dock.bar.minX - 621) < 0.5)
    }

    @Test func estimatePutsTheTopOfTheBarJustBelowTheVisibleFrame() {
        let dock = DockLayout.estimate(screenFrame: screen, visibleFrame: visible, tileSize: 40, itemCount: 11, separatorCount: 1)
        #expect(dock.bar.maxY == 59)
    }

    @Test func estimateNeverGrowsWiderThanTheScreen() {
        let dock = DockLayout.estimate(screenFrame: screen, visibleFrame: visible, tileSize: 40, itemCount: 200, separatorCount: 1)
        #expect(dock.bar.minX >= screen.minX)
        #expect(dock.bar.maxX <= screen.maxX)
    }

    @Test func estimateTreatsAnUninsetBottomAsAHiddenDock() {
        let noInset = CGRect(x: 0, y: 0, width: 1728, height: 1084)
        let dock = DockLayout.estimate(screenFrame: screen, visibleFrame: noInset, tileSize: 40, itemCount: 11, separatorCount: 1)
        #expect(dock.isHidden)
    }

    @Test func estimateDetectsADockOnTheLeft() {
        let leftDock = CGRect(x: 60, y: 0, width: 1668, height: 1084)
        let dock = DockLayout.estimate(screenFrame: screen, visibleFrame: leftDock, tileSize: 40, itemCount: 11, separatorCount: 1)
        #expect(dock.edge == .left)
    }

    @Test func estimateDetectsADockOnTheRight() {
        let rightDock = CGRect(x: 0, y: 0, width: 1668, height: 1084)
        let dock = DockLayout.estimate(screenFrame: screen, visibleFrame: rightDock, tileSize: 40, itemCount: 11, separatorCount: 1)
        #expect(dock.edge == .right)
    }

    @Test func accessibilityFrameIsFlippedIntoBottomLeftCoordinates() {
        // Accessibility reports a top-left origin with y growing downward.
        let dock = DockLayout.fromAccessibility(
            listOrigin: CGPoint(x: 621, y: 1058), listSize: CGSize(width: 486, height: 54),
            primaryScreenHeight: 1117, screenFrame: screen)
        #expect(dock.bar == CGRect(x: 621, y: 5, width: 486, height: 54))
        #expect(dock.edge == .bottom)
        #expect(dock.isHidden == false)
    }

    @Test func accessibilityFrameBelowTheScreenMeansTheDockIsHidden() {
        // Measured while a full-screen app was in front: the Dock slides off the bottom edge.
        let dock = DockLayout.fromAccessibility(
            listOrigin: CGPoint(x: 621, y: 1117), listSize: CGSize(width: 486, height: 54),
            primaryScreenHeight: 1117, screenFrame: screen)
        #expect(dock.isHidden)
    }

    @Test func accessibilityFrameTallerThanWideIsASideDock() {
        let dock = DockLayout.fromAccessibility(
            listOrigin: CGPoint(x: 5, y: 300), listSize: CGSize(width: 54, height: 486),
            primaryScreenHeight: 1117, screenFrame: screen)
        #expect(dock.edge == .left)
    }

    @Test func itemCountAddsFinderTrashAndRunningAppsThatAreNotKeptInTheDock() {
        let count = DockLayout.itemCount(
            persistentApps: ["a", "b", "c"], runningApps: ["com.apple.finder", "b", "x"],
            persistentOthers: 2, recentApps: [], showRecents: false)
        // Finder + a, b, c + x, then 2 folders + Trash
        #expect(count.items == 8)
        #expect(count.separators == 1)
    }

    @Test func itemCountAddsASeparatedRecentsSectionWhenEnabled() {
        let count = DockLayout.itemCount(
            persistentApps: ["a"], runningApps: ["com.apple.finder"],
            persistentOthers: 0, recentApps: ["r1", "a", "r2"], showRecents: true)
        // Finder + a, then r1 + r2, then Trash
        #expect(count.items == 5)
        #expect(count.separators == 2)
    }
}

@Suite struct GroundTests {
    let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    let visible = CGRect(x: 0, y: 60, width: 1728, height: 1024)

    @Test func theMascotStandsOnTopOfAVisibleBottomDock() {
        let dock = DockMetrics(edge: .bottom, bar: CGRect(x: 621, y: 5, width: 486, height: 54), isHidden: false, source: .accessibility)
        let ground = Ground.make(dock: dock, screenFrame: screen, visibleFrame: visible, margin: 30)
        #expect(ground.y == 59)
        #expect(ground.xRange == 651...1077)
        #expect(ground.isOnDock)
    }

    @Test func anEstimatedDockGetsAnExtraSafetyMargin() {
        let exact = DockMetrics(edge: .bottom, bar: CGRect(x: 621, y: 5, width: 486, height: 54), isHidden: false, source: .accessibility)
        var guessed = exact
        guessed.source = .estimate
        let a = Ground.make(dock: exact, screenFrame: screen, visibleFrame: visible, margin: 30)
        let b = Ground.make(dock: guessed, screenFrame: screen, visibleFrame: visible, margin: 30)
        #expect(b.xRange.lowerBound > a.xRange.lowerBound)
        #expect(b.xRange.upperBound < a.xRange.upperBound)
    }

    @Test func aHiddenDockMeansWalkingAlongTheBottomOfTheScreen() {
        let dock = DockMetrics(edge: .bottom, bar: CGRect(x: 621, y: -54, width: 486, height: 54), isHidden: true, source: .accessibility)
        let ground = Ground.make(dock: dock, screenFrame: screen, visibleFrame: visible, margin: 30)
        #expect(ground.y == 0)
        #expect(ground.xRange == 30...1698)
        #expect(ground.isOnDock == false)
    }

    @Test func aSideDockMeansWalkingAlongTheBottomBesideIt() {
        let leftVisible = CGRect(x: 60, y: 0, width: 1668, height: 1084)
        let dock = DockMetrics(edge: .left, bar: CGRect(x: 5, y: 300, width: 54, height: 486), isHidden: false, source: .accessibility)
        let ground = Ground.make(dock: dock, screenFrame: screen, visibleFrame: leftVisible, margin: 30)
        #expect(ground.y == 0)
        #expect(ground.xRange == 90...1698)
    }

    @Test func aDockTooNarrowForTheMarginCollapsesToItsCentre() {
        let dock = DockMetrics(edge: .bottom, bar: CGRect(x: 800, y: 5, width: 40, height: 54), isHidden: false, source: .accessibility)
        let ground = Ground.make(dock: dock, screenFrame: screen, visibleFrame: visible, margin: 30)
        #expect(ground.xRange == 820...820)
    }
}

@Suite struct StageGeometryTests {
    let geometry = StageGeometry(
        stageFrame: CGRect(x: 100, y: 0, width: 1728, height: 500),
        ground: Ground(y: 59, xRange: 751...1177, isOnDock: true),
        scale: 0.5)

    @Test func theGroundLineIsWorldHeightZero() {
        #expect(geometry.worldToScreen(CGPoint(x: 0, y: 0)) == CGPoint(x: 100, y: 59))
    }

    @Test func worldUnitsAreScaledIntoPoints() {
        #expect(geometry.worldToScreen(CGPoint(x: 200, y: 100)) == CGPoint(x: 200, y: 109))
    }

    @Test func screenAndWorldRoundTrip() {
        let p = CGPoint(x: 333.25, y: 81.5)
        let back = geometry.worldToScreen(geometry.screenToWorld(p))
        #expect(abs(back.x - p.x) < 1e-9 && abs(back.y - p.y) < 1e-9)
    }

    @Test func theWalkRangeIsExpressedInWorldUnits() {
        #expect(geometry.walkRange == 1302...2154)
    }

    @Test func theWorldSpansTheWholeStage() {
        #expect(geometry.worldWidth == 3456)
        #expect(geometry.skyHeight == 882)   // (500 - 59) / 0.5
    }
}

@Suite struct CanvasPlacementTests {
    let geometry = StageGeometry(
        stageFrame: CGRect(x: 0, y: 0, width: 1728, height: 500),
        ground: Ground(y: 59, xRange: 651...1077, isOnDock: true),
        scale: 0.7)

    @Test func theCanvasOriginLandsOnWholePixels() {
        let p = CanvasPlacement(worldRect: CGRect(x: 1003.37, y: -30.2, width: 300, height: 260), geometry: geometry, backingScale: 2)
        #expect(p.originPixels.x == p.originPixels.x.rounded())
        #expect(p.originPixels.y == p.originPixels.y.rounded())
    }

    @Test func drawingStaysPixelExactWhereverTheCanvasIsSnapped() {
        // A world point must land on the same stage pixel no matter how the canvas origin was rounded.
        let world = CGPoint(x: 1100.123, y: 45.678)
        for offset in stride(from: CGFloat(0), to: 3, by: 0.37) {
            let p = CanvasPlacement(worldRect: CGRect(x: 1003 + offset, y: -30, width: 300, height: 260), geometry: geometry, backingScale: 2)
            let inCanvas = world.applying(p.worldToCanvas)
            let stagePixel = CGPoint(x: p.originPixels.x + inCanvas.x, y: p.originPixels.y + inCanvas.y)
            let expected = CGPoint(x: world.x * 0.7 * 2, y: (59 + world.y * 0.7) * 2)
            #expect(abs(stagePixel.x - expected.x) < 1e-6)
            #expect(abs(stagePixel.y - expected.y) < 1e-6)
        }
    }

    @Test func theCanvasIsBigEnoughForTheWholeWorldRect() {
        let rect = CGRect(x: 1003.37, y: -30.2, width: 300, height: 260)
        let p = CanvasPlacement(worldRect: rect, geometry: geometry, backingScale: 2)
        let topRight = CGPoint(x: rect.maxX, y: rect.maxY).applying(p.worldToCanvas)
        let bottomLeft = rect.origin.applying(p.worldToCanvas)
        #expect(bottomLeft.x >= 0 && bottomLeft.y >= 0)
        #expect(topRight.x <= CGFloat(p.pixelSize.width) && topRight.y <= CGFloat(p.pixelSize.height))
    }

    @Test func theCanvasSizeDoesNotChangeAsItSlides() {
        let sizes = Set(stride(from: CGFloat(0), to: 5, by: 0.13).map { offset in
            let p = CanvasPlacement(worldRect: CGRect(x: 900 + offset, y: -30 + offset, width: 300, height: 260), geometry: geometry, backingScale: 2)
            return "\(p.pixelSize.width)x\(p.pixelSize.height)"
        })
        #expect(sizes.count == 1)
    }

    @Test func theLayerFrameIsInStagePoints() {
        let p = CanvasPlacement(worldRect: CGRect(x: 1000, y: 0, width: 300, height: 200), geometry: geometry, backingScale: 2)
        #expect(p.frameInStage.origin == CGPoint(x: 700, y: 59))
        #expect(p.frameInStage.width == CGFloat(p.pixelSize.width) / 2)
    }
}
