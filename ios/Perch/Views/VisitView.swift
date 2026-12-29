import SwiftUI

/// One visit: the photo, what Perch thinks it is, and ways to put that right.
struct VisitView: View {
    let visit: Visit
    @Environment(Journal.self) private var journal
    @State private var choosingBird = false
    @State private var confirmingNotABird = false
    @State private var failure: String?
    @State private var image: UIImage?

    var body: some View {
        let visit = journal.latest(visit)
        List {
            Section {
                WholePhoto(path: visit.photo) { image = $0 }
                    .listRowInsets(EdgeInsets())
                    .accessibilityLabel("Photo of \(visit.name)")
            }
            Section {
                LabeledContent("Seen", value: visit.capturedAt.formatted(date: .abbreviated, time: .shortened))
                if let scientific = visit.effectiveSpecies.scientific {
                    LabeledContent("Scientific Name") { Text(scientific).italic() }
                }
                LabeledContent("Match", value: visit.confidence.formatted(.percent.precision(.fractionLength(0))))
                if visit.corrected || visit.excluded {
                    LabeledContent("Perch Guessed", value: visit.originalSpecies.commonName)
                }
            }
            if !visit.excluded {
                Section {
                    NavigationLink("All \(visit.name) Visits", value: Route.bird(key: visit.speciesKey, name: visit.name))
                }
            }
            Section {
                Button("Choose a Different Bird…") { choosingBird = true }
                if visit.corrected || visit.excluded {
                    Button("Use Perch’s Guess") { save(.restore) }
                }
                if !visit.excluded {
                    Button("Not a Bird", role: .destructive) { confirmingNotABird = true }
                        .confirmationDialog("Hide this visit?", isPresented: $confirmingNotABird, titleVisibility: .visible) {
                            Button("Not a Bird", role: .destructive) { save(.notABird) }
                        } message: {
                            Text("It leaves every list and count for everyone who uses this feeder.")
                        }
                }
            } header: {
                Text("Wrong Bird?")
            }
        }
        .contentMargins(.top, 8, for: .scrollContent)
        .navigationTitle(visit.excluded ? "Not a Bird" : visit.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let image {
                let photo = Image(uiImage: image)
                ShareLink(item: photo, preview: SharePreview(visit.name, image: photo))
            }
            Button(visit.favorite ? "Remove from Favorites" : "Add to Favorites",
                   systemImage: visit.favorite ? "heart.fill" : "heart") {
                save(.favorite(!visit.favorite))
            }
            .tint(visit.favorite ? .pink : nil)
        }
        .sensoryFeedback(.success, trigger: visit.favorite) { _, isFavorite in isFavorite }
        .sheet(isPresented: $choosingBird) {
            BirdPicker { save(.species($0)) }
        }
        .alert("Not Saved", isPresented: Binding(isPresent: $failure)) {} message: {
            Text(failure ?? "")
        }
    }

    private func save(_ change: VisitChange) {
        Task {
            do {
                try await journal.update(visit, with: change)
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}

private extension Binding where Value == Bool {
    init<Wrapped>(isPresent item: Binding<Wrapped?>) {
        self.init(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
    }
}
