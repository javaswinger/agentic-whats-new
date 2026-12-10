import SwiftUI

/// Titles added to your services in the last N days, newest first, with their scores.
struct NewView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        NavigationStack {
            List {
                if let problem = store.problem {
                    Section { Text(problem).foregroundStyle(Color("ErrorText")) }
                }
                if store.selectedServiceIds.isEmpty && !store.allServices.isEmpty {
                    Section { Text("Choose your services in Settings.").foregroundStyle(.secondary) }
                }
                if !store.isLoading, store.lastFetch != nil, store.visibleReleases.isEmpty {
                    Section {
                        Text("Nothing new on your services in the last \(store.days) days.").foregroundStyle(.secondary)
                    }
                }

                ForEach(store.releasesByDate, id: \.date) { group in
                    Section(Self.heading(group.date)) {
                        ForEach(group.items) { release in
                            NavigationLink(value: release) { ReleaseRow(release: release) }
                        }
                    }
                }

                Section {
                    if let last = store.lastFetch {
                        Text("Updated \(last.formatted(.relative(presentation: .named))). Pull down to refresh.")
                    }
                    if store.possiblyTruncated {
                        Text("Some days had more new titles than Watchmode sends at once, so a few may be missing.")
                    }
                    Credits()
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Color("AppBackground"))
            .navigationTitle("New in \(store.days) days")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Show", selection: $store.filter) {
                        ForEach(AppStore.MediaFilter.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
            }
            .overlay {
                if store.isLoading && store.releases.isEmpty { ProgressView("Finding new titles…") }
            }
            .refreshable { await store.refreshReleases(force: true) }
            .task {
                await store.loadServicesIfNeeded()
                await store.refreshReleases()
            }
            .navigationDestination(for: Release.self) { TitleDetailView(release: $0) }
        }
    }

    /// "Today", "Yesterday", or "Monday, Dec 7".
    static func heading(_ ymd: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        guard let date = f.date(from: ymd) else { return ymd }
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }
}

struct ReleaseRow: View {
    @EnvironmentObject private var store: AppStore
    let release: Release

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AsyncImage(url: release.posterURL.flatMap(URL.init(string:))) { $0.resizable().scaledToFill() }
                placeholder: { Color("ButtonFill") }
                .frame(width: 50, height: 75)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(release.title).font(.headline)
                HStack(spacing: 6) {
                    if let app = StreamingApp.forWatchmodeService(release.serviceName) {
                        AppIcon(app: app).frame(width: 18, height: 18)
                    }
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
                Text(scores).font(.caption).foregroundStyle(.secondary)
            }
        }
        .task { await store.loadRatings(release.mediaType, release.tmdbId) }
    }

    private var subtitle: String {
        var parts = [release.serviceName, release.mediaType.label]
        if let season = release.season, release.mediaType == .show { parts.append("Season \(season)") }
        if release.isOriginal { parts.append("Original") }
        return parts.joined(separator: " · ")
    }

    private var scores: String {
        guard let id = release.tmdbId else { return "No scores available" }
        guard TitleFinder.hasScores else { return "Add an MDBList key for scores" }
        return store.cachedRatings(release.mediaType, id)?.summary ?? "Loading scores…"
    }
}
