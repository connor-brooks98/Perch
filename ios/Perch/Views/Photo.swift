import SwiftUI

/// A photo from the feeder. It fills whatever frame it is given.
struct Photo: View {
    let path: String
    var onLoad: (UIImage) -> Void = { _ in }
    @Environment(Journal.self) private var journal
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Rectangle()
            .fill(.fill.tertiary)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else if failed {
                    Image(systemName: "bird")
                        .font(.title)
                        .foregroundStyle(.tertiary)
                }
            }
            .clipped()
            .contentShape(.rect)
            .task(id: path) {
                if let cached = PhotoStore.shared.cached(path) {
                    image = cached
                    onLoad(cached)
                    return
                }
                do {
                    let loaded = try await PhotoStore.shared.load(path, from: journal.server)
                    withAnimation(.easeOut(duration: 0.2)) { image = loaded }
                    failed = loaded == nil
                    if let loaded { onLoad(loaded) }
                } catch {
                    failed = !Task.isCancelled
                }
            }
    }
}

/// A photo shown whole, in its own shape.
struct WholePhoto: View {
    let path: String
    var onLoad: (UIImage) -> Void = { _ in }
    @State private var ratio: CGFloat = 16 / 9

    var body: some View {
        Photo(path: path) { image in
            if image.size.height > 0 { ratio = image.size.width / image.size.height }
            onLoad(image)
        }
        .aspectRatio(ratio, contentMode: .fit)
    }
}
