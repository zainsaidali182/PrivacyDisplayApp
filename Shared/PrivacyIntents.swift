import AppIntents
import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// Toggle intent invoked directly by the iOS Control Center ControlWidgetToggle
/// without needing to launch the app.
@available(iOS 18.0, *)
struct TogglePrivacyDisplayIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Toggle Privacy Display"
    static let description = IntentDescription(
        "Turns the in-app Privacy Display filter on or off and syncs the Control Center state."
    )

    @Parameter(title: "Enabled")
    var value: Bool

    init() {}

    init(value: Bool) {
        self.value = value
    }

    func perform() async throws -> some IntentResult {
        PrivacySharedStore.setEnabled(value)
        return .result()
    }
}

/// Optional preset selector intent usable from Apple Shortcuts or the Action Button.
@available(iOS 18.0, *)
enum PrivacyPresetAppEnum: String, AppEnum {
    case commute
    case readingSlot = "reading_slot"
    case louvers
    case subtle

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Privacy Preset")

    static let caseDisplayRepresentations: [PrivacyPresetAppEnum: DisplayRepresentation] = [
        .commute: "Commute",
        .readingSlot: "Reading Slot",
        .louvers: "Micro-Louvers",
        .subtle: "Cafe Subtle"
    ]
}

@available(iOS 18.0, *)
struct ApplyPrivacyPresetIntent: AppIntent {
    static let title: LocalizedStringResource = "Apply Privacy Preset"
    static let description = IntentDescription(
        "Applies a saved Privacy Display preset inside the app."
    )

    @Parameter(title: "Preset")
    var preset: PrivacyPresetAppEnum

    static var parameterSummary: some ParameterSummary {
        Summary("Apply \(\.$preset) privacy preset")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let matched = PrivacyConfiguration.presets.first(where: { $0.id == preset.rawValue }) else {
            return .result(dialog: "Preset not found.")
        }

        var nextConfig = PrivacySharedStore.loadConfiguration()
        nextConfig.isEnabled = true
        nextConfig.intensity = matched.configuration.intensity
        nextConfig.dimming = matched.configuration.dimming
        nextConfig.position = matched.configuration.position
        nextConfig.widthFactor = matched.configuration.widthFactor
        nextConfig.sizeScale = matched.configuration.sizeScale
        nextConfig.gradientSoftness = matched.configuration.gradientSoftness
        nextConfig.opacity = matched.configuration.opacity
        nextConfig.orientation = matched.configuration.orientation
        nextConfig.shape = matched.configuration.shape
        nextConfig.tiltAutoPrivacy = matched.configuration.tiltAutoPrivacy

        PrivacySharedStore.saveConfiguration(nextConfig)
        return .result(dialog: "Applied \(matched.name) privacy preset.")
    }
}

@available(iOS 18.0, *)
struct OpenPrivacyWorkspaceIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Privacy Workspace"
    static let description = IntentDescription(
        "Opens the app directly to the protected workspace."
    )
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        PrivacySharedStore.setEnabled(true)
        return .result()
    }
}

@available(iOS 18.0, *)
struct PrivacyDisplayShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenPrivacyWorkspaceIntent(),
            phrases: [
                "Open \(.applicationName)",
                "Enable privacy screen in \(.applicationName)"
            ],
            shortTitle: "Privacy Workspace",
            systemImageName: "eye.slash.fill"
        )
        AppShortcut(
            intent: ApplyPrivacyPresetIntent(),
            phrases: [
                "Apply privacy preset in \(.applicationName)"
            ],
            shortTitle: "Apply Privacy Preset",
            systemImageName: "slider.horizontal.3"
        )
    }
}
