import SwiftUI

@main
struct FotoEstudioApp: App {
    @StateObject private var store = PhotoStore()
    @StateObject private var settings = AppSettings()
    @StateObject private var phomemo = PhomemoPrinter()
    @StateObject private var stickers = StickerStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .environmentObject(settings)
                .environmentObject(phomemo)
                .environmentObject(stickers)
                .preferredColorScheme(.light)
                .tint(Theme.coral)
        }
    }
}
