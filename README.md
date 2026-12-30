# Dockling

A small pixel-art mascot that lives on your macOS Dock. It types, skateboards, drinks coffee, flies a plane, naps, and
acts out what Claude Code is doing.

> Independent and unofficial. Not made, endorsed or supported by Anthropic. See [NOTICE.md](NOTICE.md).

![Tully the turnip riding a skateboard](docs/images/skateboard.gif)
![Tully typing beside a monitor while Claude Code works](docs/images/claude-working.gif)

![All 24 mascots](docs/images/cast.png)

## Run it

    git clone https://github.com/jcmnavia/claude-code-macos-dock.git
    cd claude-code-macos-dock
    Scripts/build-app.sh
    open build/Dockling.app

Needs macOS 14 and Xcode. Use the icon in the menu bar, or right-click the mascot.

- **Mascot:** 24 originals (16 pixel art, 8 in 8-bit), or your own PNG through *Add Your Own…*
- **Do:** pick one of 24 activities to repeat, or *Surprise Me* to shuffle them
- **Click** it to say hello, **drag** it to carry it somewhere else
- It hides while a full-screen app covers the Dock, unless *Show in Full Screen* is on

## Connect Claude Code

Choose *Connect to Claude Code…* in the menu and run the two commands it shows. Then:

| Claude Code | The mascot |
|---|---|
| Thinking | Ponders under a thought bubble |
| Commands, edits, reading, the web | Works beside a monitor showing that kind of work |
| Subagents | An 8-bit helper for each, up to five |
| Compacting | Jumps on a stack of paper until it is flat |
| Waiting for you | Holds up a question sign |
| Finished, failed, out of usage | Celebrates, gets rained on, falls asleep at the laptop |

The hook passes on the kind of event, the tool's name and the session's and agent's ids, over a socket on this Mac. It never passes on what you
or Claude write.

## Develop

    swift test
    swift run dockling-preview cast          # every mascot, to preview-out/
    swift run dockling-preview acts --only plane,kite
    swift run dockling-preview gif --only skateboard

`DocklingKit` holds the drawing, the acts, the director and the Claude Code tracking, with no AppKit. `Dockling` is the
app, `DocklingHook` the hook, and `Plugin` the Claude Code plugin. The earlier vector duckling is still in
`DocklingKit/Mascot`; only its preview and tests use it.

## Licence

[MIT](LICENSE). Credits are in [NOTICE.md](NOTICE.md).
