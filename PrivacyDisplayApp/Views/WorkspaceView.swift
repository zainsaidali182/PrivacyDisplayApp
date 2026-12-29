import SwiftUI

struct WorkspaceView: View {
    @Bindable var viewModel: PrivacyViewModel
    @State private var workspaceTool: WorkspaceTool = .browser
    @State private var showQuickSheet: Bool = false

    enum WorkspaceTool: String, CaseIterable, Identifiable {
        case browser = "Browser"
        case notes = "Notes"
        case documents = "PDF"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScreenCaptureShield(
                    isProtected: viewModel.config.protectScreenCapture,
                    isCaptured: viewModel.isScreenCaptured
                ) {
                    ZStack {
                        Group {
                            switch workspaceTool {
                            case .browser:
                                PrivateBrowserView()
                            case .notes:
                                SecureNotesView(viewModel: viewModel)
                            case .documents:
                                DocumentViewerView()
                            }
                        }

                        // Real interactive-pass-through Privacy Overlay applied over workspace content.
                        PrivacyOverlayView(
                            config: viewModel.config,
                            effectiveIntensity: viewModel.effectiveIntensity,
                            effectiveDimming: viewModel.effectiveDimming,
                            isShoulderShieldActive: viewModel.isShoulderShieldActive,
                            detectedFaceCount: viewModel.shoulderMonitor.detectedFaceCount,
                            onDismissShield: {
                                viewModel.shoulderMonitor.dismissTemporarily()
                            }
                        )
                        .ignoresSafeArea(edges: .bottom)
                    }
                }

                if viewModel.isExtraPersonActive && !viewModel.isShoulderShieldActive {
                    HStack(spacing: 8) {
                        Image(systemName: "person.2.fill")
                            .foregroundStyle(.red)
                        Text("Extra viewer detected — privacy boosted to 100%")
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, viewModel.screenshotAlertVisible ? 56 : 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                // Floating quick-adjust pill so the user can tune intensity while reading.
                if viewModel.screenshotAlertVisible {
                    HStack(spacing: 8) {
                        Image(systemName: "camera.badge.ellipsis")
                        Text("Screenshot detected — content is shielded")
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle("Private Workspace")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Tool", selection: $workspaceTool) {
                        ForEach(WorkspaceTool.allCases) { tool in
                            Text(tool.rawValue).tag(tool)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 220)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showQuickSheet = true
                    } label: {
                        Image(systemName: viewModel.config.isEnabled ? "eye.slash.fill" : "eye.fill")
                            .foregroundStyle(viewModel.config.isEnabled ? Color.indigo : Color.secondary)
                    }
                    .accessibilityLabel("Quick Privacy Controls")
                }
            }
            .sheet(isPresented: $showQuickSheet) {
                QuickPrivacySheet(viewModel: viewModel)
                    .presentationDetents([.height(340), .medium])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}

private struct QuickPrivacySheet: View {
    @Bindable var viewModel: PrivacyViewModel

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Privacy Display", isOn: Binding(
                        get: { viewModel.config.isEnabled },
                        set: { _ in viewModel.toggleEnabled() }
                    ))
                    .tint(.indigo)

                    SettingSliderRow(
                        title: "Intensity",
                        systemImage: "shield.lefthalf.filled",
                        tint: .indigo,
                        value: $viewModel.config.intensity,
                        range: 0...1,
                        formattedValue: "\(Int((viewModel.config.intensity * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )

                    SettingSliderRow(
                        title: "Position",
                        systemImage: "arrow.left.and.right",
                        tint: .blue,
                        value: $viewModel.config.position,
                        range: 0...1,
                        formattedValue: "\(Int((viewModel.config.position * 100).rounded()))%",
                        onEditingEnd: viewModel.schedulePersist
                    )
                }

                Section("Orientation") {
                    OrientationPickerGrid(
                        selection: $viewModel.config.orientation,
                        onSelect: viewModel.schedulePersist
                    )
                }
            }
            .navigationTitle("Quick Filter")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
