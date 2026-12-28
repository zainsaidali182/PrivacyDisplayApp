import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// Shared persistence layer backed by an App Group so the main app and
/// the Control Center Widget Extension always read/write the same state.
enum PrivacySharedStore {
    private static let encoder = JSONEncoder()
    private static let decoder = JSONDecoder()

    static var defaults: UserDefaults {
        UserDefaults(suiteName: PrivacyConstants.appGroupID) ?? .standard
    }

    static func loadConfiguration() -> PrivacyConfiguration {
        guard let data = defaults.data(forKey: PrivacyConstants.configurationKey),
              let decoded = try? decoder.decode(PrivacyConfiguration.self, from: data) else {
            return .default
        }
        return decoded.clamped
    }

    static func saveConfiguration(_ configuration: PrivacyConfiguration, reloadControls: Bool = true) {
        var clamped = configuration.clamped
        clamped.updatedAt = Date()
        guard let data = try? encoder.encode(clamped) else { return }
        defaults.set(data, forKey: PrivacyConstants.configurationKey)
        defaults.synchronize()

        NotificationCenter.default.post(
            name: Notification.Name(PrivacyConstants.configurationChangedNotification),
            object: nil
        )

        #if canImport(WidgetKit)
        if reloadControls {
            if #available(iOS 18.0, *) {
                ControlCenter.shared.reloadControls(ofKind: PrivacyConstants.controlWidgetKind)
            }
            WidgetCenter.shared.reloadTimelines(ofKind: PrivacyConstants.statusWidgetKind)
        }
        #endif
    }

    static func isEnabled() -> Bool {
        loadConfiguration().isEnabled
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> PrivacyConfiguration {
        var config = loadConfiguration()
        config.isEnabled = enabled
        saveConfiguration(config)
        return config
    }

    // MARK: - Secure Notes Storage

    static func loadNotes() -> [SecureNoteItem] {
        guard let data = defaults.data(forKey: PrivacyConstants.secureNotesKey),
              let decoded = try? decoder.decode([SecureNoteItem].self, from: data) else {
            return [
                SecureNoteItem(
                    title: "Welcome to Private Notes",
                    body: "This workspace uses the live Privacy Display overlay right inside the app. Adjust intensity, position, orientation, and micro-louvers in the Controls tab."
                ),
                SecureNoteItem(
                    title: "Travel Checklist",
                    body: "Passport, boarding pass PDF in Documents tab, offline codes, and backup contacts."
                )
            ]
        }
        return decoded
    }

    static func saveNotes(_ notes: [SecureNoteItem]) {
        guard let data = try? encoder.encode(notes) else { return }
        defaults.set(data, forKey: PrivacyConstants.secureNotesKey)
    }
}
