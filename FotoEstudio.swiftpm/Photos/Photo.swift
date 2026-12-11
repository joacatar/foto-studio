import Foundation

/// Everything the kid changed on a photo. The original file is never touched,
/// so any edit can be undone.
struct PhotoEdit: Codable, Hashable {
    var shape: PhotoShape = .original
    var filter: PhotoFilter = .original
    /// "Varita": automatic touch-up.
    var wand = false
    /// "Blanco y negro" switch.
    var blackWhite = false
    /// Where the photo sits inside the shape, from -1 to 1 on each axis (0 = centered).
    var offsetX: Double = 0
    var offsetY: Double = 0
    /// "Mi cuento": the story the kid told, as text.
    var caption: String = ""
    /// "Pegatinas" and "Dibujar".
    var stickers: [PlacedSticker] = []
    var strokes: [Stroke] = []

    /// The parts that change how the picture's colors look.
    struct Look: Hashable {
        var filter: PhotoFilter
        var wand: Bool
        var blackWhite: Bool
    }
    var look: Look { Look(filter: filter, wand: wand, blackWhite: blackWhite) }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        shape = (try? c.decodeIfPresent(PhotoShape.self, forKey: .shape)) ?? .original
        filter = (try? c.decodeIfPresent(PhotoFilter.self, forKey: .filter)) ?? .original
        wand = (try? c.decodeIfPresent(Bool.self, forKey: .wand)) ?? false
        blackWhite = (try? c.decodeIfPresent(Bool.self, forKey: .blackWhite)) ?? false
        offsetX = (try? c.decodeIfPresent(Double.self, forKey: .offsetX)) ?? 0
        offsetY = (try? c.decodeIfPresent(Double.self, forKey: .offsetY)) ?? 0
        caption = (try? c.decodeIfPresent(String.self, forKey: .caption)) ?? ""
        stickers = (try? c.decodeIfPresent([PlacedSticker].self, forKey: .stickers)) ?? []
        strokes = (try? c.decodeIfPresent([Stroke].self, forKey: .strokes)) ?? []
    }
}

struct Photo: Identifiable, Codable, Hashable {
    let id: UUID
    /// File name inside the app's Photos folder (a resized JPEG copy).
    var fileName: String
    /// Original file name + size, so the same picture isn't imported twice.
    var sourceKey: String
    var takenAt: Date
    var edit = PhotoEdit()
    var favorite = false
    var printed = false
    /// Shows the "¡Nueva!" badge until the kid opens it.
    var isNew = true
    /// Archived photos are hidden from Mis fotos; grown-ups can bring them back or delete them.
    /// They are also not imported again from the card.
    var archived = false

    init(id: UUID, fileName: String, sourceKey: String, takenAt: Date) {
        self.id = id
        self.fileName = fileName
        self.sourceKey = sourceKey
        self.takenAt = takenAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        fileName = try c.decode(String.self, forKey: .fileName)
        sourceKey = try c.decode(String.self, forKey: .sourceKey)
        takenAt = (try? c.decode(Date.self, forKey: .takenAt)) ?? Date()
        edit = (try? c.decodeIfPresent(PhotoEdit.self, forKey: .edit)) ?? PhotoEdit()
        favorite = (try? c.decodeIfPresent(Bool.self, forKey: .favorite)) ?? false
        printed = (try? c.decodeIfPresent(Bool.self, forKey: .printed)) ?? false
        isNew = (try? c.decodeIfPresent(Bool.self, forKey: .isNew)) ?? false
        archived = (try? c.decodeIfPresent(Bool.self, forKey: .archived)) ?? false
    }
}
