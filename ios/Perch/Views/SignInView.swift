import SwiftUI

struct SignInView: View {
    @Environment(Session.self) private var session
    @AppStorage("lastAddress") private var address = ""
    @AppStorage("lastUsername") private var username = "birdwatcher"
    @State private var password = ""
    @State private var isSigningIn = false
    @State private var failure: String?
    @FocusState private var isPasswordFocused: Bool

    private var isComplete: Bool {
        !address.isEmpty && !username.isEmpty && !password.isEmpty
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "bird.fill")
                        .font(.largeTitle)
                        .imageScale(.large)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text("Welcome to Perch")
                        .font(.largeTitle.bold())
                    Text("See who’s visiting your feeder.")
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .listRowBackground(Color.clear)
            }
            Section {
                TextField("Feeder Address", text: $address, prompt: Text("birdfeeder.local:8080"))
                    .textContentType(.URL)
                    .keyboardType(.URL)
                TextField("Username", text: $username)
                    .textContentType(.username)
                SecureField("Password", text: $password)
                    .textContentType(.password)
                    .focused($isPasswordFocused)
                    .onSubmit(signIn)
            } footer: {
                if let failure {
                    Text(failure)
                        .foregroundStyle(.red)
                } else {
                    Text("Use the same address and password you use for Perch in a web browser.")
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            Section {
                Button(action: signIn) {
                    Group {
                        if isSigningIn { ProgressView() } else { Text("Sign In").bold() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .disabled(!isComplete || isSigningIn)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
    }

    private func signIn() {
        guard isComplete, !isSigningIn else { return }
        isSigningIn = true
        failure = nil
        Task {
            defer { isSigningIn = false }
            do {
                try await session.signIn(address: address, username: username, password: password)
            } catch {
                failure = error.localizedDescription
                if case PerchError.unauthorized = error {
                    password = ""
                    isPasswordFocused = true
                }
            }
        }
    }
}
