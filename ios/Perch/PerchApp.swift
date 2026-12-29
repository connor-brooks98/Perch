import SwiftUI

@main
struct PerchApp: App {
    @State private var session = Session()

    var body: some Scene {
        WindowGroup {
            Group {
                if let journal = session.journal {
                    MainView()
                        .environment(journal)
                } else {
                    SignInView()
                }
            }
            .environment(session)
        }
    }
}
