import SwiftUI
import WidgetKit
import AppIntents

/// Native iOS 18+ Control Center toggle using WidgetKit and SetValueIntent.
/// Also assignable to the Lock Screen and Action Button.
@available(iOS 18.0, *)
struct PrivacyDisplayControl: ControlWidget {
    static let kind: String = PrivacyConstants.controlWidgetKind

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(
            kind: Self.kind,
            provider: Provider()
        ) { value in
            ControlWidgetToggle(
                "Privacy Display",
                isOn: value,
                action: TogglePrivacyDisplayIntent()
            ) { isOn in
                Label(
                    isOn ? "ON" : "OFF",
                    systemImage: isOn ? "eye.slash.fill" : "eye.fill"
                )
            }
            .tint(.indigo)
        }
        .displayName("Privacy Display")
        .description("Toggle in-app Privacy Display on or off without opening the app.")
    }
}

@available(iOS 18.0, *)
extension PrivacyDisplayControl {
    struct Provider: ControlValueProvider {
        var previewValue: Bool { true }

        func currentValue() async throws -> Bool {
            PrivacySharedStore.isEnabled()
        }
    }
}
