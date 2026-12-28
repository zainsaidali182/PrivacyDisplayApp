import SwiftUI

struct ShortcutsGuideView: View {
    var body: some View {
        NavigationStack {
            List {
                // MARK: - Control Center Widget
                Section {
                    GuideStepRow(
                        number: 1,
                        title: "Open Control Center",
                        detail: "Swipe down from the top-right corner of your iPhone."
                    )
                    GuideStepRow(
                        number: 2,
                        title: "Tap + to Add a Control",
                        detail: "Tap the + button in the top-left corner, then select “Add a Control”."
                    )
                    GuideStepRow(
                        number: 3,
                        title: "Add “Privacy Display”",
                        detail: "Find this app’s ControlWidget toggle. You can toggle ON/OFF without opening the app — state syncs via App Group."
                    )
                } header: {
                    Label("Control Center Quick Toggle", systemImage: "switch.2")
                } footer: {
                    Text("Uses Apple’s official ControlWidget & SetValueIntent APIs (iOS 18+). Also assignable to the Lock Screen and Action Button.")
                }

                // MARK: - System-Wide Dimming Shortcut
                Section {
                    GuideStepRow(
                        number: 1,
                        title: "Open Apple Shortcuts",
                        detail: "Create a new shortcut named “System Dim Privacy”."
                    )
                    GuideStepRow(
                        number: 2,
                        title: "Add Reduce White Point",
                        detail: "Add action “Set White Point” → Toggle (or On). In Settings → Accessibility → Display & Text Size → Reduce White Point, set 75%–90%."
                    )
                    GuideStepRow(
                        number: 3,
                        title: "Add Low Light Zoom (Optional)",
                        detail: "In Settings → Accessibility → Zoom, set Zoom Filter to “Low Light” and Zoom Region to Full Screen, then add “Set Zoom” in your shortcut."
                    )
                    GuideStepRow(
                        number: 4,
                        title: "Add Brightness & Dark Mode",
                        detail: "Add “Set Brightness” (e.g., 15%–25%) and “Set Appearance” (Dark), then pin this shortcut to Control Center or the Action Button."
                    )

                    Button {
                        openSettingsURL("shortcuts://")
                    } label: {
                        Label("Open Shortcuts App", systemImage: "arrow.up.forward.app.fill")
                            .foregroundStyle(.indigo)
                    }

                    Button {
                        openSettingsURL(UIApplication.openSettingsURLString)
                    } label: {
                        Label("Open iOS Settings", systemImage: "gear")
                    }
                } header: {
                    Label("Closest System-Wide Alternative", systemImage: "sun.min.fill")
                } footer: {
                    Text("Because iOS forbids third-party apps from changing Reduce White Point or drawing overlays over other apps, an Apple Shortcut is the only official one-tap method that dims the entire system.")
                }

                // MARK: - Honest Technical Limits
                Section("What iOS Allows vs. Blocks") {
                    LimitRow(
                        title: "In-app Privacy Overlay & Workspace",
                        status: .supported,
                        detail: "Full gradient, micro-louvers, vignette, reading slot, browser, notes, and PDF viewer."
                    )
                    LimitRow(
                        title: "Control Center Toggle (ON/OFF)",
                        status: .supported,
                        detail: "Native ControlWidget synced via App Group and App Intents."
                    )
                    LimitRow(
                        title: "Second Person Detection (Camera / Vision)",
                        status: .supported,
                        detail: "Runs 100% on-device while this app is open (front camera, ~5 FPS). Frames are never saved."
                    )
                    LimitRow(
                        title: "Tilt Auto-Dim & Capture Shield",
                        status: .supported,
                        detail: "CoreMotion roll detection & UIScreen capture hiding inside this app."
                    )
                    LimitRow(
                        title: "Background Camera / Draw Over Other Apps",
                        status: .blocked,
                        detail: "Blocked by iOS sandboxing and privacy rules. Cannot run over other apps."
                    )
                    LimitRow(
                        title: "True Viewing-Angle Blocking",
                        status: .blocked,
                        detail: "Requires dedicated hardware (or a physical privacy screen protector film)."
                    )
                }
            }
            .navigationTitle("Setup & Limits")
        }
    }

    private func openSettingsURL(_ string: String) {
        guard let url = URL(string: string) else { return }
        UIApplication.shared.open(url)
    }
}

private struct GuideStepRow: View {
    let number: Int
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.indigo, in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 3)
    }
}

private struct LimitRow: View {
    enum SupportStatus {
        case supported
        case blocked
    }

    let title: String
    let status: SupportStatus
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: status == .supported ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(status == .supported ? .green : .red)
                .font(.body)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
