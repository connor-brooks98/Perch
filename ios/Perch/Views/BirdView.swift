import SwiftUI

/// Everything the feeder knows about one species.
struct BirdView: View {
    let key: String
    let name: String
    @Environment(Journal.self) private var journal
    @State private var pager = VisitPager()
    @State private var visitCount = 0

    var body: some View {
        Screen(load: load) { bird in
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    Photo(path: bird.cover.photo)
                        .aspectRatio(4 / 3, contentMode: .fit)
                        .clipShape(.rect(cornerRadius: 26))
                    BirdSummary(bird: bird)
                    AboutBird(bird: bird)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Visits")
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        VisitGrid(pager: pager, columns: 3, fetch: fetch) { $0.speciesKey == key }
                    }
                }
                .padding()
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(name)
    }

    private func load() async throws -> BirdProfile {
        var bird = try await journal.bird(key: key)
        // The server looks up a new species in the background. Give it a moment.
        for _ in 0..<2 where bird.enrichment.isPending {
            try await Task.sleep(for: .seconds(1.5))
            bird = try await journal.bird(key: key)
        }
        // Coming back from a visit keeps your place unless the album changed.
        if visitCount != bird.visits || pager.visits.first?.id != bird.gallery.first?.id {
            visitCount = bird.visits
            pager.start(with: page(bird))
        }
        return bird
    }

    private func fetch(_ cursor: String?) async throws -> VisitPage {
        page(try await journal.bird(key: key, cursor: cursor))
    }

    private func page(_ bird: BirdProfile) -> VisitPage {
        VisitPage(detections: bird.gallery, nextCursor: bird.nextCursor)
    }
}

private struct BirdSummary: View {
    let bird: BirdProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let scientific = bird.scientific {
                Text(scientific)
                    .italic()
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .top) {
                Stat(title: "Visits", value: bird.visits.formatted())
                Stat(title: "First Seen", value: bird.firstSeen.formatted(.dateTime.month().day()))
                Stat(title: "Busiest", value: bird.busiestHours.first.map(Hour.label) ?? "–")
            }
        }
        .padding(20)
        .card()
    }
}

private struct AboutBird: View {
    let bird: BirdProfile

    var body: some View {
        let about = bird.enrichment
        if about.introduction != nil || about.referenceImage != nil {
            VStack(alignment: .leading, spacing: 12) {
                Text("About")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 16) {
                    if let introduction = about.introduction {
                        Text(introduction)
                    }
                    if let image = about.referenceImage {
                        Photo(path: image.src)
                            .aspectRatio(3 / 2, contentMode: .fit)
                            .clipShape(.rect(cornerRadius: 14))
                            .accessibilityLabel("Reference photo of \(bird.commonName)")
                        credit(image)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    HStack(spacing: 20) {
                        if let url = about.sources.wikipedia { Link("Wikipedia", destination: url) }
                        if let url = about.sources.inaturalist { Link("iNaturalist", destination: url) }
                    }
                    .font(.subheadline)
                }
                .padding(20)
                .card()
            }
        }
    }

    @ViewBuilder
    private func credit(_ image: Enrichment.ReferenceImage) -> some View {
        let text = Text("Photo: \(image.creator), \(image.license.uppercased())")
        if let source = image.source {
            Link(destination: source) { text }
        } else {
            text
        }
    }
}
