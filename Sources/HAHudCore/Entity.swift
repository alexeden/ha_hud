import Foundation

/// A Home Assistant entity that can be switched on and off.
public struct Entity: Identifiable, Equatable, Sendable {
    /// Domains whose `turn_on` / `turn_off` services mean what a switch means.
    public static let toggleableDomains: Set<String> = [
        "fan", "humidifier", "input_boolean", "light", "siren", "switch",
    ]

    public let id: String
    public var name: String
    public var state: String

    public init(id: String, name: String, state: String) {
        self.id = id
        self.name = name
        self.state = state
    }

    public var domain: String { String(id.prefix { $0 != "." }) }
    public var isOn: Bool { state == "on" }
    public var isAvailable: Bool { state == "on" || state == "off" }

    /// Decodes the body of `GET /api/states`, keeping only toggleable
    /// entities, sorted by name.
    public static func decodeStates(_ data: Data) throws -> [Entity] {
        struct State: Decodable {
            struct Attributes: Decodable { let friendly_name: String? }
            let entity_id: String
            let state: String
            let attributes: Attributes
        }
        return try JSONDecoder().decode([State].self, from: data)
            .map {
                Entity(
                    id: $0.entity_id,
                    name: $0.attributes.friendly_name ?? $0.entity_id,
                    state: $0.state)
            }
            .filter { toggleableDomains.contains($0.domain) }
            .sorted {
                switch $0.name.localizedStandardCompare($1.name) {
                case .orderedSame: $0.id < $1.id
                case let order: order == .orderedAscending
                }
            }
    }
}
