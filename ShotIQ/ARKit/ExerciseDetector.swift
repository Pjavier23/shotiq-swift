import ARKit
import Foundation
import Combine

class ExerciseDetector: ObservableObject {

    // MARK: - Published Counts
    @Published var pushUpCount: Int = 0
    @Published var jumpingJackCount: Int = 0
    @Published var runStepCount: Int = 0

    // Callbacks
    var onPushUp: ((Int) -> Void)?
    var onJumpingJack: ((Int) -> Void)?
    var onRunStep: ((Int) -> Void)?

    // MARK: - Push-Up State
    private enum PushUpPhase { case up, down }
    private var pushUpPhase: PushUpPhase = .up
    private let pushUpDownThreshold: Float = -0.15   // hip drops 15cm below start
    private var pushUpBaselineHipY: Float?

    // MARK: - Jumping Jack State
    private enum JackPhase { case closed, open }
    private var jackPhase: JackPhase = .closed
    // Wrist spread ratio vs shoulder width
    private let jackOpenThreshold: Float = 1.6
    private let jackCloseThreshold: Float = 0.8

    // MARK: - Run State
    private enum RunLeg { case neither, left, right }
    private var lastHighKnee: RunLeg = .neither
    private let kneeRiseThreshold: Float = 0.10    // knee Y > hip Y + threshold

    // MARK: - Update

    func update(joints: JointTransforms) {
        detectPushUp(joints: joints)
        detectJumpingJack(joints: joints)
        detectRunning(joints: joints)
    }

    // MARK: - Push-Up Detection
    // Track hip (root) height relative to shoulders
    private func detectPushUp(joints: JointTransforms) {
        guard
            let hipTransform = joints[ARSkeleton.JointName(rawValue: JointNames.root)!],
            let leftShoulderTransform = joints[ARSkeleton.JointName(rawValue: JointNames.leftUpperArm)!],
            let rightShoulderTransform = joints[ARSkeleton.JointName(rawValue: JointNames.rightUpperArm)!]
        else { return }

        let hipY = hipTransform.columns.3.y
        let avgShoulderY = (leftShoulderTransform.columns.3.y + rightShoulderTransform.columns.3.y) / 2

        // Set baseline on first valid measurement
        if pushUpBaselineHipY == nil {
            pushUpBaselineHipY = hipY - avgShoulderY
        }

        let relativeHipY = hipY - avgShoulderY

        switch pushUpPhase {
        case .up:
            if relativeHipY < (pushUpBaselineHipY! + pushUpDownThreshold) {
                pushUpPhase = .down
            }
        case .down:
            if relativeHipY >= (pushUpBaselineHipY! - 0.03) {
                pushUpPhase = .up
                pushUpCount += 1
                onPushUp?(pushUpCount)
            }
        }
    }

    // MARK: - Jumping Jack Detection
    // Wrists spread wide = open, together = closed
    private func detectJumpingJack(joints: JointTransforms) {
        guard
            let leftWristTransform = joints[ARSkeleton.JointName(rawValue: JointNames.leftHand)!],
            let rightWristTransform = joints[ARSkeleton.JointName(rawValue: JointNames.rightHand)!],
            let leftShoulderTransform = joints[ARSkeleton.JointName(rawValue: JointNames.leftUpperArm)!],
            let rightShoulderTransform = joints[ARSkeleton.JointName(rawValue: JointNames.rightUpperArm)!]
        else { return }

        let leftWristX  = leftWristTransform.columns.3.x
        let rightWristX = rightWristTransform.columns.3.x
        let wristSpread = abs(rightWristX - leftWristX)

        let leftShoulderX  = leftShoulderTransform.columns.3.x
        let rightShoulderX = rightShoulderTransform.columns.3.x
        let shoulderWidth  = abs(rightShoulderX - leftShoulderX)

        guard shoulderWidth > 0.01 else { return }
        let spreadRatio = wristSpread / shoulderWidth

        switch jackPhase {
        case .closed:
            if spreadRatio >= jackOpenThreshold {
                jackPhase = .open
            }
        case .open:
            if spreadRatio <= jackCloseThreshold {
                jackPhase = .closed
                jumpingJackCount += 1
                onJumpingJack?(jumpingJackCount)
            }
        }
    }

    // MARK: - Run-in-Place Detection
    // Alternating knee rises above hip
    private func detectRunning(joints: JointTransforms) {
        guard
            let leftKneeTransform = joints[ARSkeleton.JointName(rawValue: JointNames.leftKnee)!],
            let rightKneeTransform = joints[ARSkeleton.JointName(rawValue: JointNames.rightKnee)!],
            let hipTransform = joints[ARSkeleton.JointName(rawValue: JointNames.root)!]
        else { return }

        let hipY = hipTransform.columns.3.y
        let leftKneeY = leftKneeTransform.columns.3.y
        let rightKneeY = rightKneeTransform.columns.3.y

        let leftRaised  = leftKneeY  > hipY + kneeRiseThreshold
        let rightRaised = rightKneeY > hipY + kneeRiseThreshold

        if leftRaised && lastHighKnee != .left {
            lastHighKnee = .left
            runStepCount += 1
            onRunStep?(runStepCount)
        } else if rightRaised && lastHighKnee != .right {
            lastHighKnee = .right
            runStepCount += 1
            onRunStep?(runStepCount)
        } else if !leftRaised && !rightRaised {
            lastHighKnee = .neither
        }
    }

    func reset() {
        pushUpCount = 0
        jumpingJackCount = 0
        runStepCount = 0
        pushUpPhase = .up
        jackPhase = .closed
        lastHighKnee = .neither
        pushUpBaselineHipY = nil
    }
}
