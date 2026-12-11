import SwiftUI

/// Screen 1 · Mis fotos: the kid's photos in big tiles, "Agregar fotos", and the
/// two dashed corners grown-ups hold for 3 seconds.
struct HomeView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings

    @State private var studioID: UUID?
    @State private var showAdd = false
    @State private var showParents = false
    @State private var cardWasThere = true
    /// "Seleccionar": tap photos to put them away (archive). Grown-ups can bring them back.
    @State private var selecting = false
    @State private var selected: Set<UUID> = []
    @State private var greetedAt: Date?
    @Environment(\.scenePhase) private var scenePhase

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 24), count: 3)

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                if store.visiblePhotos.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 24) {
                            ForEach(store.visiblePhotos) { photo in
                                Button {
                                    if selecting {
                                        if selected.contains(photo.id) { selected.remove(photo.id) } else { selected.insert(photo.id) }
                                    } else {
                                        studioID = photo.id
                                    }
                                } label: {
                                    PhotoTile(photo: photo)
                                        .overlay {
                                            if selecting {
                                                let on = selected.contains(photo.id)
                                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                                    .strokeBorder(on ? Theme.coral : .clear, lineWidth: 8)
                                                    .background(on ? Color.white.opacity(0.25) : .clear,
                                                                in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                                                    .overlay(alignment: .bottomLeading) {
                                                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                                            .font(.system(size: 44, weight: .bold))
                                                            .foregroundStyle(on ? Theme.coral : .white, .white)
                                                            .shadow(radius: 3)
                                                            .padding(14)
                                                    }
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(settings.t("Abrir foto en el estudio", "Open photo in the studio"))
                            }
                        }
                        .padding(.horizontal, 40)
                        .padding(.top, 4)
                        .padding(.bottom, 80)
                    }
                }
            }

            if selecting { selectionBar }

            ParentCorners { showParents = true }
        }
        // Say hello every time the app opens or comes back.
        .onAppear { greet() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { greet() }
        }
        .fullScreenCover(item: Binding(
            get: { studioID.flatMap { store.photo(id: $0) } },
            set: { studioID = $0?.id }
        )) { photo in
            StudioView(photo: photo)
        }
        .fullScreenCover(isPresented: $showAdd) {
            AddPhotosView()
        }
        .fullScreenCover(isPresented: $showParents) {
            AdultGateView()
        }
        // "Importar sola": when the card shows up, open the import screen by itself.
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                guard settings.autoImport, !showAdd, !showParents, studioID == nil else { continue }
                let here = CardBookmark.reachableFolder() != nil
                if here && !cardWasThere { showAdd = true }
                cardWasThere = here
            }
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 72, height: 72)
                .background(Theme.blue, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: Theme.ink.opacity(0.18), radius: 0, y: 6)
            Text(settings.t("Mis fotos", "My photos"))
                .font(Theme.font(38))
                .foregroundStyle(Theme.ink)
            Spacer()
            if !store.visiblePhotos.isEmpty {
                Button {
                    selecting.toggle()
                    selected = []
                    if selecting { settings.speak("Toca las fotos que quieres guardar", "Tap the photos you want to put away") }
                } label: {
                    Image(systemName: selecting ? "xmark" : "checkmark.circle")
                        .font(.system(size: 30, weight: .bold))
                        .frame(width: 64, height: 64)
                }
                .buttonStyle(KeyCapStyle(color: selecting ? Theme.ink : Theme.blue, radius: 28))
                .accessibilityLabel(settings.t("Seleccionar fotos", "Select photos"))
            }
            Button {
                settings.speak("Agregar fotos", "Add photos")
                showAdd = true
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "sdcard.fill")
                        .font(.system(size: 32, weight: .bold))
                        .frame(width: 64, height: 64)
                        .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    Text(settings.t("Agregar fotos", "Add photos"))
                        .font(Theme.font(26))
                }
                .padding(.leading, 16)
                .padding(.trailing, 28)
                .padding(.vertical, 14)
            }
            .buttonStyle(KeyCapStyle(color: Theme.coral, radius: 32))
        }
        .padding(.horizontal, 40)
        .padding(.top, 28)
        .padding(.bottom, 20)
    }

    private var emptyState: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 120))
                .foregroundStyle(Theme.blue.opacity(0.5))
            Text(settings.t("¡Trae tus fotos de la cámara!", "Bring your photos from the camera!"))
                .font(Theme.font(34))
                .foregroundStyle(Theme.ink)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    /// Bottom bar while selecting: put the chosen photos away (archive).
    private var selectionBar: some View {
        VStack {
            Spacer()
            HStack(spacing: 20) {
                Button {
                    selecting = false
                    selected = []
                } label: {
                    Label(settings.t("Cancelar", "Cancel"), systemImage: "xmark")
                        .font(Theme.font(24))
                        .padding(.horizontal, 26).padding(.vertical, 16)
                }
                .buttonStyle(KeyCapStyle(color: Theme.ink, radius: 28))

                Button {
                    let n = selected.count
                    store.setArchived(selected, true)
                    selected = []
                    selecting = false
                    settings.speak(n == 1 ? "Guardé la foto" : "Guardé las fotos",
                                   n == 1 ? "Photo put away" : "Photos put away")
                } label: {
                    Label(settings.t("Guardar \(selected.count)", "Put away \(selected.count)"),
                          systemImage: "archivebox.fill")
                        .font(Theme.font(24))
                        .padding(.horizontal, 26).padding(.vertical, 16)
                }
                .buttonStyle(KeyCapStyle(color: Theme.coral, radius: 28))
                .disabled(selected.isEmpty)
                .opacity(selected.isEmpty ? 0.5 : 1)
            }
            .padding(.bottom, 30)
        }
    }

    /// "¡Hola!" greeting on launch and whenever the kid comes back to the app (not twice in a row).
    private func greet() {
        if let last = greetedAt, Date().timeIntervalSince(last) < 20 { return }
        greetedAt = Date()
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            if store.visiblePhotos.isEmpty {
                settings.speak("\(settings.helloES) Toca el botón Agregar fotos.", "\(settings.helloEN) Tap Add photos.")
            } else {
                settings.speak("\(settings.helloES) Elige una foto.", "\(settings.helloEN) Pick a photo.")
            }
        }
    }
}

/// A gallery tile with the badges from the design: star (favorite), printer (printed), "¡Nueva!".
struct PhotoTile: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    let photo: Photo
    @State private var image: UIImage?

    var body: some View {
        Color.white
            .frame(height: 260)
            .frame(maxWidth: .infinity)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    ProgressView()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Theme.ink.opacity(0.12), radius: 0, y: 6)
        .overlay(alignment: .topLeading) {
            if photo.favorite {
                badge("star.fill", Theme.yellow, .white).padding(14)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if photo.printed {
                badge("printer", .white, Theme.ink).padding(14)
            }
        }
        .overlay(alignment: .topTrailing) {
            if photo.isNew {
                Text(settings.t("¡Nueva!", "New!"))
                    .font(Theme.font(18))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 4)
                    .background(Theme.coral, in: Capsule())
                    .padding(14)
            }
        }
        .task(id: photo.edit) {
            if photo.edit == PhotoEdit(), let cached = ThumbnailCache.shared.image(photo.id) {
                image = cached
                return
            }
            let url = store.url(for: photo)
            var edit = photo.edit
            edit.caption = ""
            let plain = edit == PhotoEdit()
            let result = await Task.detached(priority: .utility) { () -> UIImage? in
                guard let base = ImageFiles.uiImage(url, maxPixel: 600) else { return nil }
                return plain ? base : PhotoRenderer.compose(base, edit: edit, includeCaption: false, maxSide: 600)
            }.value
            if let result {
                if plain { ThumbnailCache.shared.set(result, photo.id) }
                image = result
            }
        }
    }

    private func badge(_ symbol: String, _ fill: Color, _ fg: Color) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 24, weight: .bold))
            .foregroundStyle(fg)
            .frame(width: 48, height: 48)
            .background(fill, in: Circle())
    }
}

/// Two dashed circles in the bottom corners. Holding either one for 3 seconds opens the adult gate.
struct ParentCorners: View {
    var open: () -> Void

    var body: some View {
        VStack {
            Spacer()
            HStack {
                corner
                Spacer()
                corner
            }
        }
        .padding(14)
    }

    private var corner: some View {
        Circle()
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            .foregroundStyle(Color(hex: 0xB9AFC9))
            .frame(width: 44, height: 44)
            .overlay(Image(systemName: "lock.fill").font(.system(size: 16)).foregroundStyle(Color(hex: 0xB9AFC9)))
            .contentShape(Circle())
            .onLongPressGesture(minimumDuration: 3) { open() }
            .accessibilityLabel("Para papás")
    }
}
