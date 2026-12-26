import Foundation

public enum HAError: LocalizedError, Equatable {
    case unauthorized
    case status(Int)

    public var errorDescription: String? {
        switch self {
        case .unauthorized: "Home Assistant rejected the access token."
        case .status(let code): "Home Assistant answered with HTTP \(code)."
        }
    }
}

/// The two parts of the Home Assistant REST API this app needs.
public struct HAClient: Sendable {
    public let baseURL: URL
    private let token: String
    private let session: URLSession

    public init(baseURL: URL, token: String, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.token = token
        self.session = session
    }

    /// Turns what someone types or pastes into a server root. A missing
    /// scheme means `http`, and any path (say, a dashboard URL) is dropped.
    public static func normalizeURL(_ text: String) -> URL? {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.contains("://") { text = "http://" + text }
        guard var parts = URLComponents(string: text),
            let scheme = parts.scheme?.lowercased(),
            scheme == "http" || scheme == "https",
            let host = parts.host, !host.isEmpty
        else { return nil }
        parts.scheme = scheme
        parts.user = nil
        parts.password = nil
        parts.path = ""
        parts.query = nil
        parts.fragment = nil
        return parts.url
    }

    public func entities() async throws -> [Entity] {
        try Entity.decodeStates(await send(request("api/states")))
    }

    public func setPower(_ entity: Entity, on: Bool) async throws {
        let service = on ? "turn_on" : "turn_off"
        var request = request("api/services/\(entity.domain)/\(service)")
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["entity_id": entity.id])
        _ = try await send(request)
    }

    func request(_ path: String) -> URLRequest {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10
        return request
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        if code == 401 { throw HAError.unauthorized }
        guard (200..<300).contains(code) else { throw HAError.status(code) }
        return data
    }
}
