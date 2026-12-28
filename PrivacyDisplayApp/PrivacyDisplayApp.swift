import SwiftUI

@main
struct PrivacyDisplayApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var viewModel = PrivacyViewModel()

    var body: some Scene {
        WindowGroup {
            RootTabView(viewModel: viewModel)
                .preferredColorScheme(viewModel.colorSchemeOverride)
                .onChange(of: scenePhase) { _, newPhase in
                    viewModel.handleScenePhaseChange(newPhase)
                }
                .onAppear {
                    viewModel.updateMotionMonitoring()
                    viewModel.updateShoulderMonitoring()
                    viewModel.applyBrightnessPreference()
                }
        }
    }
}
