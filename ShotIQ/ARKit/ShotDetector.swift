import ARKit
import Foundation
import Combine

enum ShotPhase: String {
    case idle       = "idle"
    case gathering  = "gathering"   // wrist below hip, preparing
    case rising     = "rising"      // wrist rising toward shoulder
    case release    = "release"     // wrist at peak, elbow extending
    case followThrough = "followThrough" // wrist snapping down
}

struct DetectedShot {
    var elbowAngleAtRelease: Float   // degrees
    var releaseHeight: Float         // y in body space
    var followThroughDuration: Float // seconds
    var peakWristHeight: Float
    var timestamp: Date = Date()
}

class ShotDetector: ObservableObject {

    // MARK: - Configuration
    var shootingHand: ShootingHand = .right

    // Thresholds (body-local Y, meters)
    private let gatherThresholdBelowHip: Float = 0.05     // wrist <= hip - 0.05
    private let riseThresholdAboveShoulder: Float = 0.10  // wrist >= shoulder + 0.10
    private let followThroughDropThreshold: Float = 0.08  // wrist drops by this much

    // MARK: - State
    @Published var currentPhase: ShotPhase = .idle
    @Published var lastDetectedShot: DetectedShot?
    var onShotDetected: ((DetectedShot) -> Void)?

    private var phaseStartTime: Date = Date()
    private var peakWristHeight: Float = 0
    private var releaseElbowAngle: Float = 90
    private var releaseWristHeight: Float = 0
    private var releaseTimestamp: Date = Date()

    private var wristHeightHistory: [Float] = []
    private let historySize = 10

    // MARK: - Update from joints

    func update(joints: JointTransforms) {
        let wristJoint: ARSkeleton.JointName = shootingHand == .right ? ARSkeleton.JointName(rawValue: JointNames.rightHand)! : ARSkeleton.JointName(rawValue: JointNames.leftHand)!
        let elbowJoint: ARSkeleton.JointName = shootingHand == .right ? ARSkeleton.JointName(rawValue: JointNames.rightForearm)! : ARSkeleton.JointName(rawValue: JointNames.leftForearm)!
        let shoulderJoint: ARSkeleton.JointName = shootingHand == .right ? ARSkeleton.JointName(rawValue: JointNames.rightUpperArm)! : ARSkeleton.JointName(rawValue: JointNames.leftUpperArm)!

        guard
            let wristTransform = joints[wristJoint],
            let elbowTransform = joints[elbowJoint],
            let shoulderTransform = joints[shoulderJoint],
            let hipTransform = joints[ARSkeleton.JointName(rawValue: JointNames.root)!]
        else { return }

        let wristY = wristTransform.columns.3.y
        let elbowY = elbowTransform.columns.3.y
        let shoulderY = shoulderTransform.columns.3.y
        let hipY = hipTransform.columns.3.y

        // Track wrist history
        wristHeightHistory.append(wristY)
        if wristHeightHistory.count > historySize {
            wristHeightHistory.removeFirst()
        }

        // Elbow angle (shoulder → elbow → wrist)
        let shoulderPos = simd_float3(shoulderTransform.columns.3.x,
                                       shoulderTransform.columns.3.y,
                                       shoulderTransform.columns.3.z)
        let elbowPos    = simd_float3(elbowTransform.columns.3.x,
                                       elbowTransform.columns.3.y,
                                       elbowTransform.columns.3.z)
        let wristPos    = simd_float3(wristTransform.columns.3.x,
                                       wristTransform.columns.3.y,
                                       wristTransform.columns.3.z)
        let elbowAngle  = ARBodyTracker.angle(from: shoulderPos, vertex: elbowPos, to: wristPos)

        switch currentPhase {

        case .idle:
            // Enter gathering when wrist is near hip level
            if wristY <= hipY + gatherThresholdBelowHip {
                transition(to: .gathering)
            }

        case .gathering:
            peakWristHeight = wristY
            if wristY > shoulderY - riseThresholdAboveShoulder {
                transition(to: .rising)
            }

        case .rising:
            peakWristHeight = max(peakWristHeight, wristY)

            // Detect release: wrist at peak (stopped rising) and elbow angle > 120° (extending)
            let isRising = wristHeightHistory.count >= 3 &&
                wristHeightHistory.last! > wristHeightHistory[wristHeightHistory.count - 3]

            if !isRising && wristY >= shoulderY + riseThresholdAboveShoulder && elbowAngle > 120 {
                releaseElbowAngle = elbowAngle
                releaseWristHeight = wristY
                releaseTimestamp = Date()
                transition(to: .release)
            }

        case .release:
            // Detect follow-through: wrist drops below peak
            if wristY < peakWristHeight - followThroughDropThreshold {
                transition(to: .followThrough)
            }
            // Timeout
            if Date().timeIntervalSince(phaseStartTime) > 2.0 {
                transition(to: .idle)
            }

        case .followThrough:
            let followDuration = Float(Date().timeIntervalSince(releaseTimestamp))

            // Wrist stabilizes = shot complete
            if followDuration >= 0.2 {
                let shot = DetectedShot(
                    elbowAngleAtRelease: releaseElbowAngle,
                    releaseHeight: releaseWristHeight,
                    followThroughDuration: followDuration,
                    peakWristHeight: peakWristHeight
                )
                DispatchQueue.main.async { [weak self] in
                    self?.lastDetectedShot = shot
                    self?.onShotDetected?(shot)
                }
                transition(to: .idle)
            }

            // Timeout
            if Date().timeIntervalSince(phaseStartTime) > 3.0 {
                transition(to: .idle)
            }
        }
    }

    private func transition(to phase: ShotPhase) {
        currentPhase = phase
        phaseStartTime = Date()
        if phase == .idle {
            peakWristHeight = 0
        }
    }

    func reset() {
        currentPhase = .idle
        peakWristHeight = 0
        wristHeightHistory = []
    }
}
