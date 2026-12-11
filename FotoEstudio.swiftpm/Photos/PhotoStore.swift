import SwiftUI
import UIKit

/// What an import found: pictures seen in the chosen place, and how many were new.
struct ImportResult {
    var found = 0
    var added = 0
    /// Name of the folder that was searched (to tell grown-ups where we looked).
    var place = ""
}

/// the kid's photo library, kept inside the app (copied from the camera card).
@MainActor
final class PhotoStore: ObservableObject {
    @Published private(set) var photos: [Photo] = []
    @Published private(set) var isImporting = false
    /// Import progress: files copied so far and total found.
    @Published private(set) var importDone = 0
    @Published private(set) var importTotal = 0
    /// The photos brought in by the last import (for the "Fotos nuevas" screen).
    @Published private(set) var lastImported: [Photo] = []

    let folder: URL
    private var indexURL: URL { folder.appendingPathComponent("index.json") }

    /// Long side of the copy kept in the app. Plenty for 4x6 prints and stickers.
    static let storedMaxPixel = 3000

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = docs.appendingPathComponent("Photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        load()
    }

    /// What the kid sees in Mis fotos.
    var visiblePhotos: [Photo] { photos.filter { !$0.archived } }
    var archivedPhotos: [Photo] { photos.filter { $0.archived } }

    func setArchived(_ ids: Set<UUID>, _ archived: Bool) {
        var changed = false
        for i in photos.indices where ids.contains(photos[i].id) {
            photos[i].archived = archived
            changed = true
        }
        if changed { save() }
    }

    /// Deletes for good (the copy in the app; the card is never touched). It is
    /// remembered so the same pictures are not imported again from the card.
    func deleteForever(_ ids: Set<UUID>) {
        for p in photos where ids.contains(p.id) {
            try? FileManager.default.removeItem(at: url(for: p))
            try? FileManager.default.removeItem(at: audioURL(for: p.id))
            ThumbnailCache.shared.remove(p.id)
            forgottenKeys.insert(p.sourceKey)
        }
        photos.removeAll { ids.contains($0.id) }
        save()
        UserDefaults.standard.set(Array(forgottenKeys), forKey: "forgottenKeys")
    }

    /// Source keys of deleted photos, so re-importing the card doesn't bring them back.
    private var forgottenKeys: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "forgottenKeys") ?? [])

    func url(for photo: Photo) -> URL {
        folder.appendingPathComponent(photo.fileName)
    }

    func photo(id: UUID) -> Photo? {
        photos.first { $0.id == id }
    }

    // MARK: Saving

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode([Photo].self, from: data) else { return }
        photos = list.filter { FileManager.default.fileExists(atPath: url(for: $0).path) }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(photos) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    func updateEdit(_ edit: PhotoEdit, for id: UUID) {
        modify(id) { $0.edit = edit }
    }

    func modify(_ id: UUID, _ change: (inout Photo) -> Void) {
        guard let i = photos.firstIndex(where: { $0.id == id }) else { return }
        var p = photos[i]
        change(&p)
        guard p != photos[i] else { return }
        photos[i] = p
        save()
    }

    /// Where the recording of the kid's story for this photo is kept ("Mi voz").
    func audioURL(for id: UUID) -> URL {
        let dir = folder.deletingLastPathComponent().appendingPathComponent("Audio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("\(id.uuidString).caf")
    }

    func delete(_ photo: Photo) {
        try? FileManager.default.removeItem(at: url(for: photo))
        try? FileManager.default.removeItem(at: audioURL(for: photo.id))
        photos.removeAll { $0.id == photo.id }
        ThumbnailCache.shared.remove(photo.id)
        save()
    }

    func deleteAll() {
        for p in photos {
            try? FileManager.default.removeItem(at: url(for: p))
            try? FileManager.default.removeItem(at: audioURL(for: p.id))
        }
        photos.removeAll()
        ThumbnailCache.shared.removeAll()
        save()
    }

    // MARK: Import

    /// Copies new pictures from the card (folders or single files). Returns how many were new.
    func importPhotos(from urls: [URL]) async -> ImportResult {
        guard !isImporting else { return ImportResult() }
        isImporting = true
        importDone = 0
        importTotal = 0
        defer { isImporting = false }

        let known = Set(photos.map(\.sourceKey)).union(forgottenKeys)
        let destination = folder
        let maxPixel = Self.storedMaxPixel

        let place = urls.count == 1 ? urls[0].lastPathComponent : "\(urls.count)"
        let (found, newPhotos): (Int, [Photo]) = await Task.detached(priority: .userInitiated) { [weak self] in
            let scoped = urls.map { $0.startAccessingSecurityScopedResource() }
            defer {
                for (url, didStart) in zip(urls, scoped) where didStart {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            // Only the files that are not in the app yet.
            var seen = known
            var todo: [(URL, String)] = []
            let all = ImageFiles.imageFiles(in: urls)
            for file in all {
                let key = "\(file.lastPathComponent)-\(ImageFiles.fileSize(file))"
                if seen.insert(key).inserted { todo.append((file, key)) }
            }
            let total = todo.count
            await MainActor.run { self?.importTotal = total }

            var result: [Photo] = []
            for (index, (file, key)) in todo.enumerated() {
                let id = UUID()
                let name = "\(id.uuidString).jpg"
                let ok = autoreleasepool {
                    ImageFiles.saveResized(file, to: destination.appendingPathComponent(name), maxPixel: maxPixel)
                }
                if ok {
                    result.append(Photo(id: id, fileName: name, sourceKey: key,
                                        takenAt: ImageFiles.modificationDate(file)))
                }
                await MainActor.run { self?.importDone = index + 1 }
            }
            return (all.count, result)
        }.value

        lastImported = newPhotos.sorted { $0.takenAt > $1.takenAt }
        if !newPhotos.isEmpty {
            photos.append(contentsOf: newPhotos)
            photos.sort { $0.takenAt > $1.takenAt }
            save()
        }
        return ImportResult(found: found, added: newPhotos.count, place: place)
    }
}

/// Small preview images for the gallery grid.
final class ThumbnailCache {
    static let shared = ThumbnailCache()
    private let cache = NSCache<NSUUID, UIImage>()

    func image(_ id: UUID) -> UIImage? { cache.object(forKey: id as NSUUID) }
    func set(_ image: UIImage, _ id: UUID) { cache.setObject(image, forKey: id as NSUUID) }
    func remove(_ id: UUID) { cache.removeObject(forKey: id as NSUUID) }
    func removeAll() { cache.removeAllObjects() }
}
