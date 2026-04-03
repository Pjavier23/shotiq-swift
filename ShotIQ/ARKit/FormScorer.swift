import Foundation
import ARKit

struct FormScore {
    var total: Double           // 0-100
    var elbowScore: Double      // 0-100 (ideal ~90° at release)
    var releaseHeightScore: Double  // 0-100 (higher release = better)
    var followThroughScore: Double  // 0-100 (longer follow-through = better)
    var grade: String           // A, B, C, D, F
    var tips: [String]          // coaching tips

    static let zero = FormScore(
        total: 0, elbowScore: 0, releaseHeightScore: 0,
        followThroughScore: 0, grade: "—", tips: []
    )
}

class FormScorer {

    // MARK: - Configuration
    // Ideal elbow angle at release: 90°
    private let idealElbowAngle: Float = 90.0
    private let elbowTolerance: Float = 25.0   // ±25° = perfect

    // Ideal follow-through duration: 0.4–1.0 seconds
    private let minFollowThrough: Float = 0.2
    private let goodFollowThrough: Float = 0.5

    // Relative to shoulder height
    private let minReleaseAboveShoulder: Float = 0.05

    // MARK: - Scoring

    func score(shot: DetectedShot, shoulderHeight: Float) -> FormScore {
        var tips: [String] = []

        // 1. Elbow score
        let elbowDiff = abs(shot.elbowAngleAtRelease - idealElbowAngle)
        let elbowScore: Double
        if elbowDiff <= elbowTolerance {
            elbowScore = Double(1.0 - (elbowDiff / elbowTolerance)) * 100
        } else {
            elbowScore = max(0, Double(1.0 - (elbowDiff / 90.0)) * 50)
        }

        if shot.elbowAngleAtRelease < idealElbowAngle - elbowTolerance {
            tips.append("Elbow too bent at release — aim for 90° extension")
        } else if shot.elbowAngleAtRelease > idealElbowAngle + elbowTolerance {
            tips.append("Arm too straight at release — keep slight elbow bend")
        }

        // 2. Release height score
        let releaseAboveShoulder = shot.releaseHeight - shoulderHeight
        let releaseHeightScore: Double
        if releaseAboveShoulder >= minReleaseAboveShoulder {
            releaseHeightScore = min(100, Double(releaseAboveShoulder / 0.3) * 100)
        } else {
            releaseHeightScore = max(0, Double((releaseAboveShoulder + 0.1) / 0.2) * 60)
        }

        if releaseAboveShoulder < minReleaseAboveShoulder {
            tips.append("Release point too low — shoot above your shoulder height")
        }

        // 3. Follow-through score
        let ftDuration = shot.followThroughDuration
        let followThroughScore: Double
        if ftDuration >= goodFollowThrough {
            followThroughScore = 100
        } else if ftDuration >= minFollowThrough {
            followThroughScore = Double((ftDuration - minFollowThrough) / (goodFollowThrough - minFollowThrough)) * 100
        } else {
            followThroughScore = 0
            tips.append("Hold your follow-through longer — snap the wrist and hold")
        }

        // Weighted total: elbow 40%, height 30%, follow-through 30%
        let total = elbowScore * 0.40 + releaseHeightScore * 0.30 + followThroughScore * 0.30

        let grade: String
        switch total {
        case 90...100: grade = "A+"
        case 80..<90:  grade = "A"
        case 70..<80:  grade = "B"
        case 60..<70:  grade = "C"
        case 50..<60:  grade = "D"
        default:        grade = "F"
        }

        if tips.isEmpty {
            tips.append(randomCompliment(for: total))
        }

        return FormScore(
            total: total,
            elbowScore: elbowScore,
            releaseHeightScore: releaseHeightScore,
            followThroughScore: followThroughScore,
            grade: grade,
            tips: tips
        )
    }

    private func randomCompliment(for score: Double) -> String {
        let great = ["Perfect release!", "Textbook form!", "That's NBA quality!",
                     "Butter-smooth mechanics!", "Larry Bird would be proud!"]
        let good  = ["Solid mechanics!", "Good form, keep it up!", "Clean release!"]
        let okay  = ["Getting there — stay consistent", "Not bad, keep working"]

        switch score {
        case 85...: return great.randomElement()!
        case 70..<85: return good.randomElement()!
        default: return okay.randomElement()!
        }
    }
}
