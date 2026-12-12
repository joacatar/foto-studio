# Foto Estudio: screens and flow (v1)

This is the screen spec that served as the source for the code. It came after the [design doc](DESIGN.md) and replaced its five rough screens with the fourteen below. iPad in landscape, Spanish first (English as an option), buttons 76 to 120 pt, and every button says its name out loud: big icons and voice, an interface designed for young kids. On-screen labels are in Spanish, as in the app.

```
Mis fotos ──► Agregar fotos ──► Fotos nuevas ──► Mis fotos
    │
    ├──► Estudio ──► Imprimir ──► ¡Imprimiendo! ──► Mis fotos
    │      └── panels: Colores, Pegatinas, Dibujar, Formas,
    │                  Mi cuento, Colorear, Sticker mágico, ¿Qué hay?
    │
    └──► (hold 3 s) Puerta de adultos ──► Zona de papás
```

| # | Screen | What the child sees | What it does / where it goes |
|---|---|---|---|
| 1 | Mis fotos (home) | 3-column grid of big photos; badges: star (favorite), printer (already printed), "¡Nueva!" | Tap a photo → Studio. "Agregar fotos" button → 2. Two circles in the bottom corners, hold 3 s → 12 |
| 2 | Agregar fotos (add photos) | 3-step picture guide: take the card out, put it in the reader, watch the photos arrive. Voice button. "Esperando tu tarjeta…" | When the card is detected → 3. Home → 1 |
| 3 | Fotos nuevas (new photos) | "¡Llegaron N fotos nuevas!", full progress bar, thumbnails, "Ya puedes devolver la tarjeta a tu cámara" | "Ver mis fotos" → 1. Copies only, never deletes from the card |
| 4 | Estudio (studio) | Big photo in the middle; top: home, Undo (yellow), Print (coral). Left rail: Wand, Colors, Black & white, Stickers, Draw, Shapes. Right rail "Magia": Mi cuento, Colorear, Sticker, ¿Qué hay? The bottom panel changes with the tool | Wand and B&W are toggles. Print → 10 |
| 4a | Colors panel | Scrolling strip of 20 round filters with a live preview: Sol, Atardecer, Fuego, Oro, Dulce, Océano, Hielo, Menta, Noche, Sueño, Arcoíris, Neón, Cómic, Pop, Chicle, Antiguo, Sepia, Pastel, Desteñido, Bosque | Tap one → applied |
| 5 | Stickers panel | 8 stickers (star, heart, crown, flower, rainbow, sun, cat, cloud) + − and + buttons | Tap → drops on the photo; drag it; −/+ resize |
| 6 | Draw and Shapes panels | 6 colors + rainbow brush, thin/thick; shapes: square, circle, heart, star | Draw with a finger; the shape is a mask |
| 7 | Mi cuento (my story) | Big microphone (hold to talk), waves, "Mi voz" (plays the recording), "Leer" (iPad voice). Story text under the photo | On-device speech to text in Spanish; also keeps the audio |
| 8 | Colorear (coloring page) | The photo as a line drawing + original thumbnail; thin/thick lines; "Imprimir para colorear" | → 10 |
| 9 | Sticker mágico (magic sticker) | Dotted outline of the subject, "¡Encontré a tu perro!", "Mis stickers" tray, "Pegar en otra foto" | Vision cuts out the subject |
| 9b | ¿Qué hay? (what's in it?) | Bubble "¡Veo un perro y una pelota!" with a speaker; "Dímelo otra vez" | Only words from a safe list |
| 10 | Imprimir (print) | Preview + "Con mi cuento" toggle. Three big buttons: Sticker (Phomemo, B&W, unlimited), Color sheet (AirPrint, "Hoy 2"), B&W sheet (AirPrint, unlimited). Out of color for today: "Los colores duermen" with a moon | One tap prints directly, no dialog → 11 |
| 11 | ¡Imprimiendo! (printing) | Animated printer, confetti, "Volver a mis fotos" | Printer off or out of paper: a sleeping printer drawing, never an error |
| 12 | Puerta de adultos (grown-up gate) | Dark background, padlock, two circles that fill in 3 s | → 13. Home → 1 |
| 13 | Zona de papás (parent area) | Printers (Phomemo M02, AirPrint printer, paper), Limits (color per day, unlimited B&W, today's usage), Photos (auto import, pick folder, delete from the app, fix stories), child's name, voice language, Magia (4 toggles), Lock (Guided Access) | "Listo, volver a la app" → 1 |

## Principles across every screen

- Every button is a picture and says its name out loud.
- The child never sees an error message: a printer out of paper "sleeps", today's colors "sleep".
- Nothing is deleted from the child's side. "Guardar" archives a photo; only a grown-up deletes it for good, in Zona de papás.
- Anything that costs money (color sheets) has a limit a grown-up sets; anything that doesn't (stickers, B&W) is unlimited.
