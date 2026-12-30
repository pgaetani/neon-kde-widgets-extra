# Neon Visualizer

A live audio spectrum of whatever is playing, as bars, a wave or a ring.

![Neon Visualizer with a spectrum of segmented bars](../docs/images/visualizer.png)

Needs [cava](https://github.com/karlstav/cava) with PipeWire support, Python 3 (standard library only) and Qt WebSockets (`qt6-websockets` on Arch, `qml6-module-qtwebsockets` on Debian and Ubuntu). If one is missing the widget shows `NO SIGNAL` and which one, such as `// CAVA_MISSING`.

- **Shape and style:** bars, a smooth wave (both also mirrored) or a ring, each segmented, solid, as a thin line or with a gradient (the bar style in Appearance). Colors go from the neon to the accent color by loudness or by frequency.
- **Direction:** bars and waves can start from the bottom, top, left or right. Left and right suit a widget that is taller than it is wide, and vertical panels.
- **Sound:** follows the default output, or listens to one output or microphone of your choice. In stereo the bass is in the middle, with left and right on either side.
- **Power:** drawing stops during silence, and a lower frame rate or turning off the glow makes it lighter.

[stream.py](contents/code/stream.py) runs cava and passes the bar heights to the widget over a local connection that only it can use. No sound is stored or sent anywhere. The idea comes from [plasma-audio-visualizer](https://github.com/luisbocanegra/plasma-audio-visualizer) by luisbocanegra.

---

Part of [Neon KDE Widgets Extra](../README.md), which explains how to install it.
