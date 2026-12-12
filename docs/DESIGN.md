# Foto Estudio: first version design

Written November 2026, before any code.

> **Note:** This is the original design written before the app was built; the shipped app differs in places (e.g., Phomemo thermal printer support). A few differences visible in this repo:
>
> - **Thermal printer.** The design listed a Bluetooth thermal sticker printer as an optional later add-on. The shipped app supports the Phomemo M02 directly over Bluetooth, and the Print screen offers three choices: Sticker (Phomemo), color sheet, or black-and-white sheet.
> - **Card import.** The design planned to use ImageCaptureCore to notice the card and import automatically. The shipped app uses the Files picker (`UIDocumentPickerViewController`) instead: a parent picks the card once, and after that the app recognizes it when it is inserted.
> - **Grown-up gate.** The design used "press and hold two corners for 3 seconds." In the shipped app, a grown-up holds one of the dashed corners for 3 seconds, then holds the two big circles at the same time for 3 seconds.
> - **Pinch.** The design said "tap, don't pinch." The shipped app also lets stickers be resized with a two-finger pinch and rotated with two fingers, alongside the + and − buttons.

## Summary

Foto Estudio v1 is an iPad app, in Spanish first, for young kids who love taking pictures: the child sees the photos from their kid camera, decorates them with a few big-icon tools, and prints them in color or black and white on any ordinary home printer. Everything works offline and the tablet runs only this app.

**What v1 must get right:**

- The whole loop (pick, decorate, print) works with big icons and voice, an interface designed for young kids.
- Nothing the child does can lose a photo or break the tablet. Every edit is a copy, and undo is always one tap away.
- The child brings in and prints their own photos; a parent sets the limits and settings.

**Not in v1:** sharing online, accounts, video, multiple kids.

## Hardware and getting photos in

Photos travel: camera's microSD card, into a small USB-C card reader, plugged into the tablet. The child swaps the card on their own with a picture guide, and the app copies new photos into its own gallery automatically. The card is never edited, so nothing on it can be lost.

| Piece | What to look for | Why |
|---|---|---|
| Kid camera | Saves normal JPG photos to a removable microSD card | Some cheap kid cameras keep photos in internal memory or an odd format. Most use microSD + JPG, but check before buying. |
| Card reader | USB-C microSD reader, about 10 dollars | The iPad Air's USB-C port reads card readers out of the box. |
| Tablet | An iPad Air (USB-C), in a sturdy kid case | Fast enough for every feature here, and great for printing and locking. |
| Printer | Any cheap Wi-Fi home printer with AirPrint, color or black and white. No special model; an ink-tank printer such as the Canon PIXMA G3270 keeps prints cheap. | AirPrint is built into nearly every Wi-Fi printer from HP, Canon, Epson and Brother sold in recent years. |
| Computer to build on | A Mac, with Xcode (free) | Required to build iPad apps. |

**About printers:**

- **Cheap prints.** An ink-tank printer (refillable bottles) has the lowest cost per page for both color and black and white; a basic inkjet is cheapest to buy. Either works, since the app doesn't care which.
- **The app picks the settings.** Color or grayscale, paper size, fit to page with a white border: the app fills these in so the grown-up only taps Print.
- **Optional fun add-on later.** A Bluetooth thermal sticker printer (like a Phomemo M02S) can be added as a second, ink-free printer for stickers and coloring strips.

Easier alternative to the card reader: plugging the camera itself into the tablet with a USB cable, if the camera shows up as a USB drive (many do, depending on the model).

## Screens

Five screens, and the child uses four of them: adding photos from the card, the gallery, the studio, and the print screen. The parent area sits behind a grown-up gate.

Everything in the child's part of the app works by pictures and voice; only settings go through a grown-up.

| Screen | What the child sees | What the child can do |
|---|---|---|
| 1. Add photos | A big animated picture guide in 3 steps: take the card out of the camera, push it into the reader on the tablet, watch new photos fly into the gallery | Follow the steps. The app notices the card, imports new photos by itself, then shows a happy "done, card back in the camera!" picture. |
| 2. My Photos | A grid of big thumbnails, 3 across, newest first; a star on favorites | Tap a photo to open it in the studio; scroll. |
| 3. Studio | The photo large in the middle; 6 big tool buttons along the bottom; a big Undo and a Home button always visible | Decorate the photo; tap the printer button to go to print. |
| 4. Print | The decorated photo, two giant buttons: a rainbow (color) and a black-and-white one | Pick color or B&W; it prints right away (color has a daily limit). |
| 5. Parent area | Plain settings list | Delete photos, pair the printer, daily print limit, turn AI features on or off, exit the app. |

**Making the card swap easy for small hands:**

- Leave the USB-C card reader plugged into the tablet all the time (a short reader, or one held in place by the case), so the child's only job is the card itself.
- The guide uses photos of the actual camera and reader, with arrows and a voice saying each step.
- Copy only, never delete from the card, so pulling it out early loses nothing; next time the app just picks up where it left off.
- On iPad, the app watches for a camera card through Apple's ImageCaptureCore, the same system the Photos app uses to offer "Import", so it can import by itself when the card goes in. A parent allows access once during setup. This is the biggest unknown of the iPad choice, so it is the first thing to prototype. If it can't be automatic, a grown-up taps once through Apple's file picker instead.
- microSD cards are tiny and easy to lose; keep a spare.

### Design rules for young kids

Based on common kids' app practice.

- **Pictures and voice.** Every button is a picture. Tapping it also says its name out loud in Spanish ("¡Pegatinas!") using the iPad's built-in voices, so the child learns the tools. English is a switch in the parent area.
- **Huge targets.** Buttons at least 96 dp (about 1.5 cm), well apart, with nothing important near the screen edges where palms rest.
- **Nothing destructive.** No delete button for the child. Edits are saved as a new copy automatically; the original is always kept.
- **Undo is always there,** as one large arrow, many steps deep.
- **Tap, don't pinch.** Pinch and long-press are hard for small hands, so sizes change with big + and − buttons.
- **Happy feedback.** A little sound and bounce on every tap; a celebration animation when a print starts.
- **Grown-up gate:** press and hold two corners for 3 seconds. Easy for an adult, rarely found by a young kid. A simple adult math question is a common alternative.

## Edits

Six tools in the studio. Free-form crop was swapped for shaped frames, because dragging crop handles is too fiddly for small hands.

| Tool | What the child does | How it's built |
|---|---|---|
| Magic wand | One tap makes a dull or dark photo brighter and crisper | Automatic brightness, contrast and color balance plus light sharpening, done in code on the tablet (no AI needed) |
| Colors (filters) | Swipes a big strip of 20 round swatches, each showing their own photo in that look, and taps one. Grouped by color so the strip feels like a rainbow: warm (Sunny, Sunset, Fire, Gold, Candy), cool (Ocean, Ice, Mint, Night, Dream), fun (Rainbow pop, Neon, Comic, Pop art, Bubblegum), and old (Old-time, Sepia, Pastel, Faded, Forest) | Color matrices for most, plus a few lookup-table (LUT) filters and a simple cartoon effect for Comic and Pop art; previews are made from a small thumbnail so the strip stays fast. Adding more later is just adding entries to a list. Names started as placeholders. |
| Black and white | One big button toggles B&W on and off | Grayscale color matrix |
| Stickers | Taps a sticker in the tray; it drops on the photo; drags it, + and − change its size | Sticker images bundled in the app (stars, hearts, animals, crowns); drawn as layers on top of the photo |
| Draw | Finger painting in 6 colors, 2 brush sizes, plus a rainbow brush | Touch strokes drawn onto a layer above the photo |
| Shapes (instead of crop) | Picks a shape: square, circle, heart, star; drags the photo inside it | The shape is a mask; whatever is outside becomes white, which also prints nicely |

Every tool works on layers, so Undo just removes the last layer or stroke. When the child leaves the studio, the result is saved as a new photo next to the original.

## Print flow

Printing is one tap for the child: they pick color or black and white and it prints on the home printer, no grown-up needed. Black and white is unlimited; only color has a small daily limit.

1. In the studio the child taps the big printer button.
2. The Print screen shows the photo with two giant buttons: rainbow (color) or black and white.
3. The child taps one and it prints. No print window appears: a parent picks the printer once in the parent area, and the app then sends prints straight to that saved printer (AirPrint's print-to-printer option) with the settings filled in: color or grayscale, paper size, fit to page.
4. For B&W, the app turns the picture gray itself and asks for grayscale, so it uses only black ink.
5. A celebration animation plays while it prints, and the photo gets a little printer badge in the gallery.
6. When today's color prints are used up, the rainbow button shows a sleeping moon and only B&W works until tomorrow.

**How "any printer" works:** on Android, the built-in Default Print Service and the free Mopria plugin find almost every Wi-Fi printer on the network; on iPad, AirPrint does the same. The app never talks to a printer directly, it hands the picture and the settings to the system. Very old or USB-only printers may not show up.

**Parent settings:** the saved printer, default paper size (Letter or 4x6 photo paper), a daily color limit (for example 2), and an optional second printer for black and white (such as a thermal sticker printer) so unlimited B&W prints use no ink at all. Prints are fitted to the page with a white border so nothing is cut off.

No grown-up step for printing: easy printing, with a limit on color. Black and white is unlimited; the color limit protects the ink.

## Small AI features

Three ideas that are safe for young kids because they run on the tablet itself, need no internet, and produce no text or images from the web. The coloring page comes first: it's the cheapest, the most fun, and it prints cheaply in black and white on any printer. Story captions are described in their own section below.

| Idea | What the child does | How to build it | Effort |
|---|---|---|---|
| 1. Turn my photo into a coloring page | Taps the crayon button; the photo becomes a black-outline drawing that prints in black and white on a full page to color with real crayons | On-device image processing with Apple's Core Image (OpenCV also works on iPad): grayscale, blur, edge detection, thicken and clean the lines, then print pure black lines on white so they come out crisp. Not strictly AI, works offline, and looks good on simple photos (pets, toys, faces). Busy photos may give messy lines; a parent-enabled cloud image model could make cleaner line art in v2. | Small |
| 2. Magic sticker: cut out what's in my photo | Taps the scissors; the main thing in the photo (the cat, a toy) pops out and becomes a sticker to put on other photos | Apple's Vision framework, the same on-device subject lift-out as long-pressing a photo in the Photos app; save the cutout as a sticker | Small to medium |
| 3. What's in my photo? | Taps the speech bubble; the iPad says "¡Veo un perro y una pelota!" | Apple Vision's on-device image classification gives simple labels, mapped to a small Spanish word list; a fixed sentence template plus text-to-speech says them out loud. Only words from a safe list are ever spoken. | Small |

**What to avoid for v1:** anything that sends the child's photos to a cloud service, or that writes free-form text or generates images. For richer descriptions later ("a fluffy brown dog on the grass"), a cloud vision model like Claude could do it behind a parent switch, with photos leaving the tablet only when that switch is on.

**On "fixing blurry photos":** true blur from a moving camera is very hard to undo. The Magic wand can rescue dark or dull photos; for blurry ones the app can instead detect them (a simple sharpness measure) and quietly sort them to the end of the gallery. Worth checking how blurry the camera's photos actually are.

## Story captions (talk to caption)

The child holds a big microphone button and tells the story of the photo; the tablet turns the child's words into a caption, reads it back out loud, and prints it under the picture. This works on the tablet itself for free. No OpenAI key or any other account is needed to start.

**How it works, step by step:**

1. On a photo the child taps the microphone (a big picture of a mouth or a mic) and talks while holding it. A wavy animation shows it's listening.
2. The tablet's built-in speech recognition turns the child's voice into words, on the device, with no internet: Apple's on-device speech recognition, set to Spanish, with English as a parent switch for the times the child speaks English. (On-device Spanish support on recent iPadOS still needed checking on the device.)
3. The app also saves the voice recording with the photo, so the story is kept in the child's own voice even if the words come out wrong.
4. The caption appears under the photo in big letters, and the tablet reads it back out loud. A parent can fix a word in the parent area.
5. When the child prints, the caption prints under the photo, like a little storybook page.

**On-device or cloud?**

| Option | Cost | Accuracy with young kids' voices | Privacy |
|---|---|---|---|
| On the tablet (start here) | Free | OK for clear short sentences; struggles with mumbling and made-up words (to be tested) | The voice never leaves the tablet |
| Cloud speech-to-text (for example OpenAI's transcription models, with your own API key) | About 1 cent or less per minute of talking (check current pricing) | Noticeably better with kids' speech and noisy rooms | Recordings are sent to that company; not in v1, and later only behind a parent switch |

If you go cloud later, the API key should not live inside the app on the tablet, because anyone with the tablet could pull it out. The usual hobby setup is a tiny free-tier server function that holds the key and passes the audio along. An optional extra step could also tidy the story into a short caption with a language model (for example Claude), always keeping the child's own words.

**Suggestion:** build it on-device first, see how well it understands the child, and add the cloud option only if the captions are too garbled.

## Locking the tablet to the app

The iPad has this built in: Guided Access locks the iPad to Foto Estudio, and only a triple-click of the top button plus the grown-up's passcode gets out. No code and no reset needed.

| Step | How |
|---|---|
| 1. Turn on Guided Access | Settings, Accessibility, Guided Access; set a passcode only the grown-up knows |
| 2. Start it | Open Foto Estudio, triple-click the top button, tap Start. Optionally switch off touch in screen corners and the volume buttons. |
| 3. Leave it | Triple-click and enter the passcode |
| Later, optional | The app can switch Guided Access on by itself (Apple's single-app mode API), so a tap in the parent area locks it |

Extra touches: Screen Time limits for how long the child can play, and turning off notifications so nothing pops up over the photos.

## Android or iPad?

**Decision: iPad.** Building on a Mac for an iPad Air avoids buying another tablet, and iPad is the easier of the two for printing (AirPrint) and for locking to one app (Guided Access). The one real cost is Apple's developer program: 99 dollars a year keeps the app installed; with a free account it works too, but it must be reinstalled from Xcode every 7 days. Android stays a fallback if the card import turns out too awkward on iPad.

| Topic | Android tablet | iPad |
|---|---|---|
| Print to any printer | Built-in printing plus the free Mopria plugin; works with most Wi-Fi printers | AirPrint; works with nearly every Wi-Fi printer, very smooth |
| Lock to one app | Screen pinning, or full kiosk mode set up on a freshly reset tablet | Guided Access, built in: triple-click the button and a passcode to exit. The easiest of all. |
| The child swaps the SD card | The app can notice the card reader and import by itself | The reader works, but apps must go through Apple's file picker, so fully automatic import is harder (may need a grown-up tap each time) |
| Story captions, coloring page, magic sticker | On-device speech, ML Kit, OpenCV | On-device speech, Apple Vision (lifting the subject out of a photo is built in), Core Image |
| Building it | Any Windows, Mac or Linux computer; free; install with a USB cable | Needs a Mac with Xcode; the Apple Developer Program (99 dollars a year) keeps the app installed, a free account's apps stop after 7 days |
| Device price (US) | Good 11 inch tablets about 200 to 250 dollars | Base iPad about 350 dollars list, often less on sale (check current prices) |

The rest of this doc assumes the iPad. The screens and features are the same on either; only the tech list changes.

## Tech approach

Build it as a native iPad app in Swift with SwiftUI, using Xcode on a Mac. Every feature in this doc maps to a built-in Apple framework, so there are almost no outside libraries, and Claude Code can write most of it.

| Need | Apple framework |
|---|---|
| Screens and big buttons | SwiftUI |
| Reading the camera card | ImageCaptureCore to notice the card and import automatically; fallback: the system file picker with a remembered folder (prototype this first) |
| Edits, filters, stickers, drawing | Core Image filters, PencilKit or SwiftUI Canvas for drawing; layers kept in memory |
| Saving photos | The app's own private folder, plus a small JSON file for favorites and captions |
| Printing | UIPrintInteractionController (AirPrint): printToPrinter to the saved printer with no dialog, output type set to grayscale or photo, and fit to page |
| Voice labels | AVSpeechSynthesizer with a Spanish voice |
| Story captions | Speech framework, on-device recognition in Spanish |
| Coloring page | Core Image (edges and threshold) |
| Magic sticker, What's in my photo | Vision framework (subject lift-out, image classification) |
| Lock to one app | Guided Access (and optionally the single-app mode API) |

**Installing:** plug the iPad into a Mac, press Run in Xcode. With the 99 dollar a year developer account it stays installed for a year; with a free account, re-run it every 7 days.

## Build order

Each step usable on its own:

1. **Gallery:** prove the card import works on the iPad, then show the photos big.
2. **Print:** color and B&W on the home printer, through the parent step. At this point the child can already use it.
3. **Studio:** B&W, filters, stickers, draw, undo.
4. **Kid polish:** sounds, voice labels, grown-up gate, Guided Access.
5. **AI:** story captions and coloring page, then magic sticker, then What's in my photo.
6. **Shapes, the 20 filters, and English as a second language.**

Rough effort: a few weekends for steps 1 and 2, and a couple of months of weekends for everything. That's a rough estimate for a hobby developer working with Claude Code.

## Open questions at design time

- Which kid camera? A removable microSD card is required, and it should save JPG.
- Language: Spanish first, English as a switch.
- Printing: one tap on a cheap printer, no grown-up step, daily color limit.
- Cloud AI: OK later if needed, not in v1.
- Developer account: 99 dollars a year, or a free account and reinstalling from Xcode every week?
