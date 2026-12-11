import SwiftUI

/// Screen 4 · Estudio. Photo in the middle; top: home, undo, favorite, print.
/// Left rail: Varita, Colores, Blanco y negro, Pegatinas, Dibujar, Formas. Right rail "Magia": Mi cuento, Colorear.
/// The bottom panel changes with the tool.
struct StudioView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stickers: StickerStore
    @Environment(\.dismiss) private var dismiss

    let photo: Photo

    enum Tool { case colores, pegatinas, dibujar, formas, cuento, colorear, sticker, quehay }

    @State private var edit: PhotoEdit
    @State private var favorite: Bool
    @State private var history: [PhotoEdit] = []
    @State private var tool: Tool = .colores
    @State private var base: UIImage?
    @State private var preview: UIImage?
    @State private var small: UIImage?
    @State private var thickLines = false
    @State private var dragStart: (x: Double, y: Double)?
    @State private var showPrint = false
    @State private var selectedSticker: UUID?
    @State private var ink: Ink = .rojo
    @State private var thickBrush = false
    @State private var liveStarted = false
    // Magia
    @State private var magicBusy = false
    @State private var magicCutout: UIImage?
    @State private var magicNoSubject = false
    @State private var magicWords: [SafeWord]?

    init(photo: Photo) {
        self.photo = photo
        _edit = State(initialValue: photo.edit)
        _favorite = State(initialValue: photo.favorite)
    }

    private var coloring: Bool { tool == .colorear }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                topBar
                HStack(alignment: .top, spacing: 24) {
                    leftRail
                    VStack(spacing: 16) {
                        canvas
                        panel
                    }
                    rightRail
                }
            }
            .padding(24)
        }
        .fullScreenCover(isPresented: $showPrint) {
            PrintView(photo: photo, edit: edit, coloring: coloring, thickLines: thickLines) {
                // "Volver a mis fotos"
                showPrint = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { dismiss() }
            }
        }
        .task {
            store.modify(photo.id) { $0.isNew = false }
            let url = store.url(for: photo)
            let loaded = await Task.detached(priority: .userInitiated) {
                (ImageFiles.uiImage(url, maxPixel: 1600), ImageFiles.uiImage(url, maxPixel: 200))
            }.value
            base = loaded.0
            small = loaded.1
        }
        .task(id: PreviewKey(look: edit.look, coloring: coloring, thick: thickLines, loaded: base != nil)) {
            guard let base else { return }
            let look = edit.look, coloring = self.coloring, thick = thickLines
            preview = await Task.detached(priority: .userInitiated) {
                PhotoRenderer.process(base, look: look, coloring: coloring, thickLines: thick)
            }.value
        }
    }

    private struct PreviewKey: Equatable {
        var look: PhotoEdit.Look
        var coloring: Bool
        var thick: Bool
        var loaded: Bool
    }

    // MARK: Editing with undo

    private func change(_ mutate: (inout PhotoEdit) -> Void) {
        var next = edit
        mutate(&next)
        guard next != edit else { return }
        history.append(edit)
        edit = next
        store.updateEdit(edit, for: photo.id)
    }

    /// For finger moves: one undo step for the whole move.
    private func live(_ mutate: (inout PhotoEdit) -> Void) {
        if !liveStarted {
            liveStarted = true
            history.append(edit)
        }
        mutate(&edit)
    }

    private func endLive() {
        guard liveStarted else { return }
        liveStarted = false
        store.updateEdit(edit, for: photo.id)
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        edit = last
        store.updateEdit(edit, for: photo.id)
        settings.speak("¡Deshecho!", "Undone!")
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack(spacing: 16) {
            Button {
                settings.speak("A mis fotos", "My photos")
                dismiss()
            } label: {
                Image(systemName: "house.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: Theme.tap, height: Theme.tap)
            }
            .buttonStyle(KeyCapStyle(color: .white))
            .accessibilityLabel(settings.t("Volver a mis fotos", "Back to my photos"))

            Button(action: undo) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 38, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 120, height: Theme.tap)
            }
            .buttonStyle(KeyCapStyle(color: Theme.yellow))
            .opacity(history.isEmpty ? 0.45 : 1)
            .disabled(history.isEmpty)
            .accessibilityLabel(settings.t("Deshacer", "Undo"))

            Button {
                favorite.toggle()
                store.modify(photo.id) { $0.favorite = favorite }
                settings.speak(favorite ? "¡Favorita!" : "Ya no es favorita", favorite ? "Favorite!" : "Not a favorite")
            } label: {
                Image(systemName: favorite ? "star.fill" : "star")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(favorite ? .white : Theme.yellow)
                    .frame(width: Theme.tap, height: Theme.tap)
            }
            .buttonStyle(KeyCapStyle(color: favorite ? Theme.yellow : .white))
            .accessibilityLabel(settings.t("Favorita", "Favorite"))

            Spacer()

            Button {
                settings.speak("Imprimir", "Print")
                showPrint = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "printer.fill")
                        .font(.system(size: 28, weight: .bold))
                        .frame(width: 56, height: 56)
                        .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    Text(settings.t("Imprimir", "Print")).font(Theme.font(28))
                }
                .padding(.leading, 14)
                .padding(.trailing, 28)
                .padding(.vertical, 10)
            }
            .buttonStyle(KeyCapStyle(color: Theme.coral, radius: 28))
        }
    }

    // MARK: Rails

    private var leftRail: some View {
        VStack(spacing: 6) {
            RailButton(title: settings.t("Varita", "Magic wand"), symbol: "wand.and.stars", color: Theme.yellow, on: edit.wand) {
                change { $0.wand.toggle() }
                settings.speak(edit.wand ? "¡Varita mágica!" : "Sin varita", edit.wand ? "Magic wand!" : "No wand")
            }
            RailButton(title: settings.t("Colores", "Colors"), symbol: "paintpalette.fill", color: Theme.blue, on: tool == .colores) {
                select(.colores, "Colores", "Colors")
            }
            RailButton(title: settings.t("Blanco y negro", "Black and white"), symbol: "circle.lefthalf.filled", color: Theme.ink, on: edit.blackWhite) {
                change { $0.blackWhite.toggle() }
                settings.speak(edit.blackWhite ? "Blanco y negro" : "A color", edit.blackWhite ? "Black and white" : "Color")
            }
            RailButton(title: settings.t("Pegatinas", "Stickers"), symbol: "star.circle.fill", color: Theme.coral, on: tool == .pegatinas) {
                select(.pegatinas, "Pegatinas", "Stickers")
            }
            RailButton(title: settings.t("Dibujar", "Draw"), symbol: "paintbrush.pointed.fill", color: Theme.green, on: tool == .dibujar) {
                select(.dibujar, "Dibujar", "Draw")
            }
            RailButton(title: settings.t("Formas", "Shapes"), symbol: "heart.fill", color: Theme.rose, on: tool == .formas) {
                select(.formas, "Formas", "Shapes")
            }
            Spacer(minLength: 0)
        }
        .frame(width: 96)
    }

    private var rightRail: some View {
        VStack(spacing: 10) {
            Text(settings.t("Magia", "Magic"))
                .font(Theme.font(16))
                .foregroundStyle(Theme.purple)
            if settings.magicStory {
                RailButton(title: settings.t("Mi cuento", "My story"), symbol: "mic.fill", color: Theme.purple, on: tool == .cuento) {
                    select(.cuento, "Mi cuento. Mantén presionado el micrófono y cuenta tu historia.",
                           "My story. Hold the microphone and tell your story.")
                }
            }
            if settings.magicColoring {
                RailButton(title: settings.t("Colorear", "Coloring"), symbol: "scribble.variable", color: Theme.purple, on: tool == .colorear) {
                    select(.colorear, "Página para colorear", "Coloring page")
                }
            }
            if settings.magicSticker {
                RailButton(title: settings.t("Sticker", "Sticker"), symbol: "scissors", color: Theme.purple, on: tool == .sticker) {
                    select(.sticker, "Sticker mágico", "Magic sticker")
                    findSubject()
                }
            }
            if settings.magicWhatsThere {
                RailButton(title: settings.t("¿Qué hay?", "What's there?"), symbol: "eye.fill", color: Theme.purple, on: tool == .quehay) {
                    select(.quehay, "", "")
                    lookAtPhoto()
                }
            }
            Spacer(minLength: 0)
        }
        .frame(width: 96)
    }

    private func select(_ t: Tool, _ es: String, _ en: String) {
        tool = t
        settings.speak(es, en)
    }

    // MARK: Canvas

    private var canvas: some View {
        ZStack(alignment: .topTrailing) {
            if let image = preview ?? base {
                PhotoCanvas(image: image, edit: edit,
                            caption: tool == .cuento ? edit.caption : "",
                            mode: decorationMode, ink: ink, thick: thickBrush,
                            selectedSticker: $selectedSticker,
                            commit: { change($0) }, live: { live($0) }, endLive: endLive,
                            onDragChanged: dragChanged, onDragEnded: { dragStart = nil })
            } else {
                ProgressView().controlSize(.large)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if tool == .sticker { magicStickerOverlay }
            if tool == .quehay { whatsThereOverlay }
            // Colorear: small original photo in the corner.
            if coloring, let small {
                Image(uiImage: small)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 120, height: 78)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(.white, lineWidth: 4))
                    .shadow(color: Theme.ink.opacity(0.15), radius: 0, y: 4)
                    .padding(14)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var decorationMode: DecorationLayer.Mode {
        switch tool {
        case .dibujar: return .draw
        case .pegatinas: return .stickers
        default: return .none
        }
    }

    private func dragChanged(_ value: DragGesture.Value, side: CGFloat, image: CGSize) {
        guard edit.shape != .original else { return }
        if dragStart == nil {
            dragStart = (edit.offsetX, edit.offsetY)
            history.append(edit)
        }
        guard let start = dragStart else { return }
        let r = PhotoRenderer.fillRect(imageSize: image, in: CGRect(x: 0, y: 0, width: side, height: side),
                                       offsetX: 0, offsetY: 0)
        let spareX = (r.width - side) / 2, spareY = (r.height - side) / 2
        var next = edit
        if spareX > 1 { next.offsetX = max(-1, min(1, start.x + value.translation.width / spareX)) }
        if spareY > 1 { next.offsetY = max(-1, min(1, start.y + value.translation.height / spareY)) }
        edit = next
        store.updateEdit(edit, for: photo.id)
    }

    // MARK: Stickers

    private func addSticker(_ kind: StickerKind) {
        settings.speak(kind.name(.es), kind.name(.en))
        var sticker = PlacedSticker(kind: kind)
        sticker.x = 0.5 + Double.random(in: -0.15...0.15)
        sticker.y = 0.45 + Double.random(in: -0.15...0.15)
        change { $0.stickers.append(sticker) }
        selectedSticker = sticker.id
    }

    private func addEmojiSticker(_ item: EmojiSticker) {
        settings.speak(item.es, item.en)
        var sticker = PlacedSticker(kind: .estrella)
        sticker.emoji = item.emoji
        sticker.size = 0.26
        sticker.x = 0.5 + Double.random(in: -0.15...0.15)
        sticker.y = 0.45 + Double.random(in: -0.15...0.15)
        change { $0.stickers.append(sticker) }
        selectedSticker = sticker.id
    }

    private func addCustomSticker(_ id: UUID) {
        settings.speak("¡Tu sticker!", "Your sticker!")
        var sticker = PlacedSticker(kind: .estrella)
        sticker.custom = id
        sticker.size = 0.4
        change { $0.stickers.append(sticker) }
        selectedSticker = sticker.id
    }

    // MARK: Magia

    /// Sticker mágico: cut out the main subject and save it in "Mis stickers".
    private func findSubject() {
        guard let base, !magicBusy else { return }
        magicBusy = true
        magicCutout = nil
        magicNoSubject = false
        Task {
            let cutout = await MagicVision.subjectSticker(from: base)
            let words = await MagicVision.whatsThere(base)
            magicBusy = false
            guard let cutout else {
                magicNoSubject = true
                settings.speak("No encontré nada para recortar. Prueba con otra foto.",
                               "I couldn't find anything to cut out. Try another photo.")
                return
            }
            withAnimation(.spring) { magicCutout = cutout }
            _ = stickers.add(cutout)
            settings.speak(foundText(words.first, .es), foundText(words.first, .en))
        }
    }

    private func foundText(_ word: SafeWord?, _ lang: AppLanguage) -> String {
        guard let word else { return lang == .es ? "¡Lo encontré! Ya está en Mis stickers." : "Found it! It's in My stickers." }
        return lang == .es ? "¡Encontré \(word.es)!" : "I found \(word.en)!"
    }

    /// ¿Qué hay?: say what the iPad sees (safe words only).
    private func lookAtPhoto() {
        guard let base, !magicBusy else { return }
        magicBusy = true
        Task {
            let words = await MagicVision.whatsThere(base)
            magicBusy = false
            magicWords = words
            Speaker.shared.say(MagicVision.sentence(words, settings.language), language: settings.language)
        }
    }

    private var magicStickerOverlay: some View {
        ZStack(alignment: .topLeading) {
            Theme.ink.opacity(0.45)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            if magicBusy {
                VStack(spacing: 16) {
                    Image(systemName: "sparkles").font(.system(size: 80)).foregroundStyle(Theme.yellow)
                        .symbolEffect(.pulse)
                    Text(settings.t("Buscando…", "Looking…")).font(Theme.font(28)).foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let cutout = magicCutout {
                Image(uiImage: cutout)
                    .resizable()
                    .scaledToFit()
                    .padding(26)
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(.white, style: StrokeStyle(lineWidth: 5, dash: [14, 10])).padding(10))
                    .padding(40)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.scale)
                Text(settings.t("¡Lo encontré!", "Found it!"))
                    .font(Theme.font(22))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 6)
                    .background(Theme.purple, in: RoundedRectangle(cornerRadius: 16))
                    .padding(20)
            } else if magicNoSubject {
                Text(settings.t("No encontré nada para recortar", "Nothing to cut out"))
                    .font(Theme.font(26)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var whatsThereOverlay: some View {
        VStack {
            HStack(spacing: 12) {
                Image(systemName: magicBusy ? "ellipsis" : "speaker.wave.2.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Theme.purple, in: RoundedRectangle(cornerRadius: 16))
                Text(magicBusy || magicWords == nil
                     ? settings.t("Mirando…", "Looking…")
                     : MagicVision.sentence(magicWords ?? [], settings.language))
                    .font(Theme.font(26))
                    .foregroundStyle(Theme.ink)
            }
            .padding(.leading, 12).padding(.trailing, 22).padding(.vertical, 12)
            .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: Theme.ink.opacity(0.15), radius: 0, y: 5)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
        }
    }

    /// Turns the selected sticker (or the last one) a little.
    private func rotateSticker() {
        guard let id = selectedSticker ?? edit.stickers.last?.id else { return }
        settings.speak("Girar", "Turn")
        change { e in
            if let i = e.stickers.firstIndex(where: { $0.id == id }) { e.stickers[i].rotation += 20 }
        }
    }

    /// Takes the selected sticker (or the last one) off the photo. Undo brings it back.
    private func removeSticker() {
        guard let id = selectedSticker ?? edit.stickers.last?.id else { return }
        settings.speak("Quitar", "Remove")
        change { e in e.stickers.removeAll { $0.id == id } }
        selectedSticker = nil
    }

    /// − and + change the size of the selected sticker (or the last one).
    private func resizeSticker(_ bigger: Bool) {
        guard let id = selectedSticker ?? edit.stickers.last?.id else { return }
        settings.speak(bigger ? "Más grande" : "Más pequeña", bigger ? "Bigger" : "Smaller")
        change { e in
            if let i = e.stickers.firstIndex(where: { $0.id == id }) {
                let s = e.stickers[i].size * (bigger ? 1.25 : 0.8)
                e.stickers[i].size = s.clamped(to: PlacedSticker.sizeRange)
            }
        }
    }

    // MARK: Bottom panel

    private var panel: some View {
        Group {
            switch tool {
            case .colores:
                FilterStrip(small: small, selected: edit.filter) { filter in
                    settings.speak(filter.name(.es), filter.name(.en))
                    change { $0.filter = filter }
                }
            case .pegatinas:
                StickerPanel(custom: stickers.ids, addSticker: addSticker, addEmoji: addEmojiSticker,
                             addCustom: addCustomSticker, resize: resizeSticker,
                             rotate: rotateSticker, remove: removeSticker)
            case .sticker:
                MagicStickerPanel(busy: magicBusy, again: findSubject) {
                    settings.speak("Elige otra foto y busca tu sticker en Pegatinas.",
                                   "Pick another photo and find your sticker in Stickers.")
                    dismiss()
                }
            case .quehay:
                WhatsTherePanel(busy: magicBusy) {
                    if let words = magicWords {
                        Speaker.shared.say(MagicVision.sentence(words, settings.language), language: settings.language)
                    } else {
                        lookAtPhoto()
                    }
                }
            case .dibujar:
                DrawPanel(ink: $ink, thick: $thickBrush)
            case .formas:
                ShapeStrip(selected: edit.shape) { shape in
                    settings.speak(shape.name(.es), shape.name(.en))
                    change { $0.shape = shape; $0.offsetX = 0; $0.offsetY = 0 }
                }
            case .cuento:
                StoryPanel(photoID: photo.id, caption: edit.caption) { text in
                    change { $0.caption = text }
                }
            case .colorear:
                ColoringPanel(thick: $thickLines) {
                    settings.speak("Imprimir para colorear", "Print to color")
                    showPrint = true
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .frame(height: 170)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Theme.ink.opacity(0.08), radius: 0, y: 6)
    }
}

/// The photo (cut out in its shape; drag to move it inside), drawings and stickers on top,
/// and the story on a white band.
struct PhotoCanvas: View {
    let image: UIImage
    let edit: PhotoEdit
    var caption: String = ""
    var mode: DecorationLayer.Mode = .none
    var ink: Ink = .rojo
    var thick = false
    @Binding var selectedSticker: UUID?
    var commit: ((inout PhotoEdit) -> Void) -> Void
    var live: ((inout PhotoEdit) -> Void) -> Void
    var endLive: () -> Void
    var onDragChanged: (DragGesture.Value, CGFloat, CGSize) -> Void
    var onDragEnded: () -> Void

    /// The picture area inside the available space: the fitted photo, or a centered square for shapes.
    static func pictureRect(image: CGSize, shape: PhotoShape, in size: CGSize) -> CGRect {
        if shape == .original {
            let scale = min(size.width / max(1, image.width), size.height / max(1, image.height))
            let w = image.width * scale, h = image.height * scale
            return CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)
        }
        let side = min(size.width, size.height)
        return CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
    }

    var body: some View {
        GeometryReader { geo in
            let rect = Self.pictureRect(image: image.size, shape: edit.shape, in: geo.size)
            ZStack {
                photoLayer(rect: rect)
                    .frame(width: rect.width, height: rect.height)

                DecorationLayer(strokes: edit.strokes, stickers: edit.stickers, mode: mode,
                                ink: ink, thick: thick, selectedSticker: $selectedSticker,
                                commit: commit, live: live, endLive: endLive)
                    .frame(width: rect.width, height: rect.height)

                captionBand
                    .frame(width: rect.width, height: rect.height, alignment: .bottom)
                    .clipShape(RoundedRectangle(cornerRadius: edit.shape == .original ? 28 : 0, style: .continuous))
                    .allowsHitTesting(false)
            }
            .position(x: rect.midX, y: rect.midY)
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: edit.shape)
        }
    }

    @ViewBuilder private func photoLayer(rect: CGRect) -> some View {
        if edit.shape == .original {
            Image(uiImage: image)
                .resizable()
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: Theme.ink.opacity(0.12), radius: 0, y: 6)
        } else {
            let side = rect.width
            let r = PhotoRenderer.fillRect(imageSize: image.size,
                                           in: CGRect(x: 0, y: 0, width: side, height: side),
                                           offsetX: edit.offsetX, offsetY: edit.offsetY)
            Image(uiImage: image)
                .resizable()
                .frame(width: r.width, height: r.height)
                .offset(x: r.minX, y: r.minY)
                .frame(width: side, height: side, alignment: .topLeading)
                .clipped()
                .mask(ShapeMask(kind: edit.shape))
                .background(ShapeMask(kind: edit.shape).fill(.white).shadow(color: Theme.ink.opacity(0.15), radius: 10, y: 6))
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { onDragChanged($0, side, image.size) }
                        .onEnded { _ in onDragEnded() },
                    including: mode == .none ? .all : .subviews
                )
        }
    }

    @ViewBuilder private var captionBand: some View {
        if !caption.isEmpty {
            Text(caption)
                .font(Theme.font(24, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(.white)
        }
    }
}
