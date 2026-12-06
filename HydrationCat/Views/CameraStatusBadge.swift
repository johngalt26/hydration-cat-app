import SwiftUI

struct CameraStatusBadge: View {
    let state: CameraState

    var body: some View {
        Label(labelText, systemImage: iconName)
            .font(.caption2)
            .foregroundStyle(tint)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(tint.opacity(0.15)))
    }

    private var labelText: String {
        switch state {
        case .running:    "Camera"
        case .paused:     "Paused"
        case .denied:     "No Access"
        case .restricted: "N/A"
        case .idle:       "Manual"
        }
    }

    private var iconName: String {
        switch state {
        case .running:              "camera.fill"
        case .denied, .restricted: "camera.fill.badge.ellipsis"
        default:                    "hand.tap"
        }
    }

    private var tint: Color {
        switch state {
        case .running:              .green
        case .denied, .restricted: .red
        default:                    .secondary
        }
    }
}
