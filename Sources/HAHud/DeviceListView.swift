import HAHudCore
import SwiftUI

/// What drops down from the menu bar icon.
struct DeviceListView: View {
    let store: AppStore

    @Environment(\.openWindow) private var openWindow
    @State private var isVisible = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
            if let error = store.error {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }
            Divider()
            HStack {
                Button("Settings", systemImage: "gearshape") { openSettings() }
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            }
            .buttonStyle(.borderless)
            .padding(10)
        }
        .frame(width: 280)
        .background(WindowVisibility(isVisible: $isVisible))
        // Poll only while the list is on screen.
        .task(id: isVisible) {
            while isVisible && !Task.isCancelled {
                await store.refresh()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    @ViewBuilder private var content: some View {
        if !store.isConfigured {
            message("Open Settings to connect to Home Assistant.")
        } else if !store.hasLoaded {
            if store.error == nil {
                ProgressView().controlSize(.small)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
        } else if store.shown.isEmpty {
            message("No devices chosen yet. Pick some in Settings.")
        } else {
            VStack(spacing: 8) {
                ForEach(store.shown) { entity in
                    DeviceRow(entity: entity) { on in
                        Task { await store.setPower(entity, on: on) }
                    }
                }
            }
            .padding(12)
            .scrollsBeyond(rows: 14, count: store.shown.count)
        }
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(12)
    }

    private func openSettings() {
        openWindow(id: SettingsView.windowID)
        // A menu bar app is not frontmost, so its window would open behind.
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}

private struct DeviceRow: View {
    let entity: Entity
    let setPower: @MainActor (Bool) -> Void

    var body: some View {
        HStack {
            Image(systemName: entity.symbol)
                .frame(width: 20)
                .foregroundStyle(entity.isOn ? Color.accentColor : .secondary)
            Text(entity.name).lineLimit(1)
            Spacer()
            if entity.isAvailable {
                Toggle(
                    entity.name,
                    isOn: Binding(get: { entity.isOn }, set: { setPower($0) })
                )
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
            } else {
                Text("Unavailable").font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(height: 22)
    }
}

extension View {
    /// A `ScrollView` has no height of its own in a menu bar window, so it is
    /// only used, at a fixed height, once the list is long.
    @ViewBuilder fileprivate func scrollsBeyond(rows: Int, count: Int)
        -> some View
    {
        if count > rows {
            ScrollView { self }.frame(height: CGFloat(rows) * 30 + 16)
        } else {
            self
        }
    }
}

extension Entity {
    var symbol: String {
        switch domain {
        case "light": isOn ? "lightbulb.fill" : "lightbulb"
        case "fan": "fan"
        case "switch": "powerplug"
        case "humidifier": "humidifier"
        case "siren": "bell"
        default: "switch.2"
        }
    }
}

/// Reports whether the hosting window is on screen. The menu bar window is
/// kept alive when closed, so `onDisappear` cannot be relied on.
private struct WindowVisibility: NSViewRepresentable {
    @Binding var isVisible: Bool

    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ probe: Probe, context: Context) {
        probe.onChange = { isVisible = $0 }
    }

    final class Probe: NSView {
        var onChange: ((Bool) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self)
            guard let window else { return }
            NotificationCenter.default.addObserver(
                self, selector: #selector(report),
                name: NSWindow.didChangeOcclusionStateNotification,
                object: window)
            report()
        }

        @objc private func report() {
            let visible = window?.occlusionState.contains(.visible) ?? false
            // Not during a SwiftUI update pass.
            DispatchQueue.main.async { [weak self] in self?.onChange?(visible) }
        }
    }
}
