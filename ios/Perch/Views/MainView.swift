import SwiftUI

struct MainView: View {
    @Environment(Journal.self) private var journal
    @Environment(\.scenePhase) private var scenePhase
    @State private var wasInBackground = false

    var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.max.fill") {
                PerchStack { TodayView() }
            }
            Tab("Birds", systemImage: "bird.fill") {
                PerchStack { BirdsView() }
            }
            Tab("Favorites", systemImage: "heart.fill") {
                PerchStack { FavoritesView() }
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .onChange(of: scenePhase) {
            if scenePhase == .background {
                wasInBackground = true
            } else if scenePhase == .active, wasInBackground {
                wasInBackground = false
                journal.refresh()
            }
        }
    }
}
