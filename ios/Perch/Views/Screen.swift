import SwiftUI

/// Loads something, then shows it. Keeps the last good copy on screen if a refresh fails.
struct Screen<Value, Content: View>: View {
    @Environment(Journal.self) private var journal
    let load: () async throws -> Value
    @ViewBuilder let content: (Value) -> Content

    @State private var value: Value?
    @State private var error: Error?

    var body: some View {
        Group {
            if let value {
                content(value)
                    .safeAreaInset(edge: .top) {
                        if error != nil { OfflineNote() }
                    }
            } else if let error {
                LoadFailure(error: error) { Task { await reload() } }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .refreshable { await reload() }
        .task(id: journal.revision) { await reload() }
    }

    private func reload() async {
        do {
            value = try await load()
            error = nil
        } catch {
            if !Task.isCancelled { self.error = error }
        }
    }
}

struct LoadFailure: View {
    let error: Error
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Can’t Reach the Feeder", systemImage: "wifi.exclamationmark")
        } description: {
            Text(error.localizedDescription)
        } actions: {
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
        }
    }
}

struct OfflineNote: View {
    var body: some View {
        Label("Couldn’t refresh. Showing what loaded last.", systemImage: "wifi.slash")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .glassEffect()
    }
}
