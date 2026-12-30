# Dockling: design

Approved 2026-12-29 (native app).

## Intent

A small character that lives on top of the macOS Dock and keeps doing charming things: typing, skateboarding,
blowing bubbles, drinking coffee, flying a plane and more. It is there to be fun to glance at, not to demand attention.

**Changed since approval, at the user's request:** pixel art instead of the smooth duckling, a cast of 24 original
mascots (16 detailed, 8 in an 8-bit style) starting with Tully the turnip, pictures supplied by the user as extra
mascots, and acting out Claude Code moved into the first version, inspired by busy-clawd. No third-party character,
artwork or animation code is used.

## Goals

- The mascot stands on the real top edge of the Dock and stays within its width.
- 24 acts, each a readable loop with its own prop, with walking and idling in between.
- Acts can be layered where it makes sense (coffee while typing, headphones on the skateboard, bubbles from the plane).
- A menu bar icon: choose an act, shuffle, pause, size, launch at login, quit.
- Clicks pass through everywhere except on the mascot.

## Non-goals (first version)

- Sound, several mascots at once, Windows or Linux, App Store distribution.

## Anti-goals

- Blocking clicks on the Dock or on windows behind the stage.
- Noticeable CPU use while idle, or any animation while the screen is asleep.
- Requiring a permission to work. Accessibility access only makes the Dock position exact.

## Acts

| Group | Acts |
|---|---|
| Work | typing, reading, thinking, painting |
| Snacks | coffee, ramen, ice cream |
| Ride | skateboard, scooter, plane, balloon, rocket |
| Play | bubbles, guitar, headphones dance, juggling, kite, fishing |
| Sport | dumbbells, jump rope |
| Mood | nap, confetti, flag wave, umbrella in the rain |

## Approaches

1. **Native Swift app (picked).** Transparent non-activating panel above the Dock, drawing with Core Graphics. Reuses
   the existing rig, Dock measuring and tests; light on resources.
2. Web animation in a window. Closer to the GSAP article, but heavier and discards the existing code.
3. WidgetKit widget. Ruled out: widgets cannot animate continuously or sit on the Dock.

## Structure

- `DocklingKit` (no AppKit): rig, poses, props, acts, and the director that picks acts and blends between them.
  An act is a pure function of time and world, so the app, the preview tool and the tests all run the same code.
- `Dockling`: the app. Stage window, Dock tracking, display timer, menu bar, preferences.
- `DocklingPreview`: renders contact sheets of every act to PNG for visual checks.

## Behaviour details

- Motion: anticipation before jumps, ease-out up and ease-in down, overshoot on landing, varied holds instead of an
  even rate, blinking at irregular intervals.
- Every act eases in from and back to a neutral standing pose, so any act can follow any other.
- Auto-hidden or side Dock: the mascot stands on the bottom edge of the screen. Full-screen app: it hides, unless
  Show in Full Screen is on.
- Reduce Motion: the mascot stays in place, with travelling and flying acts left out of the shuffle.

## Verification

Unit tests for the director and for invariants of every act (finite values, stays in bounds, starts and ends neutral),
contact sheets checked by eye, and a run of the real app on this Mac with a screenshot.
