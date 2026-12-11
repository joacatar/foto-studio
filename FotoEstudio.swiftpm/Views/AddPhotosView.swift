import PhotosUI
import SwiftUI

/// Screen 2 · Agregar fotos (card guide, waits for the card) and
/// screen 3 · Fotos nuevas (photos arriving, then "Ver mis fotos").
/// Only copies from the card, never deletes anything on it.
struct AddPhotosView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    enum Stage { case waiting, importing, done }
    @State private var stage: Stage = .waiting
    @State private var result = ImportResult()
    @State private var picker: PickerRequest?

    private var newCount: Int { result.added }

    struct PickerRequest: Identifiable {
        let kind: DocumentPicker.Kind
        var id: String { "\(kind)" }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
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
                    .disabled(stage == .importing)
                    Spacer()
                }
                .padding(24)

                switch stage {
                case .waiting: waiting
                case .importing, .done: arriving
                }
                Spacer()
            }
        }
        .sheet(item: $picker) { request in
            DocumentPicker(kind: request.kind) { urls in
                picker = nil
                guard !urls.isEmpty else { return }
                if request.kind == .folder { CardBookmark.save(urls[0]) }
                runImport(urls, fromFolderPick: request.kind == .folder)
            }
            .ignoresSafeArea()
        }
        .onAppear { sayGuide() }
        // Look for the remembered card every second and a half.
        .task {
            while !Task.isCancelled && stage == .waiting {
                if let folder = CardBookmark.reachableFolder() {
                    runImport([folder], fromBookmark: true)
                    break
                }
                try? await Task.sleep(for: .seconds(1.5))
            }
        }
    }

    // MARK: Screen 2

    private var waiting: some View {
        VStack(spacing: 36) {
            Text(settings.t("Agregar fotos", "Add photos"))
                .font(Theme.font(40))
                .foregroundStyle(Theme.ink)

            HStack(alignment: .top, spacing: 28) {
                step(1, symbol: "camera.fill", second: "sdcard.fill", color: Theme.coral,
                     text: settings.t("Saca la tarjeta de la cámara", "Take the card out of the camera"))
                step(2, symbol: "sdcard.fill", second: "cable.connector", color: Theme.green,
                     text: settings.t("Métela en el lector verde", "Put it in the green reader"))
                step(3, symbol: "ipad.landscape", second: "photo.stack.fill", color: Theme.blue,
                     text: settings.t("¡Mira llegar tus fotos!", "Watch your photos arrive!"))
            }
            .padding(.horizontal, 40)

            HStack(spacing: 20) {
                Button(action: sayGuide) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 34, weight: .bold))
                        .frame(width: Theme.tap, height: Theme.tap)
                }
                .buttonStyle(KeyCapStyle(color: Theme.purple))
                .accessibilityLabel(settings.t("Escuchar otra vez", "Listen again"))

                ProgressView().controlSize(.large)
                Text(settings.t("Esperando tu tarjeta…", "Waiting for your card…"))
                    .font(Theme.font(26, .bold))
                    .foregroundStyle(Theme.muted)
            }

            grownUpSources(title: settings.t("Papás: si la tarjeta no aparece sola", "Grown-ups: if the card doesn't show up by itself"))
                .padding(.top, 10)
        }
    }

    private func step(_ n: Int, symbol: String, second: String, color: Color, text: String) -> some View {
        VStack(spacing: 16) {
            ZStack(alignment: .topLeading) {
                VStack(spacing: 8) {
                    Image(systemName: symbol).font(.system(size: 64, weight: .bold))
                    Image(systemName: second).font(.system(size: 36, weight: .bold)).opacity(0.85)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 200)
                .background(color, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
                .shadow(color: Theme.ink.opacity(0.18), radius: 0, y: 6)

                Text("\(n)")
                    .font(Theme.font(30))
                    .foregroundStyle(color)
                    .frame(width: 52, height: 52)
                    .background(.white, in: Circle())
                    .padding(12)
            }
            Text(text)
                .font(Theme.font(22, .bold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
        }
    }

    private func sayGuide() {
        settings.speak("Uno: saca la tarjeta de la cámara. Dos: métela en el lector verde. Tres: mira llegar tus fotos.",
                       "One: take the card out of the camera. Two: put it in the green reader. Three: watch your photos arrive.")
    }

    // MARK: Screen 3

    private var arriving: some View {
        VStack(spacing: 28) {
            Text(stage == .importing
                 ? settings.t("Llegando tus fotos…", "Your photos are arriving…")
                 : (result.found == 0
                    ? settings.t("No encontré fotos", "No photos found")
                    : newCount == 0
                    ? settings.t("No hay fotos nuevas", "No new photos")
                    : settings.t("¡Llegaron \(newCount) fotos nuevas!", "\(newCount) new photos arrived!")))
                .font(Theme.font(40))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)

            // Progress bar.
            GeometryReader { geo in
                let fraction = stage == .done ? 1 : (store.importTotal == 0 ? 0.05 : Double(store.importDone) / Double(store.importTotal))
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.line)
                    Capsule().fill(Theme.green).frame(width: max(30, geo.size.width * fraction))
                        .animation(.easeOut, value: fraction)
                }
            }
            .frame(width: 640, height: 30)

            if stage == .done && result.found == 0 {
                Text(settings.t("No encontré fotos en «\(result.place)». Elige la tarjeta completa (o la carpeta DCIM) y toca Abrir.",
                                "I found no photos in “\(result.place)”. Choose the whole card (or the DCIM folder) and tap Open."))
                    .font(Theme.font(20, .semibold))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 60)
                grownUpSources(title: settings.t("Papás: probar otra vez", "Grown-ups: try again"))
            } else if stage == .done {
                HStack(spacing: 16) {
                    ForEach(store.lastImported.prefix(6)) { p in
                        NewThumb(photo: p)
                    }
                }

                Label(settings.t("Ya puedes devolver la tarjeta a tu cámara", "You can put the card back in your camera"),
                      systemImage: "camera.fill")
                    .font(Theme.font(22, .bold))
                    .foregroundStyle(Theme.muted)

                Button {
                    settings.speak("Ver mis fotos", "See my photos")
                    dismiss()
                } label: {
                    Label(settings.t("Ver mis fotos", "See my photos"), systemImage: "photo.on.rectangle")
                        .font(Theme.font(30))
                        .padding(.horizontal, 34)
                        .padding(.vertical, 18)
                }
                .buttonStyle(KeyCapStyle(color: Theme.coral, radius: 32))

                grownUpSources(title: settings.t("Papás: traer de otro lugar", "Grown-ups: bring from somewhere else"))
                    .padding(.top, 12)
            }
        }
        .padding(.top, 20)
    }

    /// The three grown-up ways to bring photos.
    private func grownUpSources(title: String) -> some View {
        VStack(spacing: 10) {
            Text(title)
                .font(Theme.font(15, .semibold))
                .foregroundStyle(Theme.muted)
            ImportSourceButtons(
                pickFolder: { picker = PickerRequest(kind: .folder) },
                pickPhotos: { picker = PickerRequest(kind: .photos) },
                fromLibrary: { items in runLibraryImport(items) }
            )
        }
    }

    private func runImport(_ urls: [URL], fromBookmark: Bool = false, fromFolderPick: Bool = false) {
        guard stage != .importing else { return }
        stage = .importing
        settings.speak("¡Ahí vienen tus fotos!", "Here come your photos!")
        Task {
            let r = await store.importPhotos(from: urls)
            // A remembered or chosen folder with no pictures at all: forget it, so the
            // next try asks again instead of looking in the wrong place forever.
            if r.found == 0 && (fromBookmark || fromFolderPick) { CardBookmark.forget() }
            finish(r)
        }
    }

    private func runLibraryImport(_ items: [PhotosPickerItem]) {
        guard stage != .importing else { return }
        stage = .importing
        settings.speak("¡Ahí vienen tus fotos!", "Here come your photos!")
        Task { finish(await store.importFromLibrary(items)) }
    }

    private func finish(_ r: ImportResult) {
        result = r
        withAnimation(.spring) { stage = .done }
        if r.found == 0 {
            settings.speak("No encontré fotos ahí. Pide ayuda a papá o mamá.",
                           "I didn't find photos there. Ask a grown-up for help.")
        } else if r.added == 0 {
            settings.speak("No hay fotos nuevas. Ya puedes devolver la tarjeta a tu cámara.",
                           "No new photos. You can put the card back in your camera.")
        } else {
            settings.speak("¡Llegaron \(r.added) fotos nuevas! Ya puedes devolver la tarjeta a tu cámara.",
                           "\(r.added) new photos arrived! You can put the card back in your camera.")
        }
    }
}

private struct NewThumb: View {
    @EnvironmentObject private var store: PhotoStore
    let photo: Photo
    @State private var image: UIImage?

    var body: some View {
        Color.white
            .frame(width: 120, height: 120)
            .overlay {
                if let image { Image(uiImage: image).resizable().scaledToFill() }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Theme.ink.opacity(0.12), radius: 0, y: 4)
            .task {
                let url = store.url(for: photo)
                image = await Task.detached(priority: .utility) { ImageFiles.uiImage(url, maxPixel: 300) }.value
            }
    }
}
