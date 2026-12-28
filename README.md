# Privacy Display (iOS — SwiftUI + ControlWidget)

A production-structured iOS Privacy Display app built strictly with **official Apple APIs** (`SwiftUI`, `WidgetKit`, `AppIntents`, `CoreMotion`, `WebKit`, `PDFKit`, and `LocalAuthentication`).

## Honest Platform Scope

iOS sandboxing forbids third-party apps from drawing overlays over other apps, changing `Reduce White Point` programmatically, or optically restricting OLED viewing angles without privacy hardware.

Accordingly, this project delivers the **closest genuinely useful real-world app**:

- **In-app Privacy Display engine (`PrivacyOverlayView`)** with Intensity (0%–100%), Dimming, Position, 5 Orientations (`Vertical`, `Horizontal`, `Right Side`, `Left Side`, `Both Sides`), 4 Visual Shapes (`Smooth Gradient`, `Micro-Louvers`, `Edge Vignette`, `Reading Slot`), Coverage Width, Pattern Size, Gradient Softness, and Opacity — all interactive pass-through (`.allowsHitTesting(false)`).
- **Real Private Workspace** protected by the live overlay:
  - Ephemeral Private Web Browser (`WKWebView` with `.nonPersistent()` data store)
  - Private Notes (with optional Face ID / Touch ID lock)
  - Private PDF / Document Viewer (`PDFKit` + `fileImporter`)
- **Smart Protections (official APIs)**:
  - **Second Person Detection (Shoulder Surfing)** via `AVFoundation` front camera + `Vision` (`VNDetectFaceRectanglesRequest`, ~5 FPS, 100% on-device, never saves/uploads frames) — triggers either a **Full Blur Shield** or **Max Privacy (100%)** with configurable hold cooldown.
  - `CoreMotion` side-tilt auto-dimming
  - `UIScreen.isCaptured` recording shield + `UITextField(isSecureTextEntry: true)` screenshot masking + `.privacySensitive(true)`
  - Optional foreground `UIScreen.brightness` sync (automatically restored on resign/background)
- **Control Center Integration (iOS 18+)**:
  - `ControlWidgetToggle` (`PrivacyDisplayControl`) with `SetValueIntent` (`TogglePrivacyDisplayIntent`) synced via App Group `UserDefaults`
  - Optional Home Screen Status Widget (`PrivacyDisplayStatusWidget`)
  - `AppShortcutsProvider` for Action Button / Siri / Shortcuts
- **Apple Shortcuts System-Wide Guide**: built-in step-by-step tab explaining how to trigger `Reduce White Point` + `Zoom Low Light` + `Brightness` + `Dark Mode` system-wide in one tap.

## Project Structure

```text
PrivacyDisplayApp/
├── Shared/                                   # Add to BOTH App & Widget targets
│   ├── PrivacyConfiguration.swift
│   ├── PrivacySharedStore.swift
│   └── PrivacyIntents.swift
├── PrivacyDisplayApp/                        # Main iOS App target (iOS 18.0+)
│   ├── PrivacyDisplayApp.swift
│   ├── Info.plist
│   ├── PrivacyDisplayApp.entitlements
│   ├── Assets.xcassets/
│   ├── ViewModels/
│   │   ├── PrivacyViewModel.swift
│   │   ├── MotionPrivacyMonitor.swift
│   │   └── ShoulderSurfingMonitor.swift
│   ├── Utilities/
│   │   ├── ScreenCaptureProtector.swift
│   │   └── BiometricAuthManager.swift
│   └── Views/
│       ├── RootTabView.swift
│       ├── ControlPanelView.swift
│       ├── LivePreviewCard.swift
│       ├── PrivacyOverlayView.swift
│       ├── WorkspaceView.swift
│       ├── PrivateBrowserView.swift
│       ├── SecureNotesView.swift
│       ├── DocumentViewerView.swift
│       ├── ShortcutsGuideView.swift
│       └── Components/
│           ├── SettingSliderRow.swift
│           └── OrientationPickerGrid.swift
└── PrivacyDisplayWidget/                     # Widget Extension target (iOS 18.0+)
    ├── PrivacyDisplayWidgetBundle.swift
    ├── PrivacyDisplayControl.swift
    ├── PrivacyDisplayStatusWidget.swift
    ├── Info.plist
    └── PrivacyDisplayWidget.entitlements
```

## Xcode Setup (macOS)

1. Open Xcode and create a new **iOS App** project:
   - Product Name: `PrivacyDisplayApp`
   - Interface: **SwiftUI**, Language: **Swift**
   - Minimum Deployments: **iOS 18.0**
2. Add a **Widget Extension** target (`File → New → Target → Widget Extension`):
   - Product Name: `PrivacyDisplayWidget`
   - Check **Include Control**
3. Drag the folders into Xcode:
   - Add `Shared/*` with **Target Membership checked for BOTH** `PrivacyDisplayApp` and `PrivacyDisplayWidget`.
   - Replace the app target's source files with `PrivacyDisplayApp/*` (and merge `NSFaceIDUsageDescription` into Info.plist).
   - Replace the widget extension's source files with `PrivacyDisplayWidget/*`.
4. Enable **App Groups** on **both** targets (`Signing & Capabilities → + Capability → App Groups`):
   - Replace `group.com.example.privacydisplay` with your own App Group ID in:
     - `Shared/PrivacyConfiguration.swift` (`PrivacyConstants.appGroupID`)
     - `PrivacyDisplayApp/PrivacyDisplayApp.entitlements`
     - `PrivacyDisplayWidget/PrivacyDisplayWidget.entitlements`
5. Ensure linked frameworks (`CoreMotion`, `WebKit`, `PDFKit`, `LocalAuthentication`, `WidgetKit`, `AppIntents`) are enabled (Xcode links them automatically via Swift imports).
6. Run on a real iPhone:
   - Open **Control Center → + → Add a Control → Privacy Display** to pin the native ON/OFF toggle.
   - Open the **Control Center** tab inside the app for the one-tap system-wide Shortcuts setup (`Reduce White Point` + `Low Light Zoom` + `Dark Mode`).

## Note on Compile-Time Verification

These source files were authored in a Linux environment without macOS/Xcode, so please build and verify them in Xcode (check `ControlWidgetToggle` and `SecureHostingController` on your target iOS SDK).
