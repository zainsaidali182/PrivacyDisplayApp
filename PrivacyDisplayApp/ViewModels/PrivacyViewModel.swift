import Foundation
import Observation
import SwiftUI
import UIKit

@MainActor
@Observable
final class PrivacyViewModel {
    var config: PrivacyConfiguration
    var selectedTab: AppTab = .controls
    var isScreenCaptured: Bool = false
    var screenshotAlertVisible: Bool = false
    var isNotesUnlocked: Bool = true
    var notes: [SecureNoteItem]

    let motionMonitor = MotionPrivacyMonitor()
    let shoulderMonitor = ShoulderSurfingMonitor()

    private var savedSystemBrightness: CGFloat?
    private var captureObserver: NSObjectProtocol?
    private var screenshotObserver: NSObjectProtocol?
    private var defaultsObserver: NSObjectProtocol?
    private var saveWorkItem: DispatchWorkItem?

    enum AppTab: Hashable {
        case controls
        case workspace
        case shortcuts
        case info
    }

    init() {
        let initialConfig = PrivacySharedStore.loadConfiguration()
        self.config = initialConfig
        self.notes = PrivacySharedStore.loadNotes()
        self.isNotesUnlocked = !initialConfig.lockNotesWithBiometrics
        self.isScreenCaptured = Self.currentIsCaptured()
        self.shoulderMonitor.cooldownSeconds = initialConfig.shoulderSurfingCooldown
        observeSystemEvents()
    }

    // MARK: - Computed Properties

    var colorSchemeOverride: ColorScheme? {
        switch config.appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var tiltBoost: Double {
        guard config.isEnabled else { return 0 }
        return motionMonitor.tiltBoost(
            enabled: config.tiltAutoPrivacy,
            thresholdDegrees: config.tiltThresholdDegrees
        )
    }

    var isExtraPersonActive: Bool {
        config.isEnabled && config.shoulderSurfingEnabled && shoulderMonitor.isExtraPersonDetected
    }

    var isShoulderShieldActive: Bool {
        isExtraPersonActive && config.shoulderSurfingAction == .blurShield
    }

    var effectiveIntensity: Double {
        guard config.isEnabled else { return 0 }
        if isExtraPersonActive && config.shoulderSurfingAction == .maxPrivacy {
            return 1.0
        }
        return min(config.intensity + tiltBoost * (1.0 - config.intensity), 1.0)
    }

    var effectiveDimming: Double {
        guard config.isEnabled else { return 0 }
        if isExtraPersonActive && config.shoulderSurfingAction == .maxPrivacy {
            return 0.90
        }
        return min(config.dimming + tiltBoost * 0.45, 0.94)
    }

    var statusSummary: String {
        if !config.isEnabled { return "OFF" }
        if isExtraPersonActive { return "ALERT • 2+ Faces" }
        let pct = Int((effectiveIntensity * 100).rounded())
        return "ON • \(pct)%"
    }

    // MARK: - Actions

    func toggleEnabled() {
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            config.isEnabled.toggle()
        }
        updateMotionMonitoring()
        updateShoulderMonitoring()
        persistNow()
        applyBrightnessPreference()
    }

    func applyPreset(_ preset: PrivacyPreset) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            config.isEnabled = true
            config.intensity = preset.configuration.intensity
            config.dimming = preset.configuration.dimming
            config.position = preset.configuration.position
            config.widthFactor = preset.configuration.widthFactor
            config.sizeScale = preset.configuration.sizeScale
            config.gradientSoftness = preset.configuration.gradientSoftness
            config.opacity = preset.configuration.opacity
            config.orientation = preset.configuration.orientation
            config.shape = preset.configuration.shape
            config.tiltAutoPrivacy = preset.configuration.tiltAutoPrivacy
        }
        persistNow()
        applyBrightnessPreference()
    }

    func resetDefaults() {
        let keepAppearance = config.appearance
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            var reset = PrivacyConfiguration.default
            reset.appearance = keepAppearance
            config = reset
        }
        persistNow()
        applyBrightnessPreference()
    }

    func schedulePersist() {
        saveWorkItem?.cancel()
        let snapshot = config
        let work = DispatchWorkItem { [weak self] in
            PrivacySharedStore.saveConfiguration(snapshot, reloadControls: true)
            Task { @MainActor in
                self?.applyBrightnessPreference()
            }
        }
        saveWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
    }

    func persistNow() {
        saveWorkItem?.cancel()
        PrivacySharedStore.saveConfiguration(config, reloadControls: true)
    }

    /// Refreshes state when returning from background (in case Control Center toggled it).
    func syncFromSharedStore() {
        let latest = PrivacySharedStore.loadConfiguration()
        if latest.isEnabled != config.isEnabled || latest.updatedAt > config.updatedAt {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                config = latest
            }
        }
        updateMotionMonitoring()
        updateShoulderMonitoring()
        applyBrightnessPreference()
    }

    func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .active:
            syncFromSharedStore()
        case .inactive:
            restoreSystemBrightness()
        case .background:
            motionMonitor.stop()
            shoulderMonitor.stop()
            restoreSystemBrightness()
            if config.lockNotesWithBiometrics {
                isNotesUnlocked = false
            }
            persistNow()
        @unknown default:
            break
        }
    }

    func updateMotionMonitoring() {
        if config.isEnabled && config.tiltAutoPrivacy {
            motionMonitor.start()
        } else {
            motionMonitor.stop()
        }
    }

    func updateShoulderMonitoring() {
        shoulderMonitor.cooldownSeconds = config.shoulderSurfingCooldown
        if config.isEnabled && config.shoulderSurfingEnabled {
            shoulderMonitor.start()
        } else {
            shoulderMonitor.stop()
        }
    }

    // MARK: - Foreground Brightness (Official UIScreen.brightness)

    func applyBrightnessPreference() {
        guard config.isEnabled && config.syncForegroundBrightness else {
            restoreSystemBrightness()
            return
        }
        guard let screen = activeWindowScreen() else { return }
        if savedSystemBrightness == nil {
            savedSystemBrightness = screen.brightness
        }
        screen.brightness = CGFloat(config.foregroundBrightness)
    }

    func restoreSystemBrightness() {
        guard let original = savedSystemBrightness,
              let screen = activeWindowScreen() else { return }
        screen.brightness = original
        savedSystemBrightness = nil
    }

    private func activeWindowScreen() -> UIScreen? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })?
            .screen
    }

    // MARK: - Secure Notes CRUD

    func addNote(title: String, body: String) {
        let item = SecureNoteItem(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Untitled Note" : title,
            body: body
        )
        notes.insert(item, at: 0)
        PrivacySharedStore.saveNotes(notes)
    }

    func updateNote(_ note: SecureNoteItem) {
        guard let idx = notes.firstIndex(where: { $0.id == note.id }) else { return }
        var updated = note
        updated.updatedAt = Date()
        notes[idx] = updated
        PrivacySharedStore.saveNotes(notes)
    }

    func deleteNotes(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
        PrivacySharedStore.saveNotes(notes)
    }

    // MARK: - Observers

    private static func currentIsCaptured() -> Bool {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .contains { $0.screen.isCaptured }
    }

    private func observeSystemEvents() {
        captureObserver = NotificationCenter.default.addObserver(
            forName: UIScreen.capturedDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.isScreenCaptured = Self.currentIsCaptured()
            }
        }

        screenshotObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.userDidTakeScreenshotNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.config.protectScreenCapture else { return }
                self.screenshotAlertVisible = true
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2.5))
                    self.screenshotAlertVisible = false
                }
            }
        }

        defaultsObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name(PrivacyConstants.configurationChangedNotification),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let latest = PrivacySharedStore.loadConfiguration()
                if latest != self.config {
                    self.config = latest
                }
            }
        }
    }
}
