import Foundation
import HAHudCore
import Observation

@MainActor @Observable
final class AppStore {
    private(set) var serverAddress: String
    private(set) var entities: [Entity] = []
    private(set) var selected: Set<String>
    private(set) var error: String?
    private(set) var hasLoaded = false

    private var client: HAClient?
    /// Switches the user has flipped that the server has not caught up with.
    private var pending: [String: (on: Bool, until: Date)] = [:]

    private let defaults = UserDefaults.standard

    var isConfigured: Bool { client != nil }

    /// The entities chosen for the menu bar list.
    var shown: [Entity] { entities.filter { selected.contains($0.id) } }

    init() {
        // The environment overrides are for running against a fake server.
        let environment = ProcessInfo.processInfo.environment
        serverAddress =
            environment["HA_HUD_URL"]
            ?? defaults.string(forKey: "serverAddress") ?? ""
        selected = Set(defaults.stringArray(forKey: "selectedEntities") ?? [])
        if let url = HAClient.normalizeURL(serverAddress),
            let token = environment["HA_HUD_TOKEN"] ?? Keychain.readToken()
        {
            client = HAClient(baseURL: url, token: token)
        }
    }

    /// Saves the connection once the server has accepted it. A blank token
    /// keeps the saved one, but only for the same server.
    func connect(address: String, token: String) async throws {
        guard let url = HAClient.normalizeURL(address) else {
            throw ConnectError.badAddress
        }
        var token = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if token.isEmpty {
            guard url == client?.baseURL, let saved = Keychain.readToken() else {
                throw ConnectError.missingToken
            }
            token = saved
        }
        let candidate = HAClient(baseURL: url, token: token)
        let found = try await candidate.entities()
        try Keychain.saveToken(token)
        serverAddress = url.absoluteString
        defaults.set(serverAddress, forKey: "serverAddress")
        client = candidate
        pending = [:]
        entities = found
        hasLoaded = true
        error = nil
    }

    func refresh() async {
        guard let client else { return }
        do {
            var found = try await client.entities()
            // The connection may have changed while this was in flight.
            guard client.baseURL == self.client?.baseURL else { return }
            for index in found.indices {
                let id = found[index].id
                guard let wanted = pending[id] else { continue }
                if found[index].isOn == wanted.on || wanted.until < .now {
                    pending[id] = nil
                } else {
                    found[index].state = wanted.on ? "on" : "off"
                }
            }
            entities = found
            hasLoaded = true
            error = nil
        } catch is CancellationError {
        } catch let failure as URLError where failure.code == .cancelled {
        } catch {
            self.error = error.localizedDescription
        }
    }

    func setPower(_ entity: Entity, on: Bool) async {
        guard let client else { return }
        pending[entity.id] = (on, .now + 5)
        setState(entity.id, on ? "on" : "off")
        do {
            try await client.setPower(entity, on: on)
            await refresh()
        } catch {
            pending[entity.id] = nil
            setState(entity.id, entity.state)
            self.error = error.localizedDescription
        }
    }

    func setSelected(_ id: String, _ isSelected: Bool) {
        if isSelected { selected.insert(id) } else { selected.remove(id) }
        defaults.set(selected.sorted(), forKey: "selectedEntities")
    }

    private func setState(_ id: String, _ state: String) {
        guard let index = entities.firstIndex(where: { $0.id == id }) else {
            return
        }
        entities[index].state = state
    }
}

enum ConnectError: LocalizedError {
    case badAddress
    case missingToken

    var errorDescription: String? {
        switch self {
        case .badAddress: "That doesn't look like a web address."
        case .missingToken: "Paste an access token for this server."
        }
    }
}
