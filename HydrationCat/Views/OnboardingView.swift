import SwiftUI

struct OnboardingView: View {
    let store: HydrationStore
    @Environment(\.dismiss) private var dismiss

    @State private var weightKg: Double = 65
    @State private var workStart: Int = 8
    @State private var workEnd: Int = 18
    @State private var step: OnboardingStep = .welcome
    @State private var cameraGranted: Bool? = nil

    enum OnboardingStep { case welcome, profile, camera, done }

    var body: some View {
        VStack(spacing: 0) {
            switch step {
            case .welcome: welcomeStep
            case .profile: profileStep
            case .camera:  cameraStep
            case .done:    doneStep
            }
        }
        .frame(width: 400, height: 520)
        .animation(.easeInOut(duration: 0.3), value: step)
    }

    // MARK: - Steps

    private var welcomeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("🐱").font(.system(size: 72))
            Text("Hydration Cat")
                .font(.largeTitle.bold())
            Text("Your purr-sonal hydration reminder.\nSit at your Mac — let the cat watch over you.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button("Get Started") { step = .profile }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Spacer().frame(height: 8)
        }
        .padding(32)
    }

    private var profileStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Your Profile")
                .font(.title2.bold())
                .padding(.top, 8)

            VStack(alignment: .leading, spacing: 6) {
                Text("Weight: \(Int(weightKg)) kg")
                    .font(.subheadline)
                Slider(value: $weightKg, in: 40...150, step: 1)
                Text("Daily goal: \(max(1500, Int(weightKg * 35))) ml (~\(max(1500, Int(weightKg * 35)) / 250) glasses)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Work hours")
                    .font(.subheadline)
                HStack {
                    Picker("From", selection: $workStart) {
                        ForEach(0..<24, id: \.self) { Text("\($0):00") }
                    }
                    .frame(width: 80)
                    Text("to")
                    Picker("To", selection: $workEnd) {
                        ForEach(0..<24, id: \.self) { Text("\($0):00") }
                    }
                    .frame(width: 80)
                }
            }

            if workEnd <= workStart {
                Text("End time must be after start time.")
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Text("Reminders only fire during your work hours.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Button("Continue") {
                store.createProfile(weightKg: weightKg, workStart: workStart, workEnd: workEnd)
                step = .camera
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(workEnd <= workStart)
        }
        .padding(32)
    }

    private var cameraStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "camera.fill")
                .font(.system(size: 56))
                .foregroundStyle(.blue)
            Text("Auto-Detection")
                .font(.title2.bold())
            Text("Hydration Cat can use your camera to automatically detect when you drink — no tapping required.\n\nAll processing is on-device. No images are stored or sent anywhere.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 300)

            if let granted = cameraGranted {
                Label(granted ? "Camera access granted!" : "Using manual logging mode.",
                      systemImage: granted ? "checkmark.circle.fill" : "hand.tap.fill")
                    .foregroundStyle(granted ? .green : .secondary)
                    .font(.subheadline)
            }

            Spacer()

            VStack(spacing: 10) {
                if cameraGranted == nil {
                    Button("Allow Camera Access") {
                        Task {
                            let granted = await CameraPermissionHelper.request()
                            cameraGranted = granted
                            try? await Task.sleep(for: .milliseconds(800))
                            step = .done
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button("Skip, I'll log manually") { step = .done }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                } else {
                    Button("Continue") { step = .done }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
            }
            Spacer().frame(height: 8)
        }
        .padding(32)
    }

    private var doneStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("😸").font(.system(size: 72))
            Text("All set!")
                .font(.largeTitle.bold())
            Text("I'll remind you every hour to drink water.\nYou can log manually or let the camera do it.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button("Start") { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Spacer().frame(height: 8)
        }
        .padding(32)
    }
}
