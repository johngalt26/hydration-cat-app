import SwiftUI
import ServiceManagement

struct SettingsView: View {
    let store: HydrationStore
    let engine: ReminderEngine
    let overlayController: CatOverlayController
    let cameraService: CameraService

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label("General", systemImage: "gearshape") }
            remindersTab
                .tabItem { Label("Reminders", systemImage: "bell") }
            aboutTab
                .tabItem { Label("About", systemImage: "info.circle") }
        }
        .padding(20)
        .frame(width: 420, height: 380)
    }

    // MARK: - Tabs

    private var generalTab: some View {
        Form {
            Section("Profile") {
                if let profile = store.userProfile {
                    LabeledContent("Weight") { Text("\(Int(profile.weightKg)) kg") }
                    LabeledContent("Daily Goal") { Text("\(profile.dailyGoalMl) ml") }
                }
            }

            Section("Logging") {
                if let profile = store.userProfile {
                    Picker("Default volume", selection: Binding(
                        get: { profile.defaultDrinkVolumeMl },
                        set: { profile.defaultDrinkVolumeMl = $0; store.saveProfile() }
                    )) {
                        Text("150 ml").tag(150)
                        Text("250 ml").tag(250)
                        Text("330 ml").tag(330)
                        Text("500 ml").tag(500)
                    }
                }
            }

            Section("Camera Detection") {
                if let profile = store.userProfile {
                    Toggle("Enable camera detection", isOn: Binding(
                        get: { profile.isCameraEnabled },
                        set: { enabled in
                            profile.isCameraEnabled = enabled
                            store.saveProfile()
                            if enabled {
                                Task { await cameraService.requestPermissionAndStart() }
                            } else {
                                cameraService.stop()
                            }
                        }
                    ))
                    HStack {
                        CameraStatusBadge(state: cameraService.state)
                        Spacer()
                        if cameraService.state == .denied {
                            Button("Open Privacy Settings") {
                                CameraPermissionHelper.openSystemSettings()
                            }
                            .font(.caption)
                        }
                    }
                }
            }

            Section("System") {
                Toggle("Launch at login", isOn: launchAtLoginBinding)
            }
        }
        .formStyle(.grouped)
    }

    private var remindersTab: some View {
        Form {
            Section("Interval") {
                if let profile = store.userProfile {
                    Slider(
                        value: Binding(
                            get: { Double(profile.reminderIntervalMinutes) },
                            set: {
                                profile.reminderIntervalMinutes = Int($0)
                                store.saveProfile()
                                engine.updateInterval(Int($0))
                            }
                        ),
                        in: 15...180, step: 15
                    ) {
                        Text("Every \(profile.reminderIntervalMinutes) min")
                    } minimumValueLabel: {
                        Text("15m")
                    } maximumValueLabel: {
                        Text("3h")
                    }
                    Text("Remind every \(profile.reminderIntervalMinutes) minutes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Cat Position") {
                if let profile = store.userProfile {
                    Picker("Position", selection: Binding(
                        get: { profile.catPosition },
                        set: {
                            profile.catPosition = $0
                            store.saveProfile()
                            overlayController.updatePosition($0)
                        }
                    )) {
                        ForEach(CatPosition.allCases, id: \.self) {
                            Text($0.label).tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
        }
        .formStyle(.grouped)
    }

    private var aboutTab: some View {
        VStack(spacing: 12) {
            Text("🐱").font(.system(size: 48))
            Text("Hydration Cat")
                .font(.title2.bold())
            Text("Version 1.0.0")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Stay hydrated, stay happy.\nYour purr-sonal water reminder.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { SMAppService.mainApp.status == .enabled },
            set: { enabled in
                if enabled { try? SMAppService.mainApp.register() }
                else        { try? SMAppService.mainApp.unregister() }
            }
        )
    }
}
