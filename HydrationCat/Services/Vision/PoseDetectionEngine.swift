import Vision
import CoreVideo

final class PoseDetectionEngine: @unchecked Sendable {
    nonisolated(unsafe) var onPose: (@Sendable (PoseKeypoints) -> Void)?
    nonisolated(unsafe) var onPresenceCheck: (@Sendable (Bool) -> Void)?

    private let queue = DispatchQueue(label: "com.example.hydrationcat.vision", qos: .userInitiated)
    private var frameCount = 0
    // At 5fps, presence check every 150 frames ≈ 30s
    private let presenceInterval = 150

    func process(pixelBuffer: CVPixelBuffer) {
        queue.async { [weak self] in
            guard let self else { return }
            self.frameCount += 1
            self.runPoseDetection(pixelBuffer)
            if self.frameCount % self.presenceInterval == 0 {
                self.runPresenceDetection(pixelBuffer)
            }
        }
    }

    private func runPoseDetection(_ buffer: CVPixelBuffer) {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        try? handler.perform([request])

        guard let obs = request.results?.first else { return }
        let kp = PoseKeypoints(observation: obs)
        guard kp.isValid else { return }
        let cb = onPose
        DispatchQueue.main.async { cb?(kp) }
    }

    private func runPresenceDetection(_ buffer: CVPixelBuffer) {
        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        try? handler.perform([request])
        let hasFace = !(request.results?.isEmpty ?? true)
        let cb = onPresenceCheck
        DispatchQueue.main.async { cb?(hasFace) }
    }
}
