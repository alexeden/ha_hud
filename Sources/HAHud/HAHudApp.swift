import SwiftUI

@main
struct HAHudApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        MenuBarExtra("ha_hud", systemImage: "house.fill") {
            DeviceListView(store: store)
        }
        .menuBarExtraStyle(.window)

        Window("ha_hud Settings", id: SettingsView.windowID) {
            SettingsView(store: store)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
    }
}
