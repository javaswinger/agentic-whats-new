import SwiftUI

/// Find it, extracted from TV Remote: type or dictate a title, see its ratings and where it streams.
struct SearchView: View {
    @EnvironmentObject private var store: AppStore
    @State private var words = ""
    @State private var searched = ""
    @State private var titles: [FoundTitle]?
    @State private var problem: String?
    @State private var searching = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {   // lazy: links load only for cards scrolled to
                    if let problem {
                        Text(problem).foregroundStyle(Color("ErrorText")).padding(.top, 40)
                        Button("Try Again") { Task { await find() } }
                            .buttonStyle(.borderedProminent)
                            .tint(Color("AccentFill"))
                    } else if searching {
                        ProgressView("Looking it up…").padding(.top, 60)
                    } else if let titles {
                        if titles.isEmpty {
                            Text("Nothing found for \u{201C}\(searched)\u{201D}. Check the spelling, or try fewer words.")
                                .foregroundStyle(.secondary)
                                .padding(.top, 40)
                        }
                        ForEach(titles) { FindCard(title: $0) }
                        if !titles.isEmpty { Credits() }
                    } else {
                        ContentUnavailableView("Find a title", systemImage: "magnifyingglass",
                                               description: Text("Type or dictate a movie or series to see its ratings and where it streams."))
                            .padding(.top, 40)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
            }
            .background(Color("AppBackground"))
            .navigationTitle("Find it")
            .searchable(text: $words, prompt: "Movie or series")
            .onSubmit(of: .search) { Task { await find() } }
        }
    }

    private func find() async {
        let text = words.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        searched = text
        problem = nil
        searching = true
        defer { searching = false }
        do {
            let found = try await TitleFinder.search(text, cached: store.freshRatings)
            for title in found { if let r = title.ratings { store.remember(r, type: title.mediaType, id: title.tmdbId) } }
            titles = found
        } catch is CancellationError {
        } catch {
            titles = nil
            problem = error.localizedDescription
        }
    }
}
