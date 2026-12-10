import SwiftUI

@main
struct WhatsNewApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            TabView {
                NewView()
                    .tabItem { Label("New", systemImage: "sparkles.tv") }
                SearchView()
                    .tabItem { Label("Find it", systemImage: "magnifyingglass") }
                SettingsView()
                    .tabItem { Label("Settings", systemImage: "gearshape") }
            }
            .tint(Color.accentColor)
            .environmentObject(store)
        }
    }
}
