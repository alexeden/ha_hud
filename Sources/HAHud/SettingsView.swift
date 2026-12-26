import HAHudCore
import SwiftUI

struct SettingsView: View {
    static let windowID = "settings"

    let store: AppStore

    @State private var address = ""
    @State private var token = ""
    @State private var search = ""
    @State private var connecting = false
    @State private var failure: String?

    private var matches: [Entity] {
        guard !search.isEmpty else { return store.entities }
        return store.entities.filter {
            $0.name.localizedCaseInsensitiveContains(search)
                || $0.id.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connection").font(.headline)
            TextField(
                "Address", text: $address,
                prompt: Text("homeassistant.local:8123"))
            SecureField(
                "Access token", text: $token,
                prompt: Text(
                    store.isConfigured
                        ? "Saved. Paste to replace."
                        : "Long-lived access token"))
            Text(
                "Create a token in Home Assistant under your profile, "
                    + "Security, Long-lived access tokens."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            HStack {
                Button("Connect") { connect() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(connecting || address.isEmpty)
                if connecting { ProgressView().controlSize(.small) }
                if let problem = failure ?? store.error {
                    Text(problem)
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Divider()

            Text("Devices in the menu").font(.headline)
            TextField("Search", text: $search, prompt: Text("Search"))
                .labelsHidden()
            List(matches) { entity in
                Toggle(
                    isOn: Binding(
                        get: { store.selected.contains(entity.id) },
                        set: { store.setSelected(entity.id, $0) })
                ) {
                    Text(entity.name)
                    Text(entity.id).font(.caption).foregroundStyle(.secondary)
                }
                .toggleStyle(.checkbox)
            }
            .frame(height: 300)

            Divider()

            LoginItemToggle()
        }
        .padding(20)
        .frame(width: 440)
        .onAppear { address = store.serverAddress }
        .task { await store.refresh() }
    }

    private func connect() {
        connecting = true
        failure = nil
        Task {
            do {
                try await store.connect(address: address, token: token)
                address = store.serverAddress
                token = ""
            } catch {
                failure = error.localizedDescription
            }
            connecting = false
        }
    }
}
