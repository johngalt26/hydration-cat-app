import SwiftUI

@main
struct HydrationCatApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        MenuBarExtra {
            menuBarContent
        } label: {
            MenuBarStatusLabel(progress: appDelegate.store?.todayProgress ?? 0)
        }
        .menuBarExtraStyle(.window)

        Window("Dashboard", id: "dashboard") {
            if let store = appDelegate.store {
                DashboardView(store: store)
                    .frame(minWidth: 400, minHeight: 480)
            }
        }
        .defaultSize(width: 460, height: 560)

        Window("Onboarding", id: "onboarding") {
            if let store = appDelegate.store {
                OnboardingView(store: store)
            }
        }
        .defaultSize(width: 400, height: 520)
        .windowResizability(.contentSize)

        Settings {
            if let store    = appDelegate.store,
               let engine   = appDelegate.engine,
               let overlay  = appDelegate.overlayController,
               let camera   = appDelegate.cameraService {
                SettingsView(store: store, engine: engine,
                             overlayController: overlay, cameraService: camera)
            }
        }
    }

    @ViewBuilder
    private var menuBarContent: some View {
        if let store  = appDelegate.store,
           let engine = appDelegate.engine,
           let camera = appDelegate.cameraService {
            MenuBarPopoverView(store: store, engine: engine, cameraService: camera)
                .onChange(of: AppState.shared.shouldShowOnboarding) { _, show in
                    if show {
                        openWindow(id: "onboarding")
                        AppState.shared.shouldShowOnboarding = false
                    }
                }
        } else {
            ProgressView().padding()
        }
    }
}
