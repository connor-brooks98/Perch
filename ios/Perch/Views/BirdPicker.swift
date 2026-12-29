import SwiftUI

/// Searches every bird Perch can recognize.
struct BirdPicker: View {
    let choose: (Species) -> Void
    @Environment(Journal.self) private var journal
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var results: [Species] = []
    @State private var error: Error?

    var body: some View {
        NavigationStack {
            List(results, id: \.self) { species in
                Button {
                    choose(species)
                    dismiss()
                } label: {
                    VStack(alignment: .leading) {
                        Text(species.commonName)
                            .foregroundStyle(.primary)
                        if let scientific = species.scientific {
                            Text(scientific)
                                .font(.subheadline)
                                .italic()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .contentMargins(.top, 8, for: .scrollContent)
            .overlay {
                if let error {
                    ContentUnavailableView("Search Failed", systemImage: "wifi.exclamationmark", description: Text(error.localizedDescription))
                } else if results.isEmpty, !search.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .navigationTitle("Choose a Bird")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Bird Name")
            .autocorrectionDisabled()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
            }
            .task(id: search) { await runSearch() }
        }
    }

    private func runSearch() async {
        do {
            try await Task.sleep(for: .milliseconds(200))
            results = try await journal.server.searchCatalog(search)
            error = nil
        } catch {
            if !Task.isCancelled { self.error = error }
        }
    }
}
