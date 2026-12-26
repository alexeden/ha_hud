import ServiceManagement
import SwiftUI

/// Registers the app as a login item. macOS owns the setting, and it can be
/// changed in System Settings, so it is read back rather than stored.
struct LoginItemToggle: View {
    @State private var status = SMAppService.mainApp.status
    @State private var failure: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(
                "Start ha_hud at login",
                isOn: Binding(
                    // Waiting for approval still counts as asked for.
                    get: { status == .enabled || status == .requiresApproval },
                    set: { setEnabled($0) })
            )
            .toggleStyle(.checkbox)
            if status == .requiresApproval {
                Text("macOS needs you to allow it under Login Items.")
                    .font(.caption)
                    .foregroundStyle(.orange)
                Button("Open Login Items") {
                    SMAppService.openSystemSettingsLoginItems()
                }
            }
            if let failure {
                Text(failure).font(.caption).foregroundStyle(.orange)
            }
        }
        .onAppear { refresh() }
        // Coming back from System Settings.
        .onReceive(
            NotificationCenter.default.publisher(
                for: NSApplication.didBecomeActiveNotification)
        ) { _ in refresh() }
    }

    private func refresh() {
        status = SMAppService.mainApp.status
    }

    private func setEnabled(_ enabled: Bool) {
        failure = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            failure = error.localizedDescription
        }
        refresh()
    }
}
