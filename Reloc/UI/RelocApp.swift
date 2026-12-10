import AppIntents
import SwiftUI

@main
struct RelocApp: App {
    @ObservedObject private var viewModel = RelocViewModel.shared

    init() {
        RelocAppShortcuts.updateAppShortcutParameters()
        RelocViewModel.applyLayoutDirection(isRTL: RelocViewModel.shared.appLanguage.isRTL)
    }

    var body: some Scene {
        let isRTL = viewModel.appLanguage.isRTL
        WindowGroup {
            ContentView(viewModel: viewModel)
                .id(isRTL)
                .tint(RelocTheme.accent)
                .preferredColorScheme(viewModel.appearanceMode.colorScheme)
                .environment(\.locale, viewModel.appLanguage.locale)
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
                .onAppear {
                    RelocViewModel.applyLayoutDirection(isRTL: isRTL)
                }
                .onOpenURL { url in
                    viewModel.handleIncomingURL(url)
                }
        }
    }
}

struct ContentView: View {
    @ObservedObject var viewModel: RelocViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            MapPickerView(viewModel: viewModel, switchToConfig: { viewModel.selectedTab = 1 })
                .tabItem {
                    Label(L10n.tr("tab.location"), systemImage: "location.north.circle.fill")
                }
                .tag(0)

            ConfigurationView(viewModel: viewModel)
                .tabItem {
                    Label(L10n.tr("tab.settings"), systemImage: "gearshape.fill")
                }
                .tag(1)

            ProtocolLogsView(viewModel: viewModel)
                .tabItem {
                    Label(L10n.tr("tab.logs"), systemImage: "waveform.path.ecg")
                }
                .tag(2)
        }
        .onAppear {
            viewModel.processPendingInboxFiles()
        }
        .relocOnChange(of: scenePhase) { phase in
            if phase == .active {
                viewModel.processPendingInboxFiles()
            }
        }
        .alert(
            viewModel.pendingExternalURLCommand == nil
                ? L10n.tr("common.alert.title")
                : L10n.tr("url.confirm.title"),
            isPresented: Binding(
                get: {
                    viewModel.pendingExternalURLCommand != nil || viewModel.alertMessage != nil
                },
                // Button actions own the state transitions. Ignoring dismissal here
                // lets a queued alert replace the confirmation without being cleared.
                set: { _ in }
            )
        ) {
            if viewModel.pendingExternalURLCommand != nil {
                Button(L10n.tr("common.cancel"), role: .cancel) {
                    viewModel.cancelPendingExternalURLCommand()
                }
                Button(L10n.tr("url.confirm.execute")) {
                    viewModel.confirmPendingExternalURLCommand()
                }
            } else {
                Button(L10n.tr("common.ok"), role: .cancel) {
                    viewModel.alertMessage = nil
                }
            }
        } message: {
            Text(viewModel.pendingExternalURLCommand?.summary ?? viewModel.alertMessage ?? "")
        }
    }
}
