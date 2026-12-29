import SwiftUI

struct ControlPanelView: View {
    @Bindable var viewModel: PrivacyViewModel

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Live Preview & Master Toggle
                Section {
                    LivePreviewCard(
                        config: viewModel.config,
                        effectiveIntensity: viewModel.effectiveIntensity,
                        effectiveDimming: viewModel.effectiveDimming,
                        rollDegrees: viewModel.motionMonitor.currentRollDegrees,
                        tiltBoost: viewModel.tiltBoost,
                        detectedFaceCount: viewModel.shoulderMonitor.detectedFaceCount,
                        isShoulderShieldActive: viewModel.isShoulderShieldActive,
                        isExtraPersonActive: viewModel.isExtraPersonActive
                    )

                    Toggle(isOn: Binding(
                        get: { viewModel.config.isEnabled },
                        set: { _ in viewModel.toggleEnabled() }
                    )) {
                        HStack(spacing: 12) {
                            Image(systemName: viewModel.config.isEnabled ? "eye.slash.fill" : "eye.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(
                                    viewModel.config.isEnabled ? Color.indigo : Color.secondary,
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Privacy Display")
                                    .font(.headline)
                                Text(viewModel.config.isEnabled ? "Active in Workspace & synced to Control Center" : "Disabled — tap to activate")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .tint(.indigo)
                }

                // MARK: - Quick Presets
                Section("Quick Presets") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(PrivacyConfiguration.presets) { preset in
                                Button {
                                    viewModel.applyPreset(preset)
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Image(systemName: preset.systemImage)
                                            .font(.headline)
                                            .foregroundStyle(.indigo)
                                        Text(preset.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(preset.subtitle)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                    .frame(width: 128, alignment: .leading)
                                    .padding(12)
                                    .background(
                                        Color(uiColor: .tertiarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // MARK: - Intensity & Brightness
                Section("Intensity & Brightness") {
                    SettingSliderRow(
                        title: "Privacy Intensity",
                        subtitle: "Strength of the privacy filter (0%–100%)",
                        systemImage: "shield.lefthalf.filled",
                        tint: .indigo,
                        value: $viewModel.config.intensity,
                        range: 0...1,
                        formattedValue: "\(Int((viewModel.config.intensity * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )

                    SettingSliderRow(
                        title: "Privacy Dimming",
                        subtitle: "Overlay darkening intensity",
                        systemImage: "sun.min.fill",
                        tint: .orange,
                        value: $viewModel.config.dimming,
                        range: 0...0.92,
                        formattedValue: "\(Int((viewModel.config.dimming * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )

                    Toggle(isOn: $viewModel.config.syncForegroundBrightness) {
                        Label {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Lower Display Brightness")
                                Text("Uses UIScreen.brightness while app is open")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "sun.max.trianglebadge.exclamationmark")
                                .foregroundStyle(.amber)
                        }
                    }
                    .onChange(of: viewModel.config.syncForegroundBrightness) { _, _ in
                        viewModel.applyBrightnessPreference()
                        viewModel.schedulePersist()
                    }

                    if viewModel.config.syncForegroundBrightness {
                        SettingSliderRow(
                            title: "Hardware Brightness",
                            systemImage: "dial.low.fill",
                            tint: .yellow,
                            value: $viewModel.config.foregroundBrightness,
                            range: 0.05...1.0,
                            formattedValue: "\(Int((viewModel.config.foregroundBrightness * 100).rounded()))%",
                            onEditingEnd: {
                                viewModel.applyBrightnessPreference()
                                viewModel.schedulePersist()
                            }
                        )
                    }
                }

                // MARK: - Orientation & Position
                Section("Orientation & Position") {
                    OrientationPickerGrid(
                        selection: $viewModel.config.orientation,
                        onSelect: viewModel.schedulePersist
                    )

                    SettingSliderRow(
                        title: "Position",
                        subtitle: "Shift the clear or masked region across the screen",
                        systemImage: "arrow.left.and.right",
                        tint: .blue,
                        value: $viewModel.config.position,
                        range: 0...1,
                        formattedValue: "\(Int((viewModel.config.position * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )
                }

                // MARK: - Customization (Shape, Width, Size, Gradient, Opacity)
                Section("Customization") {
                    Picker("Effect Style", selection: $viewModel.config.shape) {
                        ForEach(PrivacyOverlayShape.allCases) { shape in
                            Label(shape.title, systemImage: shape.systemImage)
                                .tag(shape)
                        }
                    }
                    .onChange(of: viewModel.config.shape) { _, _ in
                        viewModel.schedulePersist()
                    }

                    SettingSliderRow(
                        title: "Coverage Width",
                        systemImage: "arrow.up.left.and.arrow.down.right",
                        tint: .teal,
                        value: $viewModel.config.widthFactor,
                        range: 0.15...1.0,
                        formattedValue: "\(Int((viewModel.config.widthFactor * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )

                    SettingSliderRow(
                        title: "Pattern Size",
                        systemImage: "viewfinder",
                        tint: .cyan,
                        value: $viewModel.config.sizeScale,
                        range: 0.4...1.6,
                        formattedValue: String(format: "%.1fx", viewModel.config.sizeScale),
                        onEditingEnd: viewModel.schedulePersist
                    )

                    SettingSliderRow(
                        title: "Gradient Softness",
                        systemImage: "drop.halffull",
                        tint: .purple,
                        value: $viewModel.config.gradientSoftness,
                        range: 0.05...1.0,
                        formattedValue: "\(Int((viewModel.config.gradientSoftness * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )

                    SettingSliderRow(
                        title: "Opacity",
                        systemImage: "circle.lefthalf.filled",
                        tint: .gray,
                        value: $viewModel.config.opacity,
                        range: 0.1...1.0,
                        formattedValue: "\(Int((viewModel.config.opacity * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )
                }

                // MARK: - Smart Protection (Official APIs)
                Section {
                    Toggle("Auto-Dim on Side Tilt (CoreMotion)", isOn: $viewModel.config.tiltAutoPrivacy)
                        .tint(.indigo)
                        .onChange(of: viewModel.config.tiltAutoPrivacy) { _, _ in
                            viewModel.updateMotionMonitoring()
                            viewModel.schedulePersist()
                        }

                    if viewModel.config.tiltAutoPrivacy {
                        SettingSliderRow(
                            title: "Tilt Threshold",
                            subtitle: "Boost dimming past this roll angle",
                            systemImage: "angle",
                            tint: .indigo,
                            value: $viewModel.config.tiltThresholdDegrees,
                            range: 10...45,
                            step: 1,
                            formattedValue: "\(Int(viewModel.config.tiltThresholdDegrees.rounded()))°",
                            onEditingEnd: viewModel.schedulePersist
                        )
                    }

                    Toggle("Second Person Detection (Camera)", isOn: $viewModel.config.shoulderSurfingEnabled)
                        .tint(.indigo)
                        .onChange(of: viewModel.config.shoulderSurfingEnabled) { _, _ in
                            viewModel.updateShoulderMonitoring()
                            viewModel.schedulePersist()
                        }

                    if viewModel.config.shoulderSurfingEnabled {
                        HStack {
                            Label(
                                viewModel.shoulderMonitor.isMonitoring
                                    ? (viewModel.isExtraPersonActive
                                        ? "Extra viewer detected (\(viewModel.shoulderMonitor.detectedFaceCount) faces)"
                                        : "Scanning • \(viewModel.shoulderMonitor.detectedFaceCount) face(s)")
                                    : "Camera inactive",
                                systemImage: viewModel.isExtraPersonActive ? "exclamationmark.triangle.fill" : "camera.viewfinder"
                            )
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(viewModel.isExtraPersonActive ? Color.red : Color.secondary)
                            Spacer()
                        }

                        if let cameraError = viewModel.shoulderMonitor.errorMessage {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(cameraError)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    Button("Open Settings") {
                                        UIApplication.shared.open(url)
                                    }
                                    .font(.caption.weight(.semibold))
                                }
                            }
                        }

                        Picker("When Extra Person Detected", selection: $viewModel.config.shoulderSurfingAction) {
                            ForEach(ShoulderSurfingAction.allCases) { action in
                                Label(action.title, systemImage: action.systemImage)
                                    .tag(action)
                            }
                        }
                        .onChange(of: viewModel.config.shoulderSurfingAction) { _, _ in
                            viewModel.schedulePersist()
                        }

                        SettingSliderRow(
                            title: "Hold After Leaving",
                            subtitle: "Keep shield up after the extra person moves away",
                            systemImage: "timer",
                            tint: .red,
                            value: $viewModel.config.shoulderSurfingCooldown,
                            range: 0.5...5.0,
                            step: 0.5,
                            formattedValue: String(format: "%.1fs", viewModel.config.shoulderSurfingCooldown),
                            onEditingEnd: {
                                viewModel.shoulderMonitor.cooldownSeconds = viewModel.config.shoulderSurfingCooldown
                                viewModel.schedulePersist()
                            }
                        )
                    }

                    Toggle("Screen Recording & Capture Shield", isOn: $viewModel.config.protectScreenCapture)
                        .tint(.indigo)
                        .onChange(of: viewModel.config.protectScreenCapture) { _, _ in
                            viewModel.schedulePersist()
                        }

                    Toggle("Lock Notes with Face ID", isOn: $viewModel.config.lockNotesWithBiometrics)
                        .tint(.indigo)
                        .onChange(of: viewModel.config.lockNotesWithBiometrics) { _, newValue in
                            if !newValue { viewModel.isNotesUnlocked = true }
                            viewModel.schedulePersist()
                        }
                } header: {
                    Text("Smart Protection")
                } footer: {
                    Text("All smart protections run strictly inside this app using official iOS APIs (CoreMotion, Vision on-device face counting, UIScreen capture notifications, and LocalAuthentication). Camera frames are never saved or uploaded.")
                }

                // MARK: - Appearance & Reset
                Section("Appearance") {
                    Picker("Theme", selection: $viewModel.config.appearance) {
                        ForEach(PrivacyAppearancePreference.allCases) { theme in
                            Text(theme.title).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: viewModel.config.appearance) { _, _ in
                        viewModel.schedulePersist()
                    }
                }

                Section {
                    Button(role: .destructive) {
                        viewModel.resetDefaults()
                    } label: {
                        Label("Reset All Settings", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .navigationTitle("Privacy Display")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.selectedTab = .workspace
                    } label: {
                        Label("Open Workspace", systemImage: "lock.rectangle.stack")
                    }
                }
            }
        }
    }
}

private extension ShapeStyle where Self == Color {
    static var amber: Color { Color(red: 0.96, green: 0.62, blue: 0.04) }
}
