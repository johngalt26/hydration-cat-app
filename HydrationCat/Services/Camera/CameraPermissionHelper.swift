import AVFoundation
import AppKit

enum CameraPermissionStatus: Sendable {
    case notDetermined, authorized, denied, restricted
}

final class CameraPermissionHelper {
    static var currentStatus: CameraPermissionStatus {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:     return .authorized
        case .notDetermined:  return .notDetermined
        case .denied:         return .denied
        case .restricted:     return .restricted
        @unknown default:     return .denied
        }
    }

    static func request() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    static func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
            NSWorkspace.shared.open(url)
        }
    }
}
