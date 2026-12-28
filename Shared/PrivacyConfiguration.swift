import Foundation
import CoreGraphics

enum PrivacyConstants {
    /// Update this identifier to match your Apple Developer Team App Group.
    static let appGroupID = "group.com.example.privacydisplay"
    static let configurationKey = "privacy_display_configuration_v1"
    static let secureNotesKey = "privacy_display_secure_notes_v1"
    static let controlWidgetKind = "com.example.privacydisplay.control"
    static let statusWidgetKind = "com.example.privacydisplay.statuswidget"
    static let configurationChangedNotification = "com.example.privacydisplay.configChanged"
}

enum PrivacyOrientation: String, CaseIterable, Codable, Identifiable {
    case vertical
    case horizontal
    case rightSide
    case leftSide
    case bothSides

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vertical: return "Vertical"
        case .horizontal: return "Horizontal"
        case .rightSide: return "Right Side"
        case .leftSide: return "Left Side"
        case .bothSides: return "Both Sides"
        }
    }

    var arabicTitle: String {
        switch self {
        case .vertical: return "عمودي"
        case .horizontal: return "أفقي"
        case .rightSide: return "الجانب الأيمن"
        case .leftSide: return "الجانب الأيسر"
        case .bothSides: return "الجانبين"
        }
    }

    var systemImage: String {
        switch self {
        case .vertical: return "rectangle.split.1x2"
        case .horizontal: return "rectangle.split.2x1"
        case .rightSide: return "sidebar.right"
        case .leftSide: return "sidebar.left"
        case .bothSides: return "rectangle.split.3x1"
        }
    }
}

enum PrivacyOverlayShape: String, CaseIterable, Codable, Identifiable {
    case gradientBand
    case microLouvers
    case vignette
    case focusWindow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gradientBand: return "Smooth Gradient"
        case .microLouvers: return "Micro-Louvers"
        case .vignette: return "Edge Vignette"
        case .focusWindow: return "Reading Slot"
        }
    }

    var systemImage: String {
        switch self {
        case .gradientBand: return "aqi.medium"
        case .microLouvers: return "line.3.horizontal"
        case .vignette: return "circle.dashed"
        case .focusWindow: return "viewfinder"
        }
    }
}

enum PrivacyAppearancePreference: String, CaseIterable, Codable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

enum ShoulderSurfingAction: String, CaseIterable, Codable, Identifiable {
    case maxPrivacy
    case blurShield

    var id: String { rawValue }

    var title: String {
        switch self {
        case .maxPrivacy: return "Max Privacy (100%)"
        case .blurShield: return "Full Blur Shield"
        }
    }

    var systemImage: String {
        switch self {
        case .maxPrivacy: return "eye.slash.fill"
        case .blurShield: return "rectangle.fill.on.rectangle.fill"
        }
    }
}

struct PrivacyConfiguration: Codable, Equatable {
    var isEnabled: Bool = true
    /// Overall privacy effect strength from 0.0 (off) to 1.0 (100% max).
    var intensity: Double = 0.65
    /// Additional dimming darkness simulating reduced screen brightness (0.0 to 0.92).
    var dimming: Double = 0.45
    /// Normalized position along the active axis (0.0 = leading/top, 0.5 = center, 1.0 = trailing/bottom).
    var position: Double = 0.5
    /// Coverage width/height factor (0.15 to 1.0).
    var widthFactor: Double = 0.55
    /// Scale factor for reading slot or vignette radius (0.4 to 1.6).
    var sizeScale: Double = 1.0
    /// Feather softness for gradient transitions (0.05 to 1.0).
    var gradientSoftness: Double = 0.6
    /// Base alpha opacity of the mask layer (0.1 to 1.0).
    var opacity: Double = 0.85
    /// Active orientation mode.
    var orientation: PrivacyOrientation = .bothSides
    /// Visual pattern/shape of the privacy overlay.
    var shape: PrivacyOverlayShape = .gradientBand
    /// Automatically strengthen dimming when the phone is tilted sideways (CoreMotion).
    var tiltAutoPrivacy: Bool = true
    /// Sensitivity angle in degrees before tilt dimming kicks in (10...45).
    var tiltThresholdDegrees: Double = 22
    /// Detect a second person looking at the screen using front camera + Apple Vision (in-app foreground only).
    var shoulderSurfingEnabled: Bool = false
    /// Action taken when 2 or more faces are detected simultaneously.
    var shoulderSurfingAction: ShoulderSurfingAction = .blurShield
    /// Seconds to hold protection after the extra person leaves the camera view (0.5...5.0).
    var shoulderSurfingCooldown: Double = 1.5
    /// Automatically hide workspace content during screen recording / mirroring.
    var protectScreenCapture: Bool = true
    /// Require Face ID / Touch ID when returning to Secure Notes.
    var lockNotesWithBiometrics: Bool = false
    /// Optionally dim hardware UIScreen.main.brightness while app is active in foreground.
    var syncForegroundBrightness: Bool = false
    /// Target foreground hardware brightness when syncForegroundBrightness is enabled (0.05...1.0).
    var foregroundBrightness: Double = 0.35
    /// User-selected app color scheme.
    var appearance: PrivacyAppearancePreference = .system
    /// Last updated timestamp for debugging/sync checks.
    var updatedAt: Date = Date()

    /// Normalized clamped copy so persisted values are always safe to render.
    var clamped: PrivacyConfiguration {
        var copy = self
        copy.intensity = min(max(intensity, 0), 1)
        copy.dimming = min(max(dimming, 0), 0.92)
        copy.position = min(max(position, 0), 1)
        copy.widthFactor = min(max(widthFactor, 0.15), 1)
        copy.sizeScale = min(max(sizeScale, 0.4), 1.6)
        copy.gradientSoftness = min(max(gradientSoftness, 0.05), 1)
        copy.opacity = min(max(opacity, 0.1), 1)
        copy.tiltThresholdDegrees = min(max(tiltThresholdDegrees, 10), 45)
        copy.shoulderSurfingCooldown = min(max(shoulderSurfingCooldown, 0.5), 5.0)
        copy.foregroundBrightness = min(max(foregroundBrightness, 0.05), 1)
        return copy
    }

    static let `default` = PrivacyConfiguration()

    static let presets: [PrivacyPreset] = [
        PrivacyPreset(
            id: "commute",
            name: "Commute",
            subtitle: "Strong dual-side shading",
            systemImage: "tram.fill",
            configuration: PrivacyConfiguration(
                isEnabled: true,
                intensity: 0.85,
                dimming: 0.55,
                position: 0.5,
                widthFactor: 0.65,
                sizeScale: 0.9,
                gradientSoftness: 0.45,
                opacity: 0.92,
                orientation: .bothSides,
                shape: .gradientBand,
                tiltAutoPrivacy: true
            )
        ),
        PrivacyPreset(
            id: "reading_slot",
            name: "Reading Slot",
            subtitle: "Narrow center focus bar",
            systemImage: "text.aligncenter",
            configuration: PrivacyConfiguration(
                isEnabled: true,
                intensity: 0.9,
                dimming: 0.6,
                position: 0.5,
                widthFactor: 0.42,
                sizeScale: 0.95,
                gradientSoftness: 0.3,
                opacity: 0.95,
                orientation: .vertical,
                shape: .focusWindow,
                tiltAutoPrivacy: true
            )
        ),
        PrivacyPreset(
            id: "louvers",
            name: "Micro-Louvers",
            subtitle: "Classic privacy film pattern",
            systemImage: "line.3.horizontal",
            configuration: PrivacyConfiguration(
                isEnabled: true,
                intensity: 0.72,
                dimming: 0.35,
                position: 0.5,
                widthFactor: 1.0,
                sizeScale: 1.0,
                gradientSoftness: 0.5,
                opacity: 0.78,
                orientation: .bothSides,
                shape: .microLouvers,
                tiltAutoPrivacy: true
            )
        ),
        PrivacyPreset(
            id: "subtle",
            name: "Cafe Subtle",
            subtitle: "Light dimming for dim rooms",
            systemImage: "cup.and.saucer.fill",
            configuration: PrivacyConfiguration(
                isEnabled: true,
                intensity: 0.42,
                dimming: 0.28,
                position: 0.5,
                widthFactor: 0.5,
                sizeScale: 1.15,
                gradientSoftness: 0.85,
                opacity: 0.65,
                orientation: .bothSides,
                shape: .vignette,
                tiltAutoPrivacy: false
            )
        )
    ]
}

struct PrivacyPreset: Identifiable, Equatable {
    let id: String
    let name: String
    let subtitle: String
    let systemImage: String
    let configuration: PrivacyConfiguration
}

struct SecureNoteItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var body: String
    var updatedAt: Date = Date()
}
