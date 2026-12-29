import Foundation

/// Remembers which feeder this phone is signed in to.
@Observable
final class Session {
    private(set) var journal: Journal?

    init() {
        journal = Keychain.load().map(Journal.init)
    }

    func signIn(address: String, username: String, password: String) async throws {
        let server = PerchServer(
            address: try PerchServer.address(from: address),
            username: username.trimmingCharacters(in: .whitespaces),
            password: password
        )
        try await check(server)
        try Keychain.save(server)
        journal = Journal(server: server)
    }

    /// iOS turns away the first local request while it asks for Local Network access.
    /// Keep trying while that question is on screen.
    private func check(_ server: PerchServer) async throws {
        for _ in 0..<15 {
            do {
                _ = try await server.today()
                return
            } catch URLError.notConnectedToInternet {
                try await Task.sleep(for: .seconds(1))
            }
        }
        _ = try await server.today()
    }

    func signOut() {
        Keychain.clear()
        PerchServer.forgetCachedPhotos()
        PhotoStore.shared.clear()
        journal = nil
    }
}
