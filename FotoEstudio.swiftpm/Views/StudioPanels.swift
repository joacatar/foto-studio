import SwiftUI

// MARK: 4a · Colores: a sliding strip of round filters with real previews

struct FilterStrip: View {
    @EnvironmentObject private var settings: AppSettings
    let small: UIImage?
    let selected: PhotoFilter
    var choose: (PhotoFilter) -> Void

    @State private var previews: [PhotoFilter: UIImage] = [:]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(PhotoFilter.allCases) { filter in
                    Button { choose(filter) } label: {
                        VStack(spacing: 6) {
                            Color.gray.opacity(0.1)
                                .frame(width: 84, height: 84)
                                .overlay {
                                    if let img = previews[filter] {
                                        Image(uiImage: img).resizable().scaledToFill()
                                    }
                                }
                                .clipShape(Circle())
                                .overlay(Circle().stroke(filter == selected ? Theme.ink : .clear, lineWidth: 5).padding(-6))
                            Text(filter.name(settings.language))
                                .font(Theme.font(14))
                                .foregroundStyle(Theme.ink)
                        }
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
        }
        .task(id: small == nil) {
            guard let small, previews.isEmpty else { return }
            for filter in PhotoFilter.allCases {
                let img = await Task.detached(priority: .utility) { PhotoRenderer.filtered(small, filter) }.value
                previews[filter] = img
            }
        }
    }
}

// MARK: Formas: the photo is cut out in a shape (instead of cropping)

struct ShapeStrip: View {
    let selected: PhotoShape
    var choose: (PhotoShape) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(PhotoShape.allCases) { shape in
                    Button { choose(shape) } label: {
                        Group {
                            if shape == .original {
                                Image(systemName: "photo.fill")
                                    .font(.system(size: 44))
                                    .foregroundStyle(Theme.blue)
                            } else {
                                ShapeMask(kind: shape)
                                    .fill(Theme.rose)
                                    .padding(14)
                            }
                        }
                        .frame(width: 96, height: 96)
                        .background(Theme.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .stroke(shape == selected ? Theme.ink : .clear, lineWidth: 5)
                                .padding(-5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
        }
    }
}

// MARK: 7 · Mi cuento: hold the microphone to talk; "Mi voz" plays it back; "Leer" reads the text

struct StoryPanel: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var recorder = StoryRecorder()

    let photoID: UUID
    let caption: String
    var save: (String) -> Void

    @State private var holding = false
    @State private var wave = false
    @State private var editingText = false
    @State private var draft = ""

    private var hasVoice: Bool {
        FileManager.default.fileExists(atPath: store.audioURL(for: photoID).path)
    }

    var body: some View {
        HStack(spacing: 20) {
            Button {
                AudioPlayback.shared.play(store.audioURL(for: photoID))
            } label: {
                Label(settings.t("Mi voz", "My voice"), systemImage: "play.circle.fill")
                    .font(Theme.font(18))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(Theme.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)
            .opacity(hasVoice && !recorder.isRecording ? 1 : 0.35)
            .disabled(!hasVoice || recorder.isRecording)

            Spacer(minLength: 0)
            waves
            micButton
            waves
            Spacer(minLength: 0)

            VStack(spacing: 8) {
                Button {
                    Speaker.shared.say(caption, language: settings.language)
                } label: {
                    Label(settings.t("Leer", "Read"), systemImage: "speaker.wave.2.fill")
                        .font(Theme.font(18))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                        .background(Theme.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(.plain)
                .opacity(caption.isEmpty ? 0.35 : 1)
                .disabled(caption.isEmpty)

                // For grown-ups: fix a word.
                if !caption.isEmpty {
                    Button {
                        draft = caption
                        editingText = true
                    } label: {
                        Image(systemName: "pencil").font(.system(size: 18)).foregroundStyle(Theme.muted)
                    }
                    .accessibilityLabel(settings.t("Corregir cuento", "Fix story"))
                }
            }
        }
        .overlay(alignment: .top) {
            if recorder.isRecording {
                Text(recorder.transcript.isEmpty ? "…" : recorder.transcript)
                    .font(Theme.font(18, .semibold))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .truncationMode(.head)
                    .padding(.horizontal, 160)
                    .offset(y: -6)
            } else if let problem = recorder.problem {
                Text(problemText(problem))
                    .font(Theme.font(15, .regular))
                    .foregroundStyle(Theme.coral)
                    .padding(.horizontal, 160)
            }
        }
        .onAppear {
            recorder.onFinished = { text in
                guard !text.isEmpty else { return }
                save(text)
                Speaker.shared.say(text, language: settings.language)
            }
        }
        .onDisappear { recorder.stop() }
        .onChange(of: recorder.isRecording) { _, recording in
            wave = false
            if recording {
                withAnimation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true)) { wave = true }
            }
        }
        .alert(settings.t("Corregir cuento", "Fix story"), isPresented: $editingText) {
            TextField("", text: $draft, axis: .vertical)
            Button(settings.t("Guardar", "Save")) { save(draft.trimmingCharacters(in: .whitespacesAndNewlines)) }
            Button(settings.t("Cancelar", "Cancel"), role: .cancel) {}
        }
    }

    /// Hold to talk, let go to finish.
    private var micButton: some View {
        Image(systemName: "mic.fill")
            .font(.system(size: 54, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 120, height: 120)
            .background(Circle().fill(recorder.isRecording ? Color.red : Theme.coral))
            .overlay(Circle().stroke(Color(hex: 0xFFE1DB), lineWidth: 10).padding(-10))
            .scaleEffect(holding ? 1.08 : 1)
            .animation(.spring(response: 0.25), value: holding)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !holding else { return }
                        holding = true
                        let url = store.audioURL(for: photoID)
                        Task { await recorder.start(language: settings.language, audioURL: url) }
                    }
                    .onEnded { _ in
                        holding = false
                        recorder.stop()
                    }
            )
            .accessibilityLabel(settings.t("Mantén presionado para contar tu cuento", "Hold to tell your story"))
    }

    private var waves: some View {
        let rest: [CGFloat] = [24, 44, 30]
        let moved: [CGFloat] = [40, 22, 44]
        let heights = recorder.isRecording && wave ? moved : rest
        return HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(Theme.purple)
                    .frame(width: 8, height: heights[i])
            }
        }
        .opacity(recorder.isRecording ? 1 : 0.35)
    }

    private func problemText(_ p: StoryRecorder.Problem) -> String {
        switch p {
        case .noPermission:
            return settings.t("Falta permiso del micrófono. Papás: Ajustes > Foto Estudio.",
                              "Microphone permission missing. Grown-ups: Settings > Foto Estudio.")
        case .notAvailable:
            return settings.t("La voz a texto no está disponible ahora.", "Speech to text isn't available right now.")
        case .audio:
            return settings.t("No se pudo usar el micrófono.", "Couldn't use the microphone.")
        }
    }
}

// MARK: 8 · Colorear: thin or thick lines, print to color in

struct ColoringPanel: View {
    @EnvironmentObject private var settings: AppSettings
    @Binding var thick: Bool
    var print: () -> Void

    var body: some View {
        HStack(spacing: 20) {
            Button {
                thick.toggle()
                settings.speak(thick ? "Líneas gruesas" : "Líneas finas", thick ? "Thick lines" : "Thin lines")
            } label: {
                HStack(spacing: 12) {
                    Capsule().fill(Theme.ink).frame(width: 40, height: thick ? 14 : 5)
                    Text(thick ? settings.t("Líneas gruesas", "Thick lines") : settings.t("Líneas finas", "Thin lines"))
                        .font(Theme.font(20))
                        .foregroundStyle(Theme.ink)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
                .background(Theme.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: print) {
                Label(settings.t("Imprimir para colorear", "Print to color"), systemImage: "printer.fill")
                    .font(Theme.font(26))
                    .padding(.horizontal, 30)
                    .padding(.vertical, 18)
            }
            .buttonStyle(KeyCapStyle(color: Theme.purple, radius: 28))
        }
    }
}

// MARK: 5 · Pegatinas: tap one and it drops on the photo; drag it; − / + change its size

struct StickerPanel: View {
    @EnvironmentObject private var settings: AppSettings
    var custom: [UUID] = []
    var addSticker: (StickerKind) -> Void
    var addEmoji: (EmojiSticker) -> Void = { _ in }
    var addCustom: (UUID) -> Void = { _ in }
    var resize: (Bool) -> Void
    var rotate: () -> Void = {}
    var remove: () -> Void = {}

    /// The menu the kid is looking at (remembered between photos).
    @AppStorage("stickerPack") private var packID = StickerPack.basicos.rawValue
    private var pack: StickerPack { StickerPack(rawValue: packID) ?? .basicos }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                tabs
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) { items }
                        .padding(.horizontal, 6)
                }
            }
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    small("arrow.clockwise", Theme.blue, "Girar", rotate)
                    small("trash.fill", Theme.muted, "Quitar", remove)
                }
                HStack(spacing: 6) {
                    small("minus", Theme.ink, "Más pequeño") { resize(false) }
                    small("plus", Theme.ink, "Más grande") { resize(true) }
                }
            }
        }
    }

    /// One big picture per menu; the chosen one is outlined.
    private var tabs: some View {
        HStack(spacing: 8) {
            ForEach(StickerPack.allCases) { p in
                Button {
                    packID = p.rawValue
                    settings.speak(p.name(.es), p.name(.en))
                } label: {
                    Text(p.icon)
                        .font(.system(size: 26))
                        .frame(width: 54, height: 42)
                        .background(p == pack ? Theme.yellow.opacity(0.45) : Theme.background,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(p == pack ? Theme.ink : Theme.line, lineWidth: p == pack ? 3 : 2))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(p.name(settings.language))
            }
        }
        .padding(.horizontal, 6)
    }

    @ViewBuilder private var items: some View {
        if pack == .basicos {
            ForEach(StickerKind.allCases) { kind in
                Button { addSticker(kind) } label: { tile { kind.view.padding(12) } }
                    .buttonStyle(.plain)
            }
        }
        ForEach(pack.emojis) { item in
            Button { addEmoji(item) } label: {
                tile { Image(uiImage: EmojiArt.image(item.emoji)).resizable().scaledToFit().padding(10) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.name(settings.language))
        }
        if pack == .mios {
            if custom.isEmpty {
                Text(settings.t("Haz uno con Sticker mágico ✂️", "Make one with Magic sticker ✂️"))
                    .font(Theme.font(22))
                    .foregroundStyle(Theme.muted)
                    .frame(height: 70)
            }
            // "Mis stickers": made with Sticker mágico or added by grown-ups.
            ForEach(custom, id: \.self) { id in
                Button { addCustom(id) } label: {
                    tile(border: Theme.purple) {
                        if let img = StickerFiles.image(id) {
                            Image(uiImage: img).resizable().scaledToFit().padding(8)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func tile<Content: View>(border: Color = Theme.line, @ViewBuilder _ content: () -> Content) -> some View {
        content()
            .frame(width: 70, height: 70)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(border, lineWidth: 3))
    }

    private func small(_ symbol: String, _ color: Color, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 26, weight: .heavy))
                .frame(width: 54, height: 50)
        }
        .buttonStyle(KeyCapStyle(color: color, radius: 18))
        .accessibilityLabel(label)
    }
}

// MARK: 6 · Dibujar: six colors + rainbow brush, thin or thick

struct DrawPanel: View {
    @EnvironmentObject private var settings: AppSettings
    @Binding var ink: Ink
    @Binding var thick: Bool

    var body: some View {
        HStack(spacing: 14) {
            ForEach(Ink.allCases) { i in
                Button {
                    ink = i
                    settings.speak(i.name(.es), i.name(.en))
                } label: {
                    Group {
                        if i == .arcoiris {
                            Circle().fill(AngularGradient(colors: [Theme.coral, Theme.yellow, Theme.green, Theme.blue, Theme.purple, Theme.coral],
                                                          center: .center))
                        } else {
                            Circle().fill(i.color)
                        }
                    }
                    .frame(width: 64, height: 64)
                    .overlay(Circle().stroke(ink == i ? Theme.ink : .clear, lineWidth: 5).padding(-7))
                }
                .buttonStyle(.plain)
            }

            Rectangle().fill(Theme.line).frame(width: 3, height: 70).padding(.horizontal, 6)

            brushButton(thick: false)
            brushButton(thick: true)
        }
    }

    private func brushButton(thick isThick: Bool) -> some View {
        Button {
            thick = isThick
            settings.speak(isThick ? "Pincel grueso" : "Pincel fino", isThick ? "Thick brush" : "Thin brush")
        } label: {
            Circle().fill(Theme.ink)
                .frame(width: isThick ? 30 : 12, height: isThick ? 30 : 12)
                .frame(width: 64, height: 64)
                .background(Theme.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(thick == isThick ? Theme.ink : .clear, lineWidth: 4).padding(-5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: 9 · Sticker mágico: "Mis stickers" tray and "Pegar en otra foto"

struct MagicStickerPanel: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stickers: StickerStore
    var busy: Bool
    var again: () -> Void
    var pasteElsewhere: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Text(settings.t("Mis stickers", "My stickers"))
                .font(Theme.font(20))
                .foregroundStyle(Theme.ink)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(stickers.ids.prefix(12), id: \.self) { id in
                        Color.clear
                            .frame(width: 96, height: 96)
                            .overlay {
                                if let img = StickerFiles.image(id) {
                                    Image(uiImage: img).resizable().scaledToFit().padding(8)
                                }
                            }
                            .background(Theme.background, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(id == stickers.ids.first ? Theme.purple : .clear, lineWidth: 4))
                    }
                }
                .padding(6)
            }
            Button(action: pasteElsewhere) {
                Text(settings.t("Pegar en otra foto", "Stick on another photo"))
                    .font(Theme.font(24))
                    .padding(.horizontal, 26)
                    .padding(.vertical, 18)
            }
            .buttonStyle(KeyCapStyle(color: Theme.purple, radius: 28))
            .disabled(stickers.ids.isEmpty || busy)
        }
    }
}

// MARK: 9b · ¿Qué hay?

struct WhatsTherePanel: View {
    @EnvironmentObject private var settings: AppSettings
    var busy: Bool
    var sayAgain: () -> Void

    var body: some View {
        HStack(spacing: 20) {
            Button(action: sayAgain) {
                Label(settings.t("Dímelo otra vez", "Tell me again"), systemImage: "speaker.wave.2.fill")
                    .font(Theme.font(24))
                    .padding(.horizontal, 28)
                    .padding(.vertical, 18)
            }
            .buttonStyle(KeyCapStyle(color: Theme.purple, radius: 28))
            .disabled(busy)
            Text(settings.t("El iPad mira la foto y dice en voz alta lo que ve, solo con palabras de una lista segura.",
                            "The iPad looks at the photo and says what it sees, only with words from a safe list."))
                .font(Theme.font(15, .semibold))
                .foregroundStyle(Theme.muted)
            Spacer(minLength: 0)
        }
    }
}
