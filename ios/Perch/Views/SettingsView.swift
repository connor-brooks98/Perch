import SwiftUI

struct SettingsView: View {
    @Environment(Session.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingSignOut = false

    var body: some View {
        NavigationStack {
            Form {
                if let server = session.journal?.server {
                    Section("Feeder") {
                        LabeledContent("Address", value: server.address.host() ?? "")
                        LabeledContent("Username", value: server.username)
                    }
                }
                Button("Sign Out", role: .destructive) { confirmingSignOut = true }
                    .confirmationDialog("Sign out of Perch?", isPresented: $confirmingSignOut, titleVisibility: .visible) {
                        Button("Sign Out", role: .destructive) { session.signOut() }
                    } message: {
                        Text("Your birds stay safe on the feeder.")
                    }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
