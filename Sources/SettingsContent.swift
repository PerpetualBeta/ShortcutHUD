import SwiftUI
import AppKit
import IOKit.hid

struct ShortcutHUDSettingsContent: View {
    let delegate: AppDelegate
    /// Kept current by JorvikKit — see `JorvikPermissionWatcher`. This used to
    /// infer Input Monitoring from whether the event tap existed, which reads
    /// "not granted" forever when no hotkey is set, because then no tap is
    /// ever created. It now reads the permission itself, using the closure
    /// pattern JorvikKit documents for apps that link IOKit.
    @StateObject private var inputMonitoring =
        JorvikPermissionWatcher {
            IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
        }

    var body: some View {
        Group {
            Section("Keyboard Shortcut") {
                JorvikShortcutRecorder(
                    label: "Show shortcut HUD",
                    keyCode: Binding(
                        get: { delegate.activationKeyCode },
                        set: { delegate.activationKeyCode = $0 }
                    ),
                    modifiers: Binding(
                        get: { delegate.activationModifiers },
                        set: { delegate.activationModifiers = $0 }
                    ),
                    displayString: { delegate.activationDisplayString() },
                    onChanged: { delegate.persistShortcut() },
                    onClear: {
                        // There is no menu item that opens the HUD, and there
                        // cannot be: showHUD() reads the frontmost app, so
                        // opening it from this app's own menu would only ever
                        // show this app's menus. Clearing therefore leaves no
                        // way in until a new shortcut is recorded here, which
                        // the README now says plainly.
                        delegate.activationKeyCode = 0
                        delegate.activationModifiers = []
                        delegate.persistShortcut()
                    },
                    eventTapToDisable: HotkeyTap.current
                )
            }

            AccessibilityPermissionSettings(
                appName: "ShortcutHUD",
                purpose: "reads the frontmost app's menus to show its shortcuts, so it needs the full grant.",
                caption: "ShortcutHUD needs Accessibility to read app menus."
            )

            Section("Input Monitoring") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Input Monitoring")
                        Spacer()
                        if inputMonitoring.isGranted {
                            Label("Granted", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                                .font(.caption)
                        } else {
                            Button("Grant Access") {
                                JorvikPermissionWatcher.openSettings(pane: .inputMonitoring)
                            }
                            .font(.caption)
                        }
                    }
                    Text("ShortcutHUD needs Input Monitoring to listen for the global hotkey.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            MenuBarVisibilitySettings()

            MenuBarPillSettings { delegate.updateHotkeyState() }
        }
    }
}
