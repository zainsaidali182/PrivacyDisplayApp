import SwiftUI

struct RootTabView: View {
    @Bindable var viewModel: PrivacyViewModel

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            ControlPanelView(viewModel: viewModel)
                .tabItem {
                    Label("Controls", systemImage: "slider.horizontal.3")
                }
                .tag(PrivacyViewModel.AppTab.controls)

            WorkspaceView(viewModel: viewModel)
                .tabItem {
                    Label("Workspace", systemImage: "lock.rectangle.stack.fill")
                }
                .tag(PrivacyViewModel.AppTab.workspace)

            ShortcutsGuideView()
                .tabItem {
                    Label("Control Center", systemImage: "switch.2")
                }
                .tag(PrivacyViewModel.AppTab.shortcuts)
        }
        .tint(.indigo)
    }
}
