import AVFoundation
import AppKit

enum CameraState: Sendable {
    case idle, running, paused, denied, restricted
}

@MainActor
final class CameraService: NSObject {
    private(set) var state: CameraState = .idle

    // Written once before capture starts (MainActor); read on sessionQueue during capture.
    nonisolated(unsafe) var onFrame: (@Sendable (CVPixelBuffer) -> Void)?

    // All reads/writes serialized on sessionQueue — nonisolated(unsafe) for cross-queue access.
    nonisolated(unsafe) private var _session: AVCaptureSession?
    private let sessionQueue = DispatchQueue(label: "com.example.hydrationcat.camera", qos: .userInitiated)
    private var targetFPS: Double = 5.0

    // MARK: - Public API

    func requestPermissionAndStart() async {
        switch CameraPermissionHelper.currentStatus {
        case .authorized:    startCapture()
        case .notDetermined:
            let granted = await CameraPermissionHelper.request()
            if granted { startCapture() } else { state = .denied }
        case .denied:        state = .denied
        case .restricted:    state = .restricted
        }
    }

    func stop() {
        state = .idle
        sessionQueue.async { [weak self] in
            self?._session?.stopRunning()
            self?._session = nil
        }
    }

    func pause() {
        guard state == .running else { return }
        state = .paused
        sessionQueue.async { [weak self] in self?._session?.stopRunning() }
    }

    func resume() {
        guard state == .paused else { return }
        state = .running
        sessionQueue.async { [weak self] in self?._session?.startRunning() }
    }

    func setFPS(_ fps: Double) {
        targetFPS = fps
        sessionQueue.async { [weak self] in self?.applyFPSOnQueue(fps) }
    }

    // MARK: - Private

    // All AVFoundation work runs on sessionQueue to satisfy AVFoundation's single-queue requirement.
    private func startCapture() {
        let fps = targetFPS
        sessionQueue.async { [weak self] in
            guard let self,
                  let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device) else { return }

            let newSession = AVCaptureSession()
            let output = AVCaptureVideoDataOutput()
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: self.sessionQueue)

            newSession.beginConfiguration()
            newSession.sessionPreset = .medium
            if newSession.canAddInput(input)  { newSession.addInput(input) }
            if newSession.canAddOutput(output) { newSession.addOutput(output) }
            newSession.commitConfiguration()

            self._session = newSession
            self.applyFPSOnQueue(fps)
            newSession.startRunning()
            Task { @MainActor [weak self] in
                guard self?._session === newSession else { return }
                self?.state = .running
            }
        }
    }

    private nonisolated func applyFPSOnQueue(_ fps: Double) {
        let safeFPS = max(1.0, fps)
        guard let session = _session,
              let device = (session.inputs.first as? AVCaptureDeviceInput)?.device else { return }
        session.beginConfiguration()
        try? device.lockForConfiguration()
        let dur = CMTimeMake(value: 1, timescale: Int32(safeFPS))
        device.activeVideoMinFrameDuration = dur
        device.activeVideoMaxFrameDuration = dur
        device.unlockForConfiguration()
        session.commitConfiguration()
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onFrame?(pixelBuffer)
    }
}
