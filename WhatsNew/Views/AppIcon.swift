import SwiftUI

/// The app's own icon, or its name if the icon wasn't downloaded. Always square. (From TV Remote.)
struct AppIcon: View {
    let app: StreamingApp

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Color("ButtonFill")
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image = UIImage(named: app.icon) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Text(app.name).font(.footnote.weight(.medium)).singleLineButton().padding(3)
                }
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))  // edge for white or black icons
    }
}

/// Any service's icon: our downloaded one, else Watchmode's logo, else a TV symbol.
struct ServiceIcon: View {
    @EnvironmentObject private var store: AppStore
    let name: String
    let serviceId: Int?

    var body: some View {
        if let app = StreamingApp.forWatchmodeService(name) {
            AppIcon(app: app)
        } else {
            let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
            Color("CardBackground")
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    AsyncImage(url: store.logoURL(serviceId: serviceId)) { $0.resizable().scaledToFill() }
                        placeholder: { Image(systemName: "play.tv").resizable().scaledToFit().padding(5) }
                }
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))
                .accessibilityHidden(true)   // the name is always next to it
        }
    }
}
