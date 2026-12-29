import SwiftUI

enum Route: Hashable {
    case visit(Visit)
    case bird(key: String, name: String)
    case history
}

extension EnvironmentValues {
    @Entry var zoomNamespace: Namespace.ID?
}

/// A tab's navigation, where photos zoom open into their visit.
struct PerchStack<Root: View>: View {
    @ViewBuilder let root: Root
    @Namespace private var zoom

    var body: some View {
        NavigationStack {
            root
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .visit(let visit):
                        VisitView(visit: visit)
                            .navigationTransition(.zoom(sourceID: visit.id, in: zoom))
                    case .bird(let key, let name):
                        BirdView(key: key, name: name)
                    case .history:
                        HistoryView()
                    }
                }
        }
        .environment(\.zoomNamespace, zoom)
    }
}

struct VisitLink<Label: View>: View {
    let visit: Visit
    @ViewBuilder let label: Label
    @Environment(\.zoomNamespace) private var zoom

    var body: some View {
        NavigationLink(value: Route.visit(visit)) {
            if let zoom {
                label.matchedTransitionSource(id: visit.id, in: zoom)
            } else {
                label
            }
        }
        .buttonStyle(.plain)
    }
}
