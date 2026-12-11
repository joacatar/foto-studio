import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case es, en
    var id: String { rawValue }
    var label: String { self == .es ? "Español" : "English" }
}

/// Grown-up settings, saved in UserDefaults.
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: "language") }
    }
    /// Speak the name of every button the kid taps (voice guidance for young kids).
    @Published var voiceLabels: Bool {
        didSet { defaults.set(voiceLabels, forKey: "voiceLabels") }
    }
    /// How many color prints the kid can make per day. B&W is unlimited.
    @Published var colorPerDay: Int {
        didSet { defaults.set(colorPerDay, forKey: "colorPerDay") }
    }
    /// The AirPrint printer chosen by a grown-up. Printing goes straight to it, no dialog.
    @Published var airPrinterURL: URL? {
        didSet { defaults.set(airPrinterURL, forKey: "airPrinterURL") }
    }
    @Published var airPrinterName: String {
        didSet { defaults.set(airPrinterName, forKey: "airPrinterName") }
    }
    @Published private(set) var colorUsedToday: Int = 0

    /// Bring photos by itself as soon as the card is plugged in.
    @Published var autoImport: Bool {
        didSet { defaults.set(autoImport, forKey: "autoImport") }
    }
    /// "Magia" switches in the parents' zone.
    @Published var magicStory: Bool { didSet { defaults.set(magicStory, forKey: "magicStory") } }
    @Published var magicColoring: Bool { didSet { defaults.set(magicColoring, forKey: "magicColoring") } }
    @Published var magicSticker: Bool { didSet { defaults.set(magicSticker, forKey: "magicSticker") } }
    @Published var magicWhatsThere: Bool { didSet { defaults.set(magicWhatsThere, forKey: "magicWhatsThere") } }
    /// The child's name, used when the app says hello (set in the parents' zone).
    @Published var kidName: String { didSet { defaults.set(kidName, forKey: "kidName") } }

    init() {
        let d = UserDefaults.standard
        language = AppLanguage(rawValue: d.string(forKey: "language") ?? "") ?? .es
        voiceLabels = d.object(forKey: "voiceLabels") as? Bool ?? true
        colorPerDay = d.object(forKey: "colorPerDay") as? Int ?? 3
        airPrinterURL = d.url(forKey: "airPrinterURL")
        airPrinterName = d.string(forKey: "airPrinterName") ?? ""
        autoImport = d.object(forKey: "autoImport") as? Bool ?? true
        magicStory = d.object(forKey: "magicStory") as? Bool ?? true
        magicColoring = d.object(forKey: "magicColoring") as? Bool ?? true
        magicSticker = d.object(forKey: "magicSticker") as? Bool ?? true
        magicWhatsThere = d.object(forKey: "magicWhatsThere") as? Bool ?? true
        kidName = d.string(forKey: "kidName") ?? ""
        refreshColorCount()
    }

    /// "¡Hola Sofía!" or just "¡Hola!" when no name is set.
    var helloES: String { kidName.isEmpty ? "¡Hola!" : "¡Hola \(kidName)!" }
    var helloEN: String { kidName.isEmpty ? "Hi!" : "Hi \(kidName)!" }

    /// Pick the Spanish or English text.
    func t(_ es: String, _ en: String) -> String { language == .es ? es : en }

    func speak(_ es: String, _ en: String) {
        guard voiceLabels else { return }
        Speaker.shared.say(t(es, en), language: language)
    }

    // MARK: Daily color limit

    var colorLeftToday: Int {
        max(0, colorPerDay - colorUsedToday)
    }

    private static func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func refreshColorCount() {
        let today = Self.todayKey()
        if defaults.string(forKey: "colorDay") != today {
            defaults.set(today, forKey: "colorDay")
            defaults.set(0, forKey: "colorUsed")
        }
        colorUsedToday = defaults.integer(forKey: "colorUsed")
    }

    func useOneColorPrint() {
        refreshColorCount()
        colorUsedToday += 1
        defaults.set(colorUsedToday, forKey: "colorUsed")
    }

    func resetColorToday() {
        defaults.set(0, forKey: "colorUsed")
        refreshColorCount()
    }
}
