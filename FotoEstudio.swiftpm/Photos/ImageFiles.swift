import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

/// Image file helpers. Not tied to any actor, so they can run in the background.
enum ImageFiles {
    static let imageExtensions: Set<String> = ["jpg", "jpeg", "jpe", "png", "heic", "heif", "bmp", "tif", "tiff"]

    /// All picture files in the given files and folders (folders are searched inside, e.g. DCIM/100MEDIA).
    static func imageFiles(in urls: [URL]) -> [URL] {
        var result: [URL] = []
        let fm = FileManager.default
        for url in urls {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let keys: [URLResourceKey] = [.isRegularFileKey]
                // Looks in every subfolder (e.g. DCIM/100MEDIA, DCIM/Photo). A folder that
                // can't be read is skipped instead of stopping the whole search.
                guard let walker = fm.enumerator(at: url, includingPropertiesForKeys: keys,
                                                 options: [.skipsHiddenFiles, .skipsPackageDescendants],
                                                 errorHandler: { _, _ in true }) else { continue }
                for case let file as URL in walker where isImage(file) {
                    result.append(file)
                }
            } else if isImage(url) {
                result.append(url)
            }
        }
        return result
    }

    static func isImage(_ url: URL) -> Bool {
        imageExtensions.contains(url.pathExtension.lowercased())
    }

    /// Writes a smaller JPEG copy (the "96MP" camera files are huge and mostly upscaled).
    static func saveResized(_ source: URL, to destination: URL, maxPixel: Int) -> Bool {
        guard let image = cgImage(source, maxPixel: maxPixel),
              let dest = CGImageDestinationCreateWithURL(destination as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
        else { return false }
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
        return CGImageDestinationFinalize(dest)
    }

    /// Loads an image already rotated the right way, no bigger than maxPixel on its long side.
    static func cgImage(_ url: URL, maxPixel: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary)
        else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    static func uiImage(_ url: URL, maxPixel: Int) -> UIImage? {
        cgImage(url, maxPixel: maxPixel).map { UIImage(cgImage: $0) }
    }

    static func modificationDate(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date()
    }

    static func fileSize(_ url: URL) -> Int {
        (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
    }
}

/// Remembers the card's folder after the first import, so next time
/// one tap on "import" is enough when the same card is plugged in.
enum CardBookmark {
    private static let key = "cardFolderBookmark"

    static func save(_ folder: URL) {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        if let data = try? folder.bookmarkData() {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    /// The remembered folder, only if it can be reached right now (card plugged in).
    static func reachableFolder() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale) else { return nil }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard (try? url.checkResourceIsReachable()) == true else { return nil }
        if stale { save(url) }
        return url
    }

    static var hasBookmark: Bool { UserDefaults.standard.data(forKey: key) != nil }

    static func forget() { UserDefaults.standard.removeObject(forKey: key) }
}
