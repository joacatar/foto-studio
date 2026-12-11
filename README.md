# Foto Estudio

An iPad app for a very young photographer (made for young kids: big icons and voice guidance). It brings photos in from a kid camera's microSD card and lets the child put shapes, filters, stickers and drawings on them, tell the story of a photo out loud, and print it as a black-and-white sticker on a Phomemo M02 or on any AirPrint printer.

- SwiftUI App Playground (`FotoEstudio.swiftpm`), iPad only, landscape, iOS 17+.
- Everything runs on the iPad, with no internet and no accounts: speech-to-text, the subject cut-out and the "¿Qué hay?" labels all use Apple's on-device frameworks.
- Spanish first, with English too. The full setup guide (in Spanish) is in [LEEME.md](LEEME.md).

To install it on your own iPad: open `FotoEstudio.swiftpm` in Xcode on a Mac, pick your Personal Team under Signing, connect the iPad and press Run. You can set the child's name in Zona de papás.

Phomemo printing uses the community-documented protocol (see vivier/phomemo-tools). It isn't affiliated with Phomemo or Apple.

## Design

The original design doc (written before the app was built) is in [docs/DESIGN.md](docs/DESIGN.md).
