import SwiftUI

/// Find it, extracted from TV Remote: type or dictate a title, see its ratings and where it streams.
struct SearchView: View {
    @EnvironmentObject private var store: AppStore
    @State private var words = ""
    @State private var searched = ""
    @State private var titles: [FoundTitle]?
    @State private var problem: String?
    @State private var searching = false
    @State private var showOthers = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                results
            }
            .background(Color("AppBackground"))
            .navigationTitle("Find it")
            .toolbarTitleDisplayMode(.inlineLarge)
            .task { await store.loadServicesIfNeeded() }   // to know which results are on our services
            .onAppear { if titles == nil && problem == nil { fieldFocused = true } }
        }
    }

    private var results: some View {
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
                    let mine = titles.filter { store.isOnMyServices($0) }
                    let others = titles.filter { !store.isOnMyServices($0) }
                    if mine.isEmpty && !others.isEmpty {
                        Text("No results for \u{201C}\(searched)\u{201D} on your services.")
                            .foregroundStyle(.secondary)
                            .padding(.top, 40)
                    }
                    ForEach(mine) { FindCard(title: $0) }
                    if !others.isEmpty {
                        Button(showOthers ? "Hide titles not on your services"
                               : "Show \(others.count) not on your services") { showOthers.toggle() }
                            .font(.subheadline)
                        if showOthers { ForEach(others) { FindCard(title: $0) } }
                    }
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
        .scrollDismissesKeyboard(.immediately)
    }

    /// Always visible, like TV Remote's Find it. (`.searchable` hid the field until you pulled the list down.)
    private var searchBar: some View {
        HStack {
            TextField("Movie or series", text: $words)
                .textFieldStyle(.plain)
                .focused($fieldFocused)
                .padding(.leading, 10)
                .padding(.trailing, words.isEmpty ? 10 : 36)
                .padding(.vertical, 8)
                .background(Color("FieldBackground"), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.accentColor.opacity(0.25)))
                .overlay(alignment: .trailing) {
                    if !words.isEmpty { clearButton }
                }
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit { Task { await find() } }
            Button("Find") { Task { await find() } }
                .singleLineButton()
                .fixedSize()
                .buttonStyle(.borderedProminent)
                .tint(Color("AccentFill"))   // white text needs the darker teal
                .disabled(searching || words.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color("AppBackground"))
    }

    private var clearButton: some View {
        Button {
            words = ""
            fieldFocused = true
        } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.body)
                .foregroundStyle(.secondary)
                .frame(width: 36, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Clear")
    }

    private func find() async {
        let text = words.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        fieldFocused = false
        searched = text
        problem = nil
        showOthers = false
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
