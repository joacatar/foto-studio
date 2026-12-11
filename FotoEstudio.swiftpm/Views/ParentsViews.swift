import AVFoundation
import Photos
import PhotosUI
import SwiftUI

/// Screen 12 · Puerta de adultos: dark, a padlock, and two circles that must be
/// held at the same time for 3 seconds (hard for a young kid to trigger by accident).
struct AdultGateView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var leftDown = false
    @State private var rightDown = false
    @State private var progress: CGFloat = 0
    @State private var unlocked = false
    @State private var holdTask: Task<Void, Never>?

    var body: some View {
        if unlocked {
            ParentZoneView { dismiss() }
        } else {
            gate
        }
    }

    private var gate: some View {
        ZStack {
            Theme.ink.ignoresSafeArea()
            VStack(spacing: 34) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "house.fill")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .frame(width: Theme.tap, height: Theme.tap)
                    }
                    .buttonStyle(KeyCapStyle(color: .white))
                    Spacer()
                }
                Spacer()
                Image(systemName: "lock.fill")
                    .font(.system(size: 90))
                    .foregroundStyle(Theme.yellow)
                Text(settings.t("Para papás", "For grown-ups"))
                    .font(Theme.font(40))
                    .foregroundStyle(.white)
                Text(settings.t("Mantén presionados los dos círculos al mismo tiempo 3 segundos",
                                "Hold both circles at the same time for 3 seconds"))
                    .font(Theme.font(20, .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                HStack(spacing: 220) {
                    holdCircle(isDown: $leftDown)
                    holdCircle(isDown: $rightDown)
                }
                .padding(.top, 20)
                Spacer()
                Spacer()
            }
            .padding(24)
        }
        .onChange(of: leftDown && rightDown) { _, both in
            holdTask?.cancel()
            if both {
                withAnimation(.linear(duration: 3)) { progress = 1 }
                holdTask = Task {
                    try? await Task.sleep(for: .seconds(3))
                    if !Task.isCancelled && leftDown && rightDown { unlocked = true }
                }
            } else {
                withAnimation(.easeOut(duration: 0.2)) { progress = 0 }
            }
        }
    }

    private func holdCircle(isDown: Binding<Bool>) -> some View {
        ZStack {
            Circle().stroke(.white.opacity(0.25), lineWidth: 12)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Theme.yellow, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Circle().fill(isDown.wrappedValue ? .white.opacity(0.3) : .white.opacity(0.1)).padding(14)
        }
        .frame(width: 130, height: 130)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in if !isDown.wrappedValue { isDown.wrappedValue = true } }
                .onEnded { _ in isDown.wrappedValue = false }
        )
    }
}

/// Screen 13 · Zona de papás.
struct ParentZoneView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var phomemo: PhomemoPrinter
    @EnvironmentObject private var stickers: StickerStore

    var done: () -> Void

    @State private var confirmDelete = false
    @State private var testResult: Bool?
    @State private var showPicker = false
    @State private var importMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                printersSection
                limitsSection
                photosSection
                Section(settings.t("Idioma de la voz", "Voice language")) {
                    Picker(settings.t("Idioma", "Language"), selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle(settings.t("Decir en voz alta cada botón", "Say every button out loud"), isOn: $settings.voiceLabels)
                    TextField(settings.t("Nombre del niño o niña (para saludar)", "Child's name (for the greeting)"),
                              text: $settings.kidName)
                    VoiceChooser()
                }
                Section {
                    Toggle(settings.t("Mi cuento (voz a texto)", "My story (speech to text)"), isOn: $settings.magicStory)
                    Toggle(settings.t("Colorear", "Coloring page"), isOn: $settings.magicColoring)
                    Toggle(settings.t("Sticker mágico (recorta lo principal de la foto)", "Magic sticker (cuts out the main subject)"), isOn: $settings.magicSticker)
                    Toggle(settings.t("¿Qué hay? (dice lo que ve, palabras seguras)", "What's there? (says what it sees, safe words)"), isOn: $settings.magicWhatsThere)
                } header: {
                    Text(settings.t("Magia", "Magic"))
                } footer: {
                    Text(settings.t("Todo funciona en el iPad, sin internet.", "Everything runs on the iPad, no internet."))
                }
                Section(settings.t("Bloqueo (Acceso guiado)", "Lock (Guided Access)")) {
                    Text(settings.t("""
                    1. Ajustes > Accesibilidad > Acceso guiado: actívalo y pon un código.
                    2. Abre Foto Estudio y presiona 3 veces el botón de arriba del iPad.
                    3. Toca "Iniciar". Para salir: 3 veces el botón y tu código.
                    """, """
                    1. Settings > Accessibility > Guided Access: turn it on and set a passcode.
                    2. Open Foto Estudio and press the top button 3 times.
                    3. Tap "Start". To exit: press the button 3 times and enter your passcode.
                    """))
                    .font(.callout)
                }
                Section {
                    Button {
                        done()
                    } label: {
                        Text(settings.t("Listo, volver a la app", "Done, back to the app"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle(settings.t("Zona de papás", "Parents' zone"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(settings.t("Listo", "Done")) { done() }
                }
            }
            .confirmationDialog(settings.t("¿Borrar todas las fotos de la app? La tarjeta no se toca.",
                                           "Delete all photos in the app? The card is not touched."),
                                isPresented: $confirmDelete, titleVisibility: .visible) {
                Button(settings.t("Borrar todo", "Delete all"), role: .destructive) { store.deleteAll() }
            }
            .alert(testResult == true ? settings.t("Enviado a la Phomemo", "Sent to the Phomemo")
                                      : settings.t("No se pudo imprimir", "Couldn't print"),
                   isPresented: Binding(get: { testResult != nil }, set: { if !$0 { testResult = nil } })) {
                Button("OK") {}
            }
            .alert(importMessage ?? "", isPresented: Binding(get: { importMessage != nil }, set: { if !$0 { importMessage = nil } })) {
                Button("OK") {}
            }
            .sheet(isPresented: $showPicker) {
                DocumentPicker(kind: .folder) { urls in
                    showPicker = false
                    guard let folder = urls.first else { return }
                    CardBookmark.save(folder)
                    Task {
                        let r = await store.importPhotos(from: [folder])
                        if r.found == 0 { CardBookmark.forget() }
                        importMessage = r.found == 0
                            ? settings.t("No encontré fotos en «\(r.place)».", "No photos found in “\(r.place)”.")
                            : settings.t("Encontré \(r.found) fotos en «\(r.place)», \(r.added) nuevas.",
                                         "Found \(r.found) photos in “\(r.place)”, \(r.added) new.")
                    }
                }
                .ignoresSafeArea()
            }
        }
    }

    private var printersSection: some View {
        Section {
            LabeledContent("Phomemo", value: phomemo.printerName ?? settings.t("Sin conectar", "Not connected"))
            LabeledContent(settings.t("Estado", "Status"), value: phomemoStatus)
            Button(settings.t("Conectar Phomemo", "Connect Phomemo")) { phomemo.connectNow() }
            if phomemo.status == .failed || (phomemo.status == .searching && !phomemo.nearby.isEmpty) {
                DisclosureGroup(settings.t("¿No la encuentra? Elígela aquí (\(phomemo.nearby.count))",
                                           "Can't find it? Pick it here (\(phomemo.nearby.count))")) {
                    if phomemo.nearby.isEmpty {
                        Text(settings.t("No veo ningún aparato Bluetooth. Revisa que la impresora esté prendida y cerca, y cierra la app Phomemo si está abierta.",
                                        "No Bluetooth devices seen. Check the printer is on and close by, and close the Phomemo app if it's open."))
                            .font(.callout).foregroundStyle(.secondary)
                    }
                    ForEach(phomemo.nearby) { d in
                        Button {
                            phomemo.connect(to: d.id)
                        } label: {
                            LabeledContent(d.name, value: d.rssi > -60 ? settings.t("muy cerca", "very close")
                                                    : d.rssi > -80 ? settings.t("cerca", "close") : settings.t("lejos", "far"))
                        }
                    }
                }
            }
            Button(settings.t("Imprimir prueba en la Phomemo", "Print a test on the Phomemo")) { printTest() }
            if phomemo.printerName != nil {
                Button(settings.t("Olvidar esta Phomemo", "Forget this Phomemo"), role: .destructive) { phomemo.forget() }
            }
            LabeledContent(settings.t("Impresora de hojas", "Sheet printer"),
                           value: settings.airPrinterName.isEmpty ? settings.t("Ninguna", "None") : settings.airPrinterName)
            Button(settings.t("Elegir impresora de hojas (AirPrint)", "Choose sheet printer (AirPrint)")) {
                AirPrinter.choosePrinter(current: settings.airPrinterURL) { printer in
                    settings.airPrinterURL = printer.url
                    settings.airPrinterName = printer.displayName
                }
            }
            if settings.airPrinterURL != nil {
                Button(settings.t("Quitar impresora de hojas", "Remove sheet printer"), role: .destructive) {
                    settings.airPrinterURL = nil
                    settings.airPrinterName = ""
                }
            }
        } header: {
            Text(settings.t("Impresoras", "Printers"))
        } footer: {
            Text(settings.t("Phomemo: enciéndela y la app se conecta sola, sin emparejar en Bluetooth. Papel: rollos de 57 mm. Hojas: con una impresora elegida, tu peque imprime con un toque y sin preguntas; la impresora usa el papel que tenga (foto 4x6 si lo tiene).",
                            "Phomemo: turn it on and the app connects by itself, no Bluetooth pairing. Paper: 57 mm rolls. Sheets: with a printer chosen, your kid prints with one tap and no questions; the printer uses whatever paper it has (4x6 photo paper if available)."))
        }
    }

    private var limitsSection: some View {
        Section(settings.t("Límites", "Limits")) {
            Stepper(value: $settings.colorPerDay, in: 0...20) {
                Text(settings.t("Hojas a color por día: \(settings.colorPerDay)", "Color sheets per day: \(settings.colorPerDay)"))
            }
            LabeledContent(settings.t("Blanco y negro y stickers", "Black and white and stickers"),
                           value: settings.t("Sin límite", "Unlimited"))
            LabeledContent(settings.t("Color usado hoy", "Color used today"),
                           value: "\(settings.colorUsedToday) / \(settings.colorPerDay)")
            Button(settings.t("Reiniciar el uso de hoy", "Reset today's use")) { settings.resetColorToday() }
        }
    }

    private var photosSection: some View {
        Section(settings.t("Fotos", "Photos")) {
            LabeledContent(settings.t("Fotos en la app", "Photos in the app"), value: "\(store.photos.count)")
            Toggle(settings.t("Importar sola al meter la tarjeta", "Import by itself when the card is plugged in"),
                   isOn: $settings.autoImport)
            Button(settings.t("Elegir carpeta o tarjeta", "Choose folder or card")) {
                CardBookmark.forget()
                showPicker = true
            }
            NavigationLink(settings.t("Corregir cuentos", "Fix stories")) {
                FixStoriesView()
            }
            NavigationLink(settings.t("Compartir o guardar en Fotos del iPad", "Share or save to the iPad's Photos")) {
                SharePhotosView()
            }
            NavigationLink(settings.t("Fotos guardadas por tu peque (\(store.archivedPhotos.count))",
                                      "Photos your kid put away (\(store.archivedPhotos.count))")) {
                ArchivedPhotosView()
            }
            Button(settings.t("Borrar fotos de la app", "Delete photos from the app"), role: .destructive) {
                confirmDelete = true
            }
            AddMyStickers()
            if !stickers.ids.isEmpty {
                Button(settings.t("Borrar Mis stickers (\(stickers.ids.count))", "Delete My stickers (\(stickers.ids.count))"), role: .destructive) {
                    stickers.deleteAll()
                }
            }
        }
    }

    private var phomemoStatus: String {
        switch phomemo.status {
        case .bluetoothOff: return settings.t("Bluetooth apagado o sin permiso", "Bluetooth off or not allowed")
        case .idle: return settings.t("Sin conectar", "Not connected")
        case .searching: return settings.t("Buscando…", "Searching…")
        case .connecting: return settings.t("Conectando…", "Connecting…")
        case .ready: return settings.t("Lista", "Ready")
        case .printing: return settings.t("Imprimiendo…", "Printing…")
        case .failed: return settings.t("No se encontró o falló", "Not found or failed")
        }
    }

    /// A test card: a heart, a gray ramp and text, to check darkness and alignment.
    private func printTest() {
        let size = CGSize(width: 384, height: 300)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor.black.setFill()
            UIBezierPath(cgPath: PhotoShape.heart.path(in: CGRect(x: 10, y: 10, width: 150, height: 150)).cgPath).fill()
            for i in 0..<8 {
                UIColor(white: CGFloat(i) / 7, alpha: 1).setFill()
                ctx.fill(CGRect(x: 180 + i * 25, y: 30, width: 25, height: 110))
            }
            ("Foto Estudio" as NSString).draw(at: CGPoint(x: 20, y: 190),
                                             withAttributes: [.font: Theme.uiFont(44), .foregroundColor: UIColor.black])
        }
        phomemo.print(image) { ok in testResult = ok }
    }
}

/// Grown-ups fix words the speech recognition got wrong.
private struct FixStoriesView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        List {
            let withStories = store.photos.filter { !$0.edit.caption.isEmpty }
            if withStories.isEmpty {
                Text(settings.t("Todavía no hay cuentos.", "No stories yet."))
                    .foregroundStyle(.secondary)
            }
            ForEach(withStories) { photo in
                StoryRow(photo: photo)
            }
        }
        .navigationTitle(settings.t("Corregir cuentos", "Fix stories"))
    }
}

private struct StoryRow: View {
    @EnvironmentObject private var store: PhotoStore
    let photo: Photo
    @State private var text = ""
    @State private var thumb: UIImage?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Color.gray.opacity(0.1)
                .frame(width: 80, height: 80)
                .overlay { if let thumb { Image(uiImage: thumb).resizable().scaledToFill() } }
                .clipShape(RoundedRectangle(cornerRadius: 12))
            TextField("", text: $text, axis: .vertical)
                .onSubmit(save)
                .onChange(of: text) { _, _ in save() }
        }
        .onAppear { text = photo.edit.caption }
        .task {
            let url = store.url(for: photo)
            thumb = await Task.detached(priority: .utility) { ImageFiles.uiImage(url, maxPixel: 200) }.value
        }
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.modify(photo.id) { $0.edit.caption = trimmed }
    }
}

/// Pick the voice that reads to the kid, and how to get nicer free voices.
private struct VoiceChooser: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var selected = ""
    @State private var voices: [AVSpeechSynthesisVoice] = []

    var body: some View {
        Group {
            Picker(settings.t("Voz", "Voice"), selection: $selected) {
                Text(settings.t("Automática (la mejor instalada)", "Automatic (best installed)")).tag("")
                ForEach(voices, id: \.identifier) { v in
                    Text("\(v.name) · \(Speaker.qualityLabel(v, settings.language)) · \(v.language)").tag(v.identifier)
                }
            }
            .onChange(of: selected) { _, id in
                Speaker.setChosenVoiceID(id.isEmpty ? nil : id, for: settings.language)
            }
            Button(settings.t("Probar la voz", "Try the voice")) {
                Speaker.shared.say(settings.t("\(settings.helloES) Qué foto tan bonita.", "\(settings.helloEN) What a pretty photo."),
                                   language: settings.language)
            }
            Text(settings.t("""
            Para una voz más natural (gratis): en el iPad ve a Ajustes > Accesibilidad > Contenido leído > Voces > Español, elige una voz que diga "Mejorada" o "Premium" (por ejemplo Mónica o Paulina) y toca descargar. Luego vuelve aquí: la app la usa sola.
            """, """
            For a more natural voice (free): on the iPad go to Settings > Accessibility > Spoken Content > Voices > English, pick a voice marked "Enhanced" or "Premium" and download it. Then come back: the app uses it by itself.
            """))
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .onAppear(perform: reload)
        .onChange(of: settings.language) { _, _ in reload() }
    }

    private func reload() {
        voices = Speaker.voices(for: settings.language)
        selected = Speaker.chosenVoiceID(settings.language) ?? ""
    }
}

/// Photos the kid put away from Mis fotos. Grown-ups bring them back or delete them for good.
/// Either way they are not imported again from the card.
struct ArchivedPhotosView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    @State private var selected: Set<UUID> = []
    @State private var confirmDelete = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 4)

    var body: some View {
        Group {
            if store.archivedPhotos.isEmpty {
                ContentUnavailableView(settings.t("No hay fotos guardadas", "No photos put away"),
                                       systemImage: "archivebox",
                                       description: Text(settings.t("Cuando tu peque guarda fotos desde Mis fotos, aparecen aquí.",
                                                                    "When your kid puts photos away from My photos, they show up here.")))
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(store.archivedPhotos) { photo in
                            let on = selected.contains(photo.id)
                            PhotoTile(photo: photo)
                                .frame(height: 200)
                                .clipped()
                                .overlay(alignment: .bottomLeading) {
                                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 34, weight: .bold))
                                        .foregroundStyle(on ? Color.accentColor : .white, .white)
                                        .shadow(radius: 3)
                                        .padding(10)
                                }
                                .onTapGesture {
                                    if on { selected.remove(photo.id) } else { selected.insert(photo.id) }
                                }
                        }
                    }
                    .padding()
                    Text(settings.t("Las fotos guardadas o borradas no se vuelven a importar de la tarjeta.",
                                    "Photos put away or deleted are not imported again from the card."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 30)
                }
            }
        }
        .navigationTitle(settings.t("Fotos guardadas", "Put-away photos"))
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Button(settings.t("Todas", "All")) { selected = Set(store.archivedPhotos.map(\.id)) }
                    .disabled(store.archivedPhotos.isEmpty)
                Spacer()
                Button(settings.t("Devolver a Mis fotos", "Back to My photos")) {
                    store.setArchived(selected, false)
                    selected = []
                }
                .disabled(selected.isEmpty)
                Button(settings.t("Borrar para siempre", "Delete forever"), role: .destructive) {
                    confirmDelete = true
                }
                .disabled(selected.isEmpty)
            }
        }
        .confirmationDialog(settings.t("¿Borrar \(selected.count) foto(s) para siempre? No se puede deshacer. La tarjeta no se toca.",
                                       "Delete \(selected.count) photo(s) forever? This can't be undone. The card is not touched."),
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(settings.t("Borrar para siempre", "Delete forever"), role: .destructive) {
                store.deleteForever(selected)
                selected = []
            }
        }
    }
}

/// Grown-ups add their own pictures to "Mis stickers" (a PNG with a clear background looks best).
struct AddMyStickers: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var stickers: StickerStore
    @State private var items: [PhotosPickerItem] = []
    @State private var showFiles = false
    @State private var message: String?

    var body: some View {
        PhotosPicker(selection: $items, maxSelectionCount: 30, matching: .images) {
            Text(settings.t("Agregar a Mis stickers desde Fotos", "Add to My stickers from Photos"))
        }
        .onChange(of: items) { _, picked in
            guard !picked.isEmpty else { return }
            items = []
            Task {
                var added = 0
                for item in picked {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data), stickers.add(img) != nil { added += 1 }
                }
                report(added)
            }
        }
        Button(settings.t("Agregar a Mis stickers desde Archivos (PNG)", "Add to My stickers from Files (PNG)")) {
            showFiles = true
        }
        .sheet(isPresented: $showFiles) {
            DocumentPicker(kind: .photos) { urls in
                showFiles = false
                var added = 0
                for url in urls {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    if let data = try? Data(contentsOf: url), let img = UIImage(data: data),
                       stickers.add(img) != nil { added += 1 }
                }
                report(added)
            }
            .ignoresSafeArea()
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") {}
        }
    }

    private func report(_ n: Int) {
        message = n == 0 ? settings.t("No se pudo agregar ninguna imagen.", "No pictures could be added.")
                         : settings.t("Agregué \(n) a Mis stickers ✂️.", "Added \(n) to My stickers ✂️.")
    }
}

/// Grown-ups pick photos (with the kid's edits) to share (AirDrop, Messages…) or save in the iPad's Photos app.
struct SharePhotosView: View {
    @EnvironmentObject private var store: PhotoStore
    @EnvironmentObject private var settings: AppSettings
    @State private var selected: Set<UUID> = []
    @State private var busy = false
    @State private var message: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 4)

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(store.visiblePhotos) { photo in
                    let on = selected.contains(photo.id)
                    PhotoTile(photo: photo)
                        .frame(height: 200)
                        .clipped()
                        .overlay(alignment: .bottomLeading) {
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundStyle(on ? Color.accentColor : .white, .white)
                                .shadow(radius: 3)
                                .padding(10)
                        }
                        .onTapGesture {
                            if on { selected.remove(photo.id) } else { selected.insert(photo.id) }
                        }
                }
            }
            .padding()
        }
        .overlay { if busy { ProgressView().controlSize(.large) } }
        .navigationTitle(settings.t("Compartir o guardar", "Share or save"))
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Button(settings.t("Todas", "All")) { selected = Set(store.visiblePhotos.map(\.id)) }
                Spacer()
                Button {
                    Task { await saveToPhotos() }
                } label: {
                    Label(settings.t("Guardar en Fotos", "Save to Photos"), systemImage: "square.and.arrow.down")
                }
                .disabled(selected.isEmpty || busy)
                Button {
                    Task { await share() }
                } label: {
                    Label(settings.t("Compartir", "Share"), systemImage: "square.and.arrow.up")
                }
                .disabled(selected.isEmpty || busy)
            }
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") {}
        }
    }

    /// The chosen photos as the kid made them (shape, colors, stickers, drawing, story).
    private func renderSelected() async -> [UIImage] {
        let jobs = store.visiblePhotos.filter { selected.contains($0.id) }.map { (store.url(for: $0), $0.edit) }
        return await Task.detached(priority: .userInitiated) { () -> [UIImage] in
            jobs.compactMap { (url, edit) -> UIImage? in
                autoreleasepool { () -> UIImage? in
                    guard let base = ImageFiles.uiImage(url, maxPixel: 3000) else { return nil }
                    return edit == PhotoEdit() ? base
                        : PhotoRenderer.compose(base, edit: edit, includeCaption: !edit.caption.isEmpty, maxSide: 3000)
                }
            }
        }.value
    }

    private func saveToPhotos() async {
        busy = true
        defer { busy = false }
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            message = settings.t("Permite que Foto Estudio agregue fotos en Ajustes > Foto Estudio > Fotos.",
                                 "Allow Foto Estudio to add photos in Settings > Foto Estudio > Photos.")
            return
        }
        let images = await renderSelected()
        do {
            try await PHPhotoLibrary.shared().performChanges {
                for img in images { PHAssetChangeRequest.creationRequestForAsset(from: img) }
            }
            message = settings.t("Guardé \(images.count) foto(s) en Fotos.", "Saved \(images.count) photo(s) to Photos.")
            selected = []
        } catch {
            message = settings.t("No se pudieron guardar.", "Couldn't save them.")
        }
    }

    private func share() async {
        busy = true
        let images = await renderSelected()
        // JPEG files share well everywhere (AirDrop, Messages, Mail).
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("Compartir", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var files: [URL] = []
        for (i, img) in images.enumerated() {
            let url = dir.appendingPathComponent("Foto-\(i + 1).jpg")
            if let data = img.jpegData(compressionQuality: 0.9), (try? data.write(to: url)) != nil { files.append(url) }
        }
        busy = false
        guard !files.isEmpty, let view = AirPrinter.hostView, let host = view.window?.rootViewController else { return }
        var top = host
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        let sheet = UIActivityViewController(activityItems: files, applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = top.view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.maxX - 80, y: top.view.bounds.maxY - 60, width: 1, height: 1)
        top.present(sheet, animated: true)
    }
}
