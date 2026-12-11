import SwiftUI

/// Screen 10 · Imprimir: preview, "Con mi cuento", three big buttons, one tap prints (no dialog).
/// Screen 11 · ¡Imprimiendo!: animated printer and confetti; a sleepy printer if it fails (never an error).
struct PrintView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var phomemo: PhomemoPrinter
    @Environment(\.dismiss) private var dismiss

    let photo: Photo
    let edit: PhotoEdit
    var coloring = false
    var thickLines = false
    /// "Volver a mis fotos".
    var backToPhotos: () -> Void

    enum Kind { case sticker, color, blackWhite }
    enum Stage { case choose, printing, done, asleep }

    @State private var withStory = true
    @State private var stage: Stage = .choose
    @State private var preview: UIImage?

    private var hasStory: Bool { !edit.caption.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch stage {
            case .choose: chooser
            case .printing, .done, .asleep: printing
            }
        }
        .onAppear {
            settings.refreshColorCount()
            withStory = hasStory
        }
        .task(id: withStory) {
            let url = store.url(for: photo)
            let edit = self.edit, story = withStory && hasStory, coloring = self.coloring, thick = thickLines
            preview = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                guard let base = ImageFiles.uiImage(url, maxPixel: 900) else { return nil }
                return PhotoRenderer.compose(base, edit: edit, includeCaption: story,
                                             coloring: coloring, thickLines: thick, maxSide: 900)
            }.value
        }
    }

    // MARK: Screen 10

    private var chooser: some View {
        VStack(spacing: 20) {
            HStack {
                Button {
                    settings.speak("Volver", "Back")
                    dismiss()
                } label: {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 36, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .frame(width: Theme.tap, height: Theme.tap)
                }
                .buttonStyle(KeyCapStyle(color: .white))
                Spacer()
                Text(settings.t("Imprimir", "Print")).font(Theme.font(38)).foregroundStyle(Theme.ink)
                Spacer()
                Color.clear.frame(width: Theme.tap, height: Theme.tap)
            }

            HStack(alignment: .center, spacing: 32) {
                VStack(spacing: 18) {
                    Group {
                        if let preview {
                            Image(uiImage: preview).resizable().scaledToFit()
                        } else {
                            ProgressView().controlSize(.large)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .shadow(color: Theme.ink.opacity(0.12), radius: 0, y: 6)

                    if hasStory {
                        Button {
                            withStory.toggle()
                            settings.speak(withStory ? "Con mi cuento" : "Sin cuento", withStory ? "With my story" : "Without story")
                        } label: {
                            HStack(spacing: 14) {
                                Capsule()
                                    .fill(withStory ? Theme.green : Theme.line)
                                    .frame(width: 76, height: 44)
                                    .overlay(alignment: withStory ? .trailing : .leading) {
                                        Circle().fill(.white).frame(width: 36, height: 36).padding(4)
                                    }
                                Text(settings.t("Con mi cuento", "With my story")).font(Theme.font(24))
                                    .foregroundStyle(Theme.ink)
                            }
                            .animation(.spring(response: 0.25), value: withStory)
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(spacing: 22) {
                    bigButton(.sticker, symbol: "seal.fill", color: Theme.ink,
                              title: settings.t("Sticker", "Sticker"),
                              detail: settings.t("Sin límite", "Unlimited"))
                    if settings.colorLeftToday > 0 {
                        bigButton(.color, symbol: "paintpalette.fill", color: Theme.coral,
                                  title: settings.t("Hoja a color", "Color sheet"),
                                  detail: settings.t("Hoy \(settings.colorLeftToday)", "Today \(settings.colorLeftToday)"))
                    } else {
                        colorsAsleep
                    }
                    bigButton(.blackWhite, symbol: "doc.fill", color: Theme.muted,
                              title: settings.t("Hoja blanco y negro", "Black and white sheet"),
                              detail: settings.t("Sin límite", "Unlimited"))
                }
                .frame(width: 420)
            }
        }
        .padding(28)
    }

    private func bigButton(_ kind: Kind, symbol: String, color: Color, title: String, detail: String) -> some View {
        Button { start(kind) } label: {
            HStack(spacing: 18) {
                Image(systemName: symbol)
                    .font(.system(size: 44, weight: .bold))
                    .frame(width: 72, height: 72)
                    .background(.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.font(28))
                    Text(detail).font(Theme.font(18, .bold)).opacity(0.85)
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 120)
        }
        .buttonStyle(KeyCapStyle(color: color, radius: 32))
    }

    /// No color prints left today: "Los colores duermen" with a moon.
    private var colorsAsleep: some View {
        Button {
            settings.speak("Los colores están dormidos. ¡Mañana despiertan! Puedes hacer un sticker o una hoja blanco y negro.",
                           "The colors are asleep. They wake up tomorrow! You can make a sticker or a black and white sheet.")
        } label: {
            HStack(spacing: 18) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(Theme.yellow)
                    .frame(width: 72, height: 72)
                Text(settings.t("Los colores duermen", "The colors are asleep")).font(Theme.font(26))
                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 120)
        }
        .buttonStyle(KeyCapStyle(color: Color(hex: 0x3A3360), radius: 32))
    }

    // MARK: Screen 11

    private var printing: some View {
        VStack(spacing: 30) {
            Spacer()
            ZStack {
                if stage == .done { Confetti() }
                PrinterDrawing(asleep: stage == .asleep, working: stage == .printing)
            }
            .frame(height: 300)

            Text(title11)
                .font(Theme.font(44))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)

            if stage == .asleep {
                Text(settings.t("Papás: revisen que la impresora esté encendida y tenga papel.",
                                "Grown-ups: check the printer is on and has paper."))
                    .font(Theme.font(17, .semibold))
                    .foregroundStyle(Theme.muted)
            }

            if stage != .printing {
                HStack(spacing: 20) {
                    if stage == .asleep {
                        Button {
                            stage = .choose
                        } label: {
                            Label(settings.t("Otra vez", "Try again"), systemImage: "arrow.clockwise")
                                .font(Theme.font(26)).padding(.horizontal, 28).padding(.vertical, 18)
                        }
                        .buttonStyle(KeyCapStyle(color: Theme.blue, radius: 32))
                    }
                    Button {
                        settings.speak("Volver a mis fotos", "Back to my photos")
                        backToPhotos()
                    } label: {
                        Label(settings.t("Volver a mis fotos", "Back to my photos"), systemImage: "photo.on.rectangle")
                            .font(Theme.font(26)).padding(.horizontal, 28).padding(.vertical, 18)
                    }
                    .buttonStyle(KeyCapStyle(color: Theme.coral, radius: 32))
                }
            }
            Spacer()
        }
    }

    private var title11: String {
        switch stage {
        case .printing: return settings.t("¡Imprimiendo!", "Printing!")
        case .done: return settings.t("¡Listo! Mira la impresora", "Done! Look at the printer")
        case .asleep: return settings.t("La impresora está dormida", "The printer is asleep")
        case .choose: return ""
        }
    }

    private func start(_ kind: Kind) {
        switch kind {
        case .sticker: settings.speak("¡Imprimiendo tu sticker!", "Printing your sticker!")
        case .color: settings.speak("¡Imprimiendo a color!", "Printing in color!")
        case .blackWhite: settings.speak("¡Imprimiendo en blanco y negro!", "Printing in black and white!")
        }
        withAnimation(.spring) { stage = .printing }

        let url = store.url(for: photo)
        let edit = self.edit, story = withStory && hasStory, coloring = self.coloring, thick = thickLines
        let printerURL = settings.airPrinterURL
        let side: CGFloat = kind == .sticker ? 1200 : 2400

        Task {
            let image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                guard let full = ImageFiles.uiImage(url, maxPixel: Int(side)) else { return nil }
                return PhotoRenderer.compose(full, edit: edit, includeCaption: story,
                                             coloring: coloring, thickLines: thick, maxSide: side)
            }.value
            guard let image else { finished(false); return }

            switch kind {
            case .sticker:
                phomemo.print(image) { finished($0) }
            case .blackWhite:
                AirPrinter.print(image, color: false, printerURL: printerURL) { finished($0) }
            case .color:
                AirPrinter.print(image, color: true, printerURL: printerURL) { ok in
                    if ok { settings.useOneColorPrint() }
                    finished(ok)
                }
            }
        }
    }

    private func finished(_ ok: Bool) {
        DispatchQueue.main.async {
            withAnimation(.spring) { stage = ok ? .done : .asleep }
            if ok {
                store.modify(photo.id) { $0.printed = true }
                settings.speak("¡Listo! Mira la impresora.", "Done! Look at the printer.")
            } else {
                settings.speak("La impresora está dormida. Pide ayuda a papá o mamá.",
                               "The printer is asleep. Ask a grown-up for help.")
            }
        }
    }
}

/// A friendly printer: paper comes out while working, "Zzz" when asleep.
private struct PrinterDrawing: View {
    var asleep: Bool
    var working: Bool
    @State private var paper = false
    @State private var bob = false

    var body: some View {
        ZStack {
            // Paper.
            RoundedRectangle(cornerRadius: 10)
                .fill(.white)
                .frame(width: 150, height: 150)
                .overlay(Image(systemName: "photo.fill").font(.system(size: 54)).foregroundStyle(Theme.blue.opacity(0.6)))
                .shadow(color: Theme.ink.opacity(0.12), radius: 0, y: 4)
                .offset(y: working ? (paper ? 110 : 20) : (asleep ? 20 : 110))
                .opacity(asleep ? 0 : 1)
            // Body.
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(asleep ? Theme.muted : Theme.green)
                .frame(width: 280, height: 150)
                .overlay {
                    HStack(spacing: 50) {
                        eye
                        eye
                    }
                    .offset(y: -10)
                }
                .overlay(alignment: .bottom) {
                    Capsule().fill(Theme.ink.opacity(0.35)).frame(width: 190, height: 14).padding(.bottom, 18)
                }
                .shadow(color: Theme.ink.opacity(0.18), radius: 0, y: 8)
                .offset(y: bob ? -6 : 0)
            if asleep {
                Text("Z z z")
                    .font(Theme.font(44))
                    .foregroundStyle(Theme.purple)
                    .offset(x: 140, y: -120)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: false)) { paper = true }
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { bob = true }
        }
    }

    private var eye: some View {
        Group {
            if asleep {
                Capsule().fill(.white).frame(width: 34, height: 8)
            } else {
                Circle().fill(.white).frame(width: 30, height: 30)
                    .overlay(Circle().fill(Theme.ink).frame(width: 14, height: 14))
            }
        }
    }
}

/// Colored pieces falling.
private struct Confetti: View {
    @State private var fall = false
    private let colors = [Theme.coral, Theme.yellow, Theme.green, Theme.blue, Theme.purple, Theme.rose]

    var body: some View {
        GeometryReader { geo in
            ForEach(0..<40, id: \.self) { i in
                RoundedRectangle(cornerRadius: 3)
                    .fill(colors[i % colors.count])
                    .frame(width: 12, height: 18)
                    .rotationEffect(.degrees(fall ? Double(i * 47) : 0))
                    .position(x: geo.size.width * CGFloat((i * 37) % 100) / 100,
                              y: fall ? geo.size.height + 40 : -CGFloat((i * 53) % 200))
                    .animation(.easeIn(duration: 2.2 + Double(i % 5) * 0.3).delay(Double(i % 7) * 0.1), value: fall)
            }
        }
        .frame(width: 900)
        .onAppear { fall = true }
    }
}
