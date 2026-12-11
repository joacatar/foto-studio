import CoreImage
import SwiftUI
import UIKit
import Vision

/// The "Magia" features that look at the photo. Everything runs on the iPad with
/// Apple's Vision framework: no internet, nothing leaves the device.
enum MagicVision {
    /// "Sticker mágico": cuts the main subject (a person, a pet, a toy…) out of the photo.
    /// Needs a real iPad (not the Simulator).
    static func subjectSticker(from image: UIImage) async -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            let request = VNGenerateForegroundInstanceMaskRequest()
            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            do {
                try handler.perform([request])
                guard let result = request.results?.first else { return nil }
                let buffer = try result.generateMaskedImage(ofInstances: result.allInstances, from: handler,
                                                            croppedToInstancesExtent: true)
                let ci = CIImage(cvPixelBuffer: buffer)
                guard let out = PhotoRenderer.context.createCGImage(ci, from: ci.extent) else { return nil }
                return UIImage(cgImage: out)
            } catch {
                return nil
            }
        }.value
    }

    /// "¿Qué hay?": what the iPad sees, only words from the safe list below (at most two).
    static func whatsThere(_ image: UIImage) async -> [SafeWord] {
        guard let cg = image.cgImage else { return [] }
        return await Task.detached(priority: .userInitiated) { () -> [SafeWord] in
            let request = VNClassifyImageRequest()
            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            guard (try? handler.perform([request])) != nil else { return [] }
            let observations = (request.results ?? [])
                .filter { $0.confidence > 0.3 }
                .sorted { $0.confidence > $1.confidence }
            var words: [SafeWord] = []
            for o in observations {
                guard let word = SafeWord.list[o.identifier] else { continue }
                if !words.contains(word) { words.append(word) }
                if words.count == 2 { break }
            }
            return words
        }.value
    }

    /// The sentence the kid hears.
    static func sentence(_ words: [SafeWord], _ lang: AppLanguage) -> String {
        switch words.count {
        case 0:
            return lang == .es ? "Mmm… no estoy segura. ¿Qué ves tú?" : "Hmm… I'm not sure. What do you see?"
        case 1:
            return lang == .es ? "¡Veo \(words[0].es)!" : "I see \(words[0].en)!"
        default:
            return lang == .es ? "¡Veo \(words[0].es) y \(words[1].es)!" : "I see \(words[0].en) and \(words[1].en)!"
        }
    }
}

/// A word the app is allowed to say about a photo. Anything Vision finds that is
/// not in this list is ignored, so the app never says something odd or unkind.
struct SafeWord: Hashable {
    let es: String
    let en: String

    static let list: [String: SafeWord] = {
        var d: [String: SafeWord] = [:]
        func add(_ ids: [String], _ es: String, _ en: String) {
            for id in ids { d[id] = SafeWord(es: es, en: en) }
        }
        add(["dog", "canine", "puppy"], "un perro", "a dog")
        add(["cat", "feline", "kitten"], "un gato", "a cat")
        add(["bird"], "un pájaro", "a bird")
        add(["fish"], "un pez", "a fish")
        add(["horse"], "un caballo", "a horse")
        add(["rabbit"], "un conejo", "a bunny")
        add(["butterfly"], "una mariposa", "a butterfly")
        add(["insect", "ladybug"], "un bichito", "a little bug")
        add(["duck"], "un pato", "a duck")
        add(["cow"], "una vaca", "a cow")
        add(["ball", "soccer_ball", "sports_ball"], "una pelota", "a ball")
        add(["balloon"], "un globo", "a balloon")
        add(["teddy_bear", "stuffed_animal", "plush"], "un peluche", "a teddy")
        add(["toy", "doll"], "un juguete", "a toy")
        add(["flower", "rose", "sunflower", "daisy"], "una flor", "a flower")
        add(["tree"], "un árbol", "a tree")
        add(["grass", "lawn"], "pasto", "grass")
        add(["sky", "blue_sky"], "el cielo", "the sky")
        add(["cloud", "clouds"], "nubes", "clouds")
        add(["sun", "sunset", "sunrise"], "el sol", "the sun")
        add(["moon"], "la luna", "the moon")
        add(["beach", "sand"], "la playa", "the beach")
        add(["ocean", "sea"], "el mar", "the sea")
        add(["snow"], "nieve", "snow")
        add(["car", "automobile"], "un carro", "a car")
        add(["bicycle", "bike"], "una bici", "a bike")
        add(["bus"], "un autobús", "a bus")
        add(["train"], "un tren", "a train")
        add(["airplane", "aircraft"], "un avión", "an airplane")
        add(["boat"], "un barco", "a boat")
        add(["house", "building"], "una casa", "a house")
        add(["cake", "birthday_cake"], "un pastel", "a cake")
        add(["fruit", "apple", "banana", "strawberry", "orange"], "fruta", "fruit")
        add(["ice_cream"], "un helado", "an ice cream")
        add(["pizza"], "pizza", "pizza")
        add(["cookie"], "una galleta", "a cookie")
        add(["book"], "un libro", "a book")
        add(["shoes", "shoe", "sneaker"], "zapatos", "shoes")
        add(["hat"], "un sombrero", "a hat")
        add(["chair"], "una silla", "a chair")
        add(["bed"], "una cama", "a bed")
        add(["playground", "slide", "swing"], "un parque", "a playground")
        add(["people", "person", "adult", "child", "baby", "portrait"], "a alguien que quieres", "someone you love")
        add(["christmas_tree"], "un árbolito de Navidad", "a Christmas tree")
        add(["rainbow"], "un arcoíris", "a rainbow")
        return d
    }()
}

/// "Mis stickers": the cut-outs the kid made, saved as PNG files in the app.
enum StickerFiles {
    static var folder: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Stickers", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static let cache = NSCache<NSUUID, UIImage>()

    static func url(_ id: UUID) -> URL { folder.appendingPathComponent("\(id.uuidString).png") }

    static func image(_ id: UUID) -> UIImage? {
        if let img = cache.object(forKey: id as NSUUID) { return img }
        guard let img = UIImage(contentsOfFile: url(id).path) else { return nil }
        cache.setObject(img, forKey: id as NSUUID)
        return img
    }

    static func all() -> [UUID] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        return files
            .sorted {
                let a = (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                let b = (try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                return a > b
            }
            .compactMap { UUID(uuidString: $0.deletingPathExtension().lastPathComponent) }
    }
}

@MainActor
final class StickerStore: ObservableObject {
    @Published private(set) var ids: [UUID] = StickerFiles.all()

    func add(_ image: UIImage) -> UUID? {
        // Keep stickers a sensible size.
        let maxSide: CGFloat = 900
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let data = small.pngData() else { return nil }
        let id = UUID()
        guard (try? data.write(to: StickerFiles.url(id))) != nil else { return nil }
        ids.insert(id, at: 0)
        return id
    }

    func deleteAll() {
        for id in ids { try? FileManager.default.removeItem(at: StickerFiles.url(id)) }
        ids = []
    }
}
