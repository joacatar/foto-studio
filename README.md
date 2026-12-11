# Foto Estudio

An iPad app for very young photographers, with big icons and a voice that says every button's name. It brings photos in from a kid camera's microSD card and lets the child put shapes, filters, stickers and drawings on them, tell the story of a photo out loud, and print it as a black-and-white sticker on a Phomemo M02 or on any AirPrint printer.

- SwiftUI App Playground (`FotoEstudio.swiftpm`), iPad only, landscape, iOS 17+.
- Everything runs on the iPad, with no internet and no accounts: speech-to-text, the subject cut-out and the "¿Qué hay?" labels all use Apple's on-device frameworks.
- Spanish first, with English too. The full setup guide (in Spanish) is in [LEEME.md](LEEME.md).

To install it on your own iPad: open `FotoEstudio.swiftpm` in Xcode on a Mac, pick your Personal Team under Signing, connect the iPad and press Run. You can set the child's name in Zona de papás.

Phomemo printing uses the community-documented protocol (see vivier/phomemo-tools). It isn't affiliated with Phomemo or Apple.

## How it was made

It started as a design doc and a screen spec, written before any code, and the app was then built with AI agents (Claude Code) from those documents:

- [docs/DESIGN.md](docs/DESIGN.md): the v1 design (goals, what's out of scope, edits, printing, on-device AI, why iPad, build order).
- [docs/HARDWARE.md](docs/HARDWARE.md): hardware and setup (camera, card reader, printers, installing).
- [docs/SCREENS.md](docs/SCREENS.md): the 14 screens and the flow between them.
