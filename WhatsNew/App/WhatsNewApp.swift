import SwiftUI

@main
struct WhatsNewApp: App {
    @StateObject private var store = AppStore()

    init() {
        // Large titles in Limelight, like an old cinema sign. Small titles keep the system font, which reads better.
        if let font = UIFont(name: "Limelight-Regular", size: 38) {
            UINavigationBar.appearance().largeTitleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: font, maximumPointSize: 52),
                .foregroundColor: UIColor(named: "AccentColor") ?? .label
            ]
        }
    }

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
            .tint(Color("AccentColor"))   // Color.accentColor here turns everything iOS blue
            .environmentObject(store)
        }
    }
}
