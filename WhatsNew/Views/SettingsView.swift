import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var filterText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Show titles added in the last", selection: $store.days) {
                        Text("7 days").tag(7)
                        Text("14 days").tag(14)
                        Text("30 days").tag(30)
                    }
                }

                Section {
                    TextField("Find a service", text: $filterText).autocorrectionDisabled()
                    if store.allServices.isEmpty {
                        Text("The list loads once the Watchmode key works.").foregroundStyle(.secondary)
                    }
                    ForEach(services) { service in
                        Toggle(isOn: binding(service.id)) {
                            HStack(spacing: 10) {
                                // Our apps always show their icon; the other 200 or so load theirs once chosen.
                                if store.selectedServiceIds.contains(service.id)
                                    || StreamingApp.forWatchmodeService(service.name) != nil {
                                    ServiceIcon(name: service.name, serviceId: service.id).frame(width: 28, height: 28)
                                }
                                VStack(alignment: .leading) {
                                    Text(service.name)
                                    Text(WatchOption.Kind(service.type).label).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .tint(Color("AccentFill"))
                    }
                } header: {
                    Text("Your services (\(store.selectedServiceIds.count))")
                } footer: {
                    Text("The New list shows titles added to these. Chosen services are listed first. Find it lists titles on these first, and can show the rest.")
                }

                Section {
                    keyRow("TMDB", "TMDBKey", "Find it, and opening new titles")
                    keyRow("MDBList", "MDBListKey", "Scores")
                    keyRow("Watchmode", "WatchmodeKey", "New list and where-to-watch links")
                } header: {
                    Text("Keys")
                } footer: {
                    Text("Keys go in Config/Local.xcconfig, then run scripts/setup.sh and rebuild. See the README.")
                }

                Section {
                    Button("Refresh Now") { Task { await store.refreshReleases(force: true) } }
                    Button("Clear Saved Data", role: .destructive) {
                        store.clearCaches()
                        Task {
                            await store.loadServicesIfNeeded()
                            await store.refreshReleases(force: true)
                        }
                    }
                }

                Section { Credits() }.listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Color("AppBackground"))
            .navigationTitle("Settings")
            .toolbarTitleDisplayMode(.inlineLarge)
            .task { await store.loadServicesIfNeeded() }
            .onChange(of: store.days) { _, _ in Task { await store.refreshReleases(force: true) } }
        }
    }

    private var services: [Service] {
        let text = filterText.trimmingCharacters(in: .whitespaces)
        let matching = store.allServices.filter { text.isEmpty || $0.name.localizedCaseInsensitiveContains(text) }
        return matching.filter { store.selectedServiceIds.contains($0.id) }
            + matching.filter { !store.selectedServiceIds.contains($0.id) }
    }

    private func binding(_ id: Int) -> Binding<Bool> {
        Binding(get: { store.selectedServiceIds.contains(id) },
                set: { on in if on { store.selectedServiceIds.insert(id) } else { store.selectedServiceIds.remove(id) } })
    }

    private func keyRow(_ name: String, _ info: String, _ use: String) -> some View {
        let set = Net.key(info) != nil
        return LabeledContent {
            Text(set ? "Set" : "Missing").foregroundStyle(set ? Color.secondary : Color("ErrorText"))
        } label: {
            VStack(alignment: .leading) {
                Text(name)
                Text(use).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
