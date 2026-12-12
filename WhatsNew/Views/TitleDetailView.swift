import SwiftUI

/// A new release opened from the New list: the same card as Find it.
struct TitleDetailView: View {
    @EnvironmentObject private var store: AppStore
    let release: Release

    @State private var title: FoundTitle?
    @State private var problem: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let title {
                    FindCard(title: title)
                    Credits()
                } else if let problem {
                    Text(problem).foregroundStyle(Color("ErrorText")).padding(.top, 40)
                    Button("Try Again") { Task { await load() } }
                        .buttonStyle(.borderedProminent)
                        .tint(Color("AccentFill"))
                } else if release.tmdbId == nil {
                    Text("\(release.title) isn't on TMDB yet, so there are no ratings or links. Try Find it later.")
                        .foregroundStyle(.secondary)
                        .padding(.top, 40)
                } else {
                    ProgressView("Looking it up…").padding(.top, 60)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
        }
        .background(Color("AppBackground"))
        .navigationTitle("Streaming Details")   // the card below already starts with the name
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Streaming Details")
                    .font(.custom("Limelight-Regular", size: 26, relativeTo: .title2))
                    .foregroundStyle(Color("AccentColor"))
                    .singleLineButton()
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)   // has to fit the bar
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .task { if title == nil { await load() } }
    }

    private func load() async {
        guard let id = release.tmdbId else { return }
        problem = nil
        do {
            var found = try await TitleFinder.title(release.mediaType, id: id,
                                                    cached: store.cachedRatings(release.mediaType, id))
            found?.watchmodeId = release.watchmodeId
            if let r = found?.ratings { store.remember(r, type: release.mediaType, id: id) }
            title = found
            if found == nil { problem = "Couldn't find this title on TMDB." }
        } catch is CancellationError {
        } catch {
            problem = error.localizedDescription
        }
    }
}
