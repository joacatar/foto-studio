import SwiftUI
import UIKit

/// A color sticker drawn from the iPad's own emoji (nothing to download).
struct EmojiSticker: Hashable, Identifiable {
    let emoji: String
    let es: String
    let en: String
    var id: String { emoji }

    func name(_ lang: AppLanguage) -> String { lang == .es ? es : en }
}

/// The sticker menus the kid picks from, so the choices stay few and easy to find.
enum StickerPack: String, CaseIterable, Identifiable {
    case basicos, navidad, juegos, amarillos, princesas, animalitos, mios

    var id: String { rawValue }

    /// Big picture on the tab.
    var icon: String {
        switch self {
        case .basicos: return "⭐"
        case .navidad: return "🎄"
        case .juegos: return "🎮"
        case .amarillos: return "🍌"
        case .princesas: return "👑"
        case .animalitos: return "🐶"
        case .mios: return "✂️"
        }
    }

    func name(_ lang: AppLanguage) -> String {
        let names: (es: String, en: String)
        switch self {
        case .basicos: names = ("Básicos", "Basics")
        case .navidad: names = ("Navidad", "Christmas")
        case .juegos: names = ("Videojuego", "Video game")
        case .amarillos: names = ("Amarillos", "Yellow things")
        case .princesas: names = ("Princesas y castillos", "Princesses and castles")
        case .animalitos: names = ("Animalitos y monstruos", "Animals and monsters")
        case .mios: names = ("Mis stickers", "My stickers")
        }
        return lang == .es ? names.es : names.en
    }

    /// Emoji stickers in this menu (Básicos also shows the classic ones; Mis stickers shows the saved ones).
    var emojis: [EmojiSticker] {
        func e(_ s: String, _ es: String, _ en: String) -> EmojiSticker { EmojiSticker(emoji: s, es: es, en: en) }
        switch self {
        case .basicos:
            return [e("🌈", "Arcoíris", "Rainbow"), e("💖", "Corazón brillante", "Sparkly heart"),
                    e("✨", "Brillitos", "Sparkles"), e("🎈", "Globo", "Balloon"), e("🌸", "Flor", "Flower"),
                    e("🍦", "Helado", "Ice cream"), e("🎂", "Pastel", "Cake"), e("😀", "Carita feliz", "Happy face")]
        case .navidad:
            return [e("🎄", "Árbol de Navidad", "Christmas tree"), e("🎅", "Papá Noel", "Santa"),
                    e("🤶", "Mamá Noel", "Mrs. Claus"), e("⛄", "Muñeco de nieve", "Snowman"),
                    e("🦌", "Reno", "Reindeer"), e("🎁", "Regalo", "Present"), e("🔔", "Campana", "Bell"),
                    e("🍪", "Galleta", "Cookie"), e("🥛", "Leche", "Milk"), e("🧦", "Calcetín", "Stocking"),
                    e("❄️", "Copo de nieve", "Snowflake"), e("🌟", "Estrella", "Star"), e("🍭", "Caramelo", "Candy"),
                    e("🛷", "Trineo", "Sled"), e("🧣", "Bufanda", "Scarf"), e("🎀", "Lazo", "Bow"),
                    e("🕯️", "Vela", "Candle"), e("🧑‍🎄", "Duende de Navidad", "Christmas elf")]
        case .juegos:
            return [e("🍄", "Hongo", "Mushroom"), e("⭐", "Estrella", "Star"), e("🪙", "Moneda", "Coin"),
                    e("❤️", "Corazón", "Heart"), e("🎮", "Control", "Controller"), e("🏰", "Castillo", "Castle"),
                    e("🐢", "Tortuga", "Turtle"), e("🚀", "Cohete", "Rocket"), e("🏆", "Trofeo", "Trophy"),
                    e("👾", "Marcianito", "Space critter"), e("🧱", "Ladrillos", "Bricks"), e("🔥", "Fuego", "Fire"),
                    e("💎", "Diamante", "Diamond"), e("🏁", "Meta", "Finish flag"), e("🌵", "Cactus", "Cactus")]
        case .amarillos:
            return [e("🍌", "Banana", "Banana"), e("🐤", "Pollito", "Chick"), e("🌞", "Sol", "Sun"),
                    e("🐝", "Abeja", "Bee"), e("😄", "Carita feliz", "Happy face"), e("😎", "Gafas de sol", "Sunglasses"),
                    e("🥽", "Gafas", "Goggles"), e("🥳", "Fiesta", "Party"), e("🌻", "Girasol", "Sunflower"),
                    e("🦆", "Pato", "Duck"), e("🧀", "Queso", "Cheese"), e("🍋", "Limón", "Lemon"),
                    e("🤪", "Carita loca", "Silly face"), e("😂", "Risa", "Laughing")]
        case .princesas:
            return [e("🏰", "Castillo", "Castle"), e("👑", "Corona", "Crown"), e("🦄", "Unicornio", "Unicorn"),
                    e("🧚", "Hada", "Fairy"), e("👸", "Princesa", "Princess"), e("🪄", "Varita mágica", "Magic wand"),
                    e("💎", "Diamante", "Diamond"), e("🦋", "Mariposa", "Butterfly"), e("👠", "Zapato", "Shoe"),
                    e("🌹", "Rosa", "Rose"), e("🧜‍♀️", "Sirena", "Mermaid"), e("🐸", "Rana", "Frog"),
                    e("🐭", "Ratoncito", "Little mouse"), e("🎀", "Lazo", "Bow"), e("🐚", "Concha", "Shell"),
                    e("🎃", "Calabaza", "Pumpkin")]
        case .animalitos:
            return [e("👻", "Fantasmita", "Little ghost"), e("🦖", "Dinosaurio", "Dinosaur"), e("🐉", "Dragón", "Dragon"),
                    e("🐙", "Pulpo", "Octopus"), e("🧸", "Osito", "Teddy bear"), e("🐶", "Perrito", "Puppy"),
                    e("🐱", "Gatito", "Kitty"), e("🐵", "Monito", "Monkey"), e("🐼", "Panda", "Panda"),
                    e("🦁", "León", "Lion"), e("🐰", "Conejo", "Bunny"), e("🐧", "Pingüino", "Penguin"),
                    e("👽", "Marciano", "Alien"), e("🤖", "Robot", "Robot"), e("🐛", "Gusanito", "Caterpillar"),
                    e("🦉", "Búho", "Owl")]
        case .mios:
            return []
        }
    }
}

/// Turns an emoji into a picture (for the screen and for printing).
enum EmojiArt {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(_ emoji: String) -> UIImage {
        if let img = cache.object(forKey: emoji as NSString) { return img }
        let side: CGFloat = 240
        let font = UIFont.systemFont(ofSize: side * 0.8)
        let text = NSAttributedString(string: emoji, attributes: [.font: font])
        let bounds = text.boundingRect(with: CGSize(width: side * 2, height: side * 2), options: .usesLineFragmentOrigin, context: nil)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        let img = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            text.draw(at: CGPoint(x: (side - bounds.width) / 2, y: (side - bounds.height) / 2))
        }
        cache.setObject(img, forKey: emoji as NSString)
        return img
    }
}
