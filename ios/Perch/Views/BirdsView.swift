import SwiftUI

struct BirdsView: View {
    enum Order: String, CaseIterable {
        case newest = "Newest Discoveries"
        case recent = "Recently Seen"
        case visits = "Most Visits"
        case name = "Name"
    }

    @Environment(Journal.self) private var journal
    @State private var search = ""
    @AppStorage("birdOrder") private var order = Order.newest

    var body: some View {
        Screen(load: journal.server.birds) { birds in
            let shown = arranged(birds)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 24) {
                    ForEach(shown) { bird in
                        NavigationLink(value: Route.bird(key: bird.speciesKey, name: bird.commonName)) {
                            BirdTile(bird: bird)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .overlay {
                if birds.isEmpty {
                    ContentUnavailableView(
                        "No Birds Yet",
                        systemImage: "bird",
                        description: Text("Each new species joins your collection here.")
                    )
                } else if shown.isEmpty {
                    ContentUnavailableView.search
                }
            }
        }
        .navigationTitle("Birds")
        .searchable(text: $search, prompt: "Search Birds")
        .toolbar {
            Menu("Sort", systemImage: "arrow.up.arrow.down") {
                Picker("Sort", selection: $order) {
                    ForEach(Order.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)) }
                }
            }
        }
    }

    private func arranged(_ birds: [Bird]) -> [Bird] {
        let matches = search.isEmpty ? birds : birds.filter {
            $0.commonName.localizedStandardContains(search)
                || $0.scientific?.localizedStandardContains(search) == true
        }
        return switch order {
        case .newest: matches.sorted { $0.firstSeen > $1.firstSeen }
        case .recent: matches.sorted { $0.lastSeen > $1.lastSeen }
        case .visits: matches.sorted { $0.visits > $1.visits }
        case .name: matches.sorted { $0.commonName.localizedStandardCompare($1.commonName) == .orderedAscending }
        }
    }
}

private struct BirdTile: View {
    let bird: Bird
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Photo(path: bird.thumbnail)
                .aspectRatio(1, contentMode: .fit)
                .overlay(alignment: .topTrailing) {
                    if bird.isNew {
                        Text("New")
                            .font(.footnote.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .glassEffect()
                            .padding(8)
                    }
                }
                .clipShape(.rect(cornerRadius: 20))
                .padding(.bottom, 6)
            Text(bird.commonName)
                .font(.headline)
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
            Text("^[\(bird.visits) visit](inflect: true)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
