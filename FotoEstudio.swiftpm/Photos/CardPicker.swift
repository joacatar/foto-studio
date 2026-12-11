import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// The Files picker, wrapped from UIKit. SwiftUI's `.fileImporter` was unreliable here
/// (it mixes folder and file selection, and sometimes won't open a second time),
/// so the app presents its own picker in a sheet, one kind at a time.
struct DocumentPicker: UIViewControllerRepresentable {
    enum Kind { case folder, photos }

    let kind: Kind
    var picked: ([URL]) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker: UIDocumentPickerViewController
        switch kind {
        case .folder:
            // One folder: the whole card, DCIM, or any folder inside. Every subfolder is searched.
            picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder], asCopy: false)
            picker.allowsMultipleSelection = false
        case .photos:
            // Loose photos: tap "Select", pick several, then "Open".
            picker = UIDocumentPickerViewController(forOpeningContentTypes: [.image], asCopy: false)
            picker.allowsMultipleSelection = true
        }
        picker.shouldShowFileExtensions = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(picked: picked) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let picked: ([URL]) -> Void
        init(picked: @escaping ([URL]) -> Void) { self.picked = picked }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            picked(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {}
    }
}

/// Grown-up buttons for bringing photos when the card isn't found by itself.
/// Three ways: choose the card folder, choose loose photos, or take them from the Photos app.
struct ImportSourceButtons: View {
    @EnvironmentObject private var settings: AppSettings
    var pickFolder: () -> Void
    var pickPhotos: () -> Void
    var fromLibrary: ([PhotosPickerItem]) -> Void

    @State private var libraryItems: [PhotosPickerItem] = []

    var body: some View {
        HStack(spacing: 14) {
            Button(action: pickFolder) {
                Label(settings.t("Elegir la tarjeta o carpeta", "Choose the card or folder"), systemImage: "sdcard")
            }
            Button(action: pickPhotos) {
                Label(settings.t("Elegir fotos sueltas", "Choose single photos"), systemImage: "photo.on.rectangle")
            }
            PhotosPicker(selection: $libraryItems, maxSelectionCount: 200, matching: .images) {
                Label(settings.t("Desde la app Fotos", "From the Photos app"), systemImage: "photo.stack")
            }
            .onChange(of: libraryItems) { _, items in
                guard !items.isEmpty else { return }
                fromLibrary(items)
                libraryItems = []
            }
        }
        .buttonStyle(.bordered)
        .font(Theme.font(16, .semibold))
        .foregroundStyle(Theme.ink)
    }
}

extension PhotoStore {
    /// Brings photos chosen from the iPad's Photos app (for example after using the
    /// Photos app's own "Import" from the card).
    func importFromLibrary(_ items: [PhotosPickerItem]) async -> ImportResult {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("library-import", isDirectory: true)
        try? FileManager.default.removeItem(at: tmp)
        try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        var files: [URL] = []
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
            // The library id keeps the same photo from being added twice.
            let name = (item.itemIdentifier ?? UUID().uuidString)
                .replacingOccurrences(of: "/", with: "_")
            // ".jpg" only so the file is recognized; ImageIO reads HEIC/PNG content regardless.
            let url = tmp.appendingPathComponent("\(name).jpg")
            if (try? data.write(to: url)) != nil { files.append(url) }
        }
        let result = await importPhotos(from: files)
        try? FileManager.default.removeItem(at: tmp)
        return result
    }
}
