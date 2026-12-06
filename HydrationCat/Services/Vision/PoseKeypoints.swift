import Vision
import CoreGraphics

struct PoseKeypoints: Sendable {
    let nose: CGPoint?
    let leftWrist: CGPoint?
    let rightWrist: CGPoint?
    let leftShoulder: CGPoint?
    let rightShoulder: CGPoint?

    private static let minConfidence: Float = 0.3

    init(observation: VNHumanBodyPoseObservation) {
        nose          = Self.point(from: observation, joint: .nose)
        leftWrist     = Self.point(from: observation, joint: .leftWrist)
        rightWrist    = Self.point(from: observation, joint: .rightWrist)
        leftShoulder  = Self.point(from: observation, joint: .leftShoulder)
        rightShoulder = Self.point(from: observation, joint: .rightShoulder)
    }

    // Synthetic init for tests
    init(nose: CGPoint?, leftWrist: CGPoint?, rightWrist: CGPoint?,
         leftShoulder: CGPoint?, rightShoulder: CGPoint?) {
        self.nose          = nose
        self.leftWrist     = leftWrist
        self.rightWrist    = rightWrist
        self.leftShoulder  = leftShoulder
        self.rightShoulder = rightShoulder
    }

    var isValid: Bool {
        nose != nil && (leftWrist != nil || rightWrist != nil) &&
        leftShoulder != nil && rightShoulder != nil
    }

    var shoulderWidth: CGFloat? {
        guard let l = leftShoulder, let r = rightShoulder else { return nil }
        let w = abs(r.x - l.x)
        return w > 0 ? w : nil
    }

    // Minimum of (leftWrist→nose, rightWrist→nose) normalised by shoulder width
    var minWristToNoseRatio: CGFloat? {
        guard let n = nose, let sw = shoulderWidth else { return nil }
        var minDist = CGFloat.greatestFiniteMagnitude
        if let lw = leftWrist  { minDist = min(minDist, dist(lw, n)) }
        if let rw = rightWrist { minDist = min(minDist, dist(rw, n)) }
        guard minDist < .greatestFiniteMagnitude else { return nil }
        return minDist / sw
    }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = a.x - b.x; let dy = a.y - b.y
        return (dx*dx + dy*dy).squareRoot()
    }

    private static func point(
        from obs: VNHumanBodyPoseObservation,
        joint: VNHumanBodyPoseObservation.JointName
    ) -> CGPoint? {
        guard let p = try? obs.recognizedPoint(joint), p.confidence >= minConfidence else { return nil }
        return CGPoint(x: p.x, y: p.y)
    }
}
