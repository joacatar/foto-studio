# Foto Estudio: hardware and setup

Foto Estudio runs on an iPad you already have and is built on a Mac. Everything else is cheap: a kid camera with a microSD card, a USB-C card reader and, optionally, a thermal sticker printer. For color or black-and-white sheets, almost any Wi-Fi printer with AirPrint works.

Prices are rough US references, checked in November 2026.

## The kit

| Part | What to pick | Approx. price (US$) | Notes |
|---|---|---|---|
| Tablet | An iPad with a USB-C port (for example an iPad Air) | — | Reusing an iPad you already own is what keeps the project cheap |
| Case | A sturdy kids' case with a handle and stand | 15 to 25 | Matters more than the tablet model |
| Card reader | USB-C microSD/SD reader | 9 to 15 | Stays plugged into the iPad |
| Kid camera | Anything that saves JPG to a removable microSD card | 20 to 80 | See "Cameras" below |
| Sticker printer | Phomemo M02 (thermal, Bluetooth, black and white) | about 28 | No ink; the app prints to it directly, without the maker's app |
| Phomemo rolls | 50 to 57 mm sticker paper | about 14 for 3 rolls | Clear rolls exist too |
| Sheet printer | Any Wi-Fi printer with AirPrint; an ink-tank model (such as the Canon PIXMA G3270) has the cheapest prints | 45 to 150 | If you already have one at home, try it first |
| Paper | 4x6 photo paper or plain letter paper | about 10 | Plain paper for coloring pages |

## How the app prints

- **Black-and-white stickers, unlimited:** the Phomemo M02 over Bluetooth. It uses no ink, so there's no limit.
- **Color sheets, daily limit:** any AirPrint printer. A grown-up picks the printer once and sets how many color sheets are allowed per day.
- **Black-and-white sheets, unlimited:** the same AirPrint printer, in grayscale.

Every print goes straight to the saved printer with one tap and no dialog. If the printer is off or out of paper, the app shows a sleeping printer instead of an error.

About the Phomemo: the M02 uses standard print commands, which is why the app can talk to it directly. The protocol is documented by the community ([vivier/phomemo-tools](https://github.com/vivier/phomemo-tools)). The larger Phomemo models (for letter pages, shipping labels or tattoo stencils) aren't a fit.

## Cameras

For young kids, pick for toughness and simple buttons over image quality, and confirm before buying that it saves to a **removable microSD card**. Several popular kid cameras keep photos in built-in memory, which rules out the card-reader plan.

| Type | Approx. price (US$) | Quality | Toughness |
|---|---|---|---|
| Toy kid camera | 20 to 30 | Tiny sensor; the "48 MP" or "96 MP" in the listing is upscaled | Toy shell |
| myFirst Camera 3 | about 80 | 16 MP, macro lens, flash | Shockproof silicone case |
| Kodak PIXPRO WPZ2 | about 180 | Real 16 MP sensor with 4x optical zoom | Waterproof to 15 m, survives 2 m drops |

Cameras with a built-in thermal printer aren't a good fit: they print every shot, which makes the iPad pointless.

## Getting photos from the camera to the iPad

The most reliable path is a USB-C card reader that stays plugged into the iPad.

| Option | How it works | Pros | Cons |
|---|---|---|---|
| Card reader (chosen) | Move the microSD card from the camera to the reader on the iPad | Works with any camera that has a card | microSD cards are tiny; keep a spare |
| Camera cable to iPad | Plug the camera in with its USB cable | No card swapping | Many kid cameras only show up on a computer |
| Wi-Fi camera | The camera sends photos over Wi-Fi to an app | Wireless | Needs the maker's app, which can't live inside a locked app |

The first time, a grown-up picks the card in the iPad's file picker. After that the app recognizes the card when it's inserted, copies only new photos, and never deletes anything from the card.

## Installing the app

| Option | Cost | What it means |
|---|---|---|
| Free Apple Account | $0 | Install from the Mac with Xcode. The app stops opening after 7 days until you plug the iPad in and press Run again (about 2 minutes a week) |
| Apple Developer Program | $99 a year | The install lasts a year, and you can update over TestFlight without a cable |

Start free while building and testing; pay only if the weekly reinstall gets annoying. Step-by-step instructions (in Spanish) are in [LEEME.md](../LEEME.md).

## Locking the iPad to the app

Settings > Accessibility > **Guided Access**: turn it on and set a passcode. Open Foto Estudio, triple-click the top button and tap Start. To leave: triple-click and enter the passcode.
