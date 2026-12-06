import SwiftUI

struct PermissionDeniedView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.fill.badge.ellipsis")
                .font(.system(size: 48))
                .foregroundStyle(.orange)

            Text("Camera Access Denied")
                .font(.title2.bold())

            Text("Hydration Cat uses the camera on-device to detect drinking.\nNo images are stored or transmitted anywhere.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 280)

            VStack(spacing: 10) {
                Button("Open Privacy Settings") {
                    CameraPermissionHelper.openSystemSettings()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Text("Manual logging via the menu bar still works.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(32)
        .frame(width: 360)
    }
}
