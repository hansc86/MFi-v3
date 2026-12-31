import AppIntents
import SwiftUI
import UIKit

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
        ZStack {
            page(0) {
                MapPickerView(viewModel: viewModel, switchToConfig: { viewModel.selectedTab = 2 })
            }
            page(1) {
                ProtocolLogsView(viewModel: viewModel)
            }
            page(2) {
                ConfigurationView(viewModel: viewModel)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            floatingTabBar
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 6)
        }
        .onAppear {
            viewModel.processPendingInboxFiles()
            viewModel.pauseIdleLocationIfNeeded(visibleTab: viewModel.selectedTab)
        }
        .relocOnChange(of: viewModel.selectedTab) { tab in
            viewModel.pauseIdleLocationIfNeeded(visibleTab: tab)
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

    private func page<Content: View>(_ tag: Int, @ViewBuilder content: () -> Content) -> some View {
        let active = viewModel.selectedTab == tag
        return content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(active ? 1 : 0)
            .allowsHitTesting(active)
            .accessibilityHidden(!active)
            .zIndex(active ? 1 : 0)
    }

    private var floatingTabBar: some View {
        HStack(spacing: 0) {
            tabButton(tag: 0, title: L10n.tr("tab.map"), systemImage: "map.fill")
            tabButton(tag: 1, title: L10n.tr("tab.logs"), systemImage: "waveform.path.ecg")
            tabButton(tag: 2, title: L10n.tr("tab.settings"), systemImage: "gearshape.fill")
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
        .relocPopoverSurface()
        .accessibilityElement(children: .contain)
    }

    private func tabButton(tag: Int, title: String, systemImage: String) -> some View {
        let selected = viewModel.selectedTab == tag
        return Button {
            guard viewModel.selectedTab != tag else { return }
            RelocTheme.hapticLight()
            viewModel.selectedTab = tag
        } label: {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(height: 22)
                Text(title)
                    .font(.system(size: 11, weight: selected ? .semibold : .medium))
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(selected ? RelocTheme.accent : Color(uiColor: .secondaryLabel))
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
