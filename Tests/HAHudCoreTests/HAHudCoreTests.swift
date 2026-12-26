import Foundation
import Testing

@testable import HAHudCore

@Test func decodesOnlyToggleableEntitiesSortedByName() throws {
    let json = """
        [
          {"entity_id": "switch.fan_plug", "state": "off",
           "attributes": {"friendly_name": "Plug 10"}},
          {"entity_id": "sensor.temp", "state": "21", "attributes": {}},
          {"entity_id": "switch.other", "state": "unavailable",
           "attributes": {"friendly_name": "Plug 2"}},
          {"entity_id": "light.desk", "state": "on", "attributes": {}}
        ]
        """
    let entities = try Entity.decodeStates(Data(json.utf8))
    #expect(entities.map(\.name) == ["light.desk", "Plug 2", "Plug 10"])
    #expect(entities[0].isOn && entities[0].domain == "light")
    #expect(!entities[1].isAvailable)
}

@Test(arguments: [
    ("homeassistant.local:8123", "http://homeassistant.local:8123"),
    (" 192.168.1.5:8123/ ", "http://192.168.1.5:8123"),
    ("HTTPS://ha.example.com/lovelace/0?x=1", "https://ha.example.com"),
])
func normalizesAddresses(input: String, expected: String) {
    #expect(HAClient.normalizeURL(input)?.absoluteString == expected)
}

@Test(arguments: ["", "ftp://host", "http://"])
func rejectsNonAddresses(input: String) {
    #expect(HAClient.normalizeURL(input) == nil)
}

@Test func requestsCarryTheToken() {
    let client = HAClient(baseURL: URL(string: "http://ha:8123")!, token: "abc")
    let request = client.request("api/states")
    #expect(request.url?.absoluteString == "http://ha:8123/api/states")
    #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer abc")
}
