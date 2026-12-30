import CoreGraphics
import Testing
@testable import DocklingKit

@Suite struct EaseTests {
    static let all: [Ease] = [
        .linear, .inQuad, .outQuad, .inOutQuad, .inCubic, .outCubic, .inOutCubic,
        .inOutSine, .outBack, .inBack, .outElastic, .outBounce,
    ]

    @Test(arguments: all) func startsAtZeroAndEndsAtOne(_ ease: Ease) {
        #expect(abs(ease(0)) < 1e-9)
        #expect(abs(ease(1) - 1) < 1e-9)
    }

    @Test(arguments: all) func clampsInputOutsideTheUnitRange(_ ease: Ease) {
        #expect(abs(ease(-3)) < 1e-9)
        #expect(abs(ease(4) - 1) < 1e-9)
    }

    @Test(arguments: [Ease.linear, .inQuad, .outQuad, .inOutQuad, .inCubic, .outCubic, .inOutCubic, .inOutSine, .outBounce])
    func nonOvershootingCurvesNeverLeaveTheUnitRange(_ ease: Ease) {
        for i in 0...100 {
            let v = ease(CGFloat(i) / 100)
            #expect(v >= -1e-9 && v <= 1 + 1e-9)
        }
    }

    @Test func outBackOvershootsPastTheTarget() {
        let peak = (0...100).map { Ease.outBack(CGFloat($0) / 100) }.max()!
        #expect(peak > 1.05)
    }

    @Test func inBackDipsBelowTheStart() {
        let trough = (0...100).map { Ease.inBack(CGFloat($0) / 100) }.min()!
        #expect(trough < -0.05)
    }

    @Test(arguments: [Ease.inOutQuad, .inOutCubic, .inOutSine]) func inOutCurvesCrossTheMidpoint(_ ease: Ease) {
        #expect(abs(ease(0.5) - 0.5) < 1e-9)
    }

    @Test func stepHoldsUntilTheEnd() {
        #expect(Ease.step(0.99) == 0)
        #expect(Ease.step(1) == 1)
    }
}

@Suite struct TrackTests {
    @Test func holdsTheFirstValueBeforeTheFirstKey() {
        let track = Track([(1, 5), (2, 9)], ease: .linear)
        #expect(track(0) == 5)
    }

    @Test func holdsTheLastValueAfterTheLastKey() {
        let track = Track([(1, 5), (2, 9)], ease: .linear)
        #expect(track(10) == 9)
    }

    @Test func interpolatesLinearlyBetweenKeys() {
        let track = Track([(0, 0), (2, 10), (4, 0)], ease: .linear)
        #expect(abs(track(1) - 5) < 1e-9)
        #expect(abs(track(3) - 5) < 1e-9)
    }

    @Test func usesTheEasingOfTheKeyBeingApproached() {
        let track = Track(keys: [Key(0, 0), Key(1, 1, .inQuad), Key(2, 0, .linear)])
        #expect(abs(track(0.5) - 0.25) < 1e-9)   // inQuad on the way up
        #expect(abs(track(1.5) - 0.5) < 1e-9)    // linear on the way down
    }

    @Test func sortsKeysGivenOutOfOrder() {
        let track = Track([(2, 10), (0, 0)], ease: .linear)
        #expect(abs(track(1) - 5) < 1e-9)
    }

    @Test func reportsItsDuration() {
        #expect(Track([(0.5, 0), (3, 1)]).duration == 3)
    }

    @Test func loopsByWrappingTime() {
        let track = Track([(0, 0), (1, 10), (2, 0)], ease: .linear)
        #expect(abs(track.looped(2.5) - 5) < 1e-9)
        #expect(abs(track.looped(-0.5) - 5) < 1e-9)
    }

    @Test func aSingleKeyIsAConstant() {
        #expect(Track([(1, 7)])(0) == 7)
        #expect(Track([(1, 7)])(99) == 7)
    }
}

@Suite struct MathTests {
    @Test func lerpHitsBothEnds() {
        #expect(lerp(2, 10, 0) == 2)
        #expect(lerp(2, 10, 1) == 10)
        #expect(lerp(2, 10, 0.25) == 4)
    }

    @Test func remapScalesBetweenRangesAndClamps() {
        #expect(remap(5, 0, 10, 100, 200) == 150)
        #expect(remap(-5, 0, 10, 100, 200) == 100)
        #expect(remap(50, 0, 10, 100, 200) == 200)
    }

    @Test func remapHandlesAnInvertedOutputRange() {
        #expect(remap(2.5, 0, 10, 1, 0) == 0.75)
    }

    @Test func pulseRisesHoldsAndFalls() {
        // starts at 1s, 0.5s attack, holds 2s, 0.5s release
        #expect(pulse(0.5, start: 1, attack: 0.5, hold: 2, release: 0.5) == 0)
        #expect(pulse(2, start: 1, attack: 0.5, hold: 2, release: 0.5) == 1)
        #expect(pulse(5, start: 1, attack: 0.5, hold: 2, release: 0.5) == 0)
        let rising = pulse(1.25, start: 1, attack: 0.5, hold: 2, release: 0.5)
        #expect(rising > 0 && rising < 1)
    }

    @Test func approachIsFrameRateIndependent() {
        let oneStep = approach(0, 10, rate: 4, dt: 0.1)
        var twoSteps: CGFloat = 0
        twoSteps = approach(twoSteps, 10, rate: 4, dt: 0.05)
        twoSteps = approach(twoSteps, 10, rate: 4, dt: 0.05)
        #expect(abs(oneStep - twoSteps) < 1e-9)
        #expect(oneStep > 0 && oneStep < 10)
    }

    @Test func wrapKeepsValuesInsideThePeriod() {
        #expect(abs(wrap(2.5, 2) - 0.5) < 1e-9)
        #expect(abs(wrap(-0.5, 2) - 1.5) < 1e-9)
    }

    @Test func pointArithmetic() {
        let p = CGPoint(x: 1, y: 2) + CGPoint(x: 3, y: 4) * 2
        #expect(p == CGPoint(x: 7, y: 10))
        #expect(abs(CGPoint(x: 3, y: 4).length - 5) < 1e-9)
    }

    @Test func rotatingAPointAQuarterTurnCounterClockwise() {
        let p = CGPoint(x: 1, y: 0).rotated(by: .pi / 2)
        #expect(abs(p.x) < 1e-9 && abs(p.y - 1) < 1e-9)
    }
}

@Suite struct RandTests {
    @Test func theSameSeedGivesTheSameSequence() {
        var a = Rand(seed: 42), b = Rand(seed: 42)
        for _ in 0..<50 { #expect(a.unit() == b.unit()) }
    }

    @Test func differentSeedsDiverge() {
        var a = Rand(seed: 1), b = Rand(seed: 2)
        let same = (0..<20).filter { _ in a.unit() == b.unit() }.count
        #expect(same < 3)
    }

    @Test func unitStaysInTheHalfOpenRange() {
        var r = Rand(seed: 7)
        for _ in 0..<2000 {
            let v = r.unit()
            #expect(v >= 0 && v < 1)
        }
    }

    @Test func rangeStaysInsideItsBounds() {
        var r = Rand(seed: 9)
        for _ in 0..<500 {
            let v = r.range(3...5)
            #expect(v >= 3 && v <= 5)
        }
    }

    @Test func unitIsRoughlyUniform() {
        var r = Rand(seed: 3)
        let mean = (0..<4000).map { _ in r.unit() }.reduce(0, +) / 4000
        #expect(abs(mean - 0.5) < 0.03)
    }

    @Test func weightedNeverPicksAZeroWeightEntry() {
        var r = Rand(seed: 11)
        for _ in 0..<300 {
            #expect(r.weighted([("never", 0), ("always", 1)]) == "always")
        }
    }

    @Test func weightedReturnsNilWhenNothingIsEligible() {
        var r = Rand(seed: 11)
        #expect(r.weighted([("a", 0), ("b", 0)]) == nil)
        #expect(r.weighted([(String, CGFloat)]()) == nil)
    }

    @Test func weightedFollowsTheWeights() {
        var r = Rand(seed: 5)
        let heavy = (0..<2000).filter { _ in r.weighted([("light", 1), ("heavy", 9)]) == "heavy" }.count
        #expect(heavy > 1700 && heavy < 1900)
    }
}

@Suite struct NoiseTests {
    @Test func isDeterministicAndBounded() {
        for i in 0..<400 {
            let x = CGFloat(i) * 0.137
            let v = noise1(x, seed: 3)
            #expect(v == noise1(x, seed: 3))
            #expect(v >= -1 && v <= 1)
        }
    }

    @Test func isContinuous() {
        for i in 0..<400 {
            let x = CGFloat(i) * 0.173
            #expect(abs(noise1(x + 0.001, seed: 1) - noise1(x, seed: 1)) < 0.02)
        }
    }

    @Test func actuallyVaries() {
        let values = (0..<200).map { noise1(CGFloat($0) * 0.31, seed: 2) }
        #expect(values.max()! - values.min()! > 0.8)
    }
}
