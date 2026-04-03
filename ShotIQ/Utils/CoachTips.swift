import Foundation

struct CoachTip: Identifiable {
    let id = UUID()
    let category: TipCategory
    let title: String
    let body: String
    let emoji: String
}

enum TipCategory: String {
    case elbow       = "Elbow"
    case release     = "Release"
    case followThrough = "Follow-Through"
    case general     = "General"
    case workout     = "Workout"
}

struct CoachTips {

    // MARK: - Static Tips Database

    static let all: [CoachTip] = [
        // Elbow
        CoachTip(category: .elbow,
                 title: "Elbow Under the Ball",
                 body: "Keep your shooting elbow directly under the ball at release. Think of creating an 'L' shape with your arm — this maximizes control and arc.",
                 emoji: "💪"),
        CoachTip(category: .elbow,
                 title: "90° at Release",
                 body: "The ideal elbow angle at release is approximately 90°. Too bent and the ball goes flat; too straight and you lose arc. Find your sweet spot.",
                 emoji: "📐"),
        CoachTip(category: .elbow,
                 title: "Elbow Pointing to Rim",
                 body: "As you shoot, point your elbow at the rim. This aligns your shot naturally and reduces side-to-side deviation.",
                 emoji: "🎯"),

        // Release
        CoachTip(category: .release,
                 title: "High Release Point",
                 body: "Release the ball at your highest possible point — above your head, not in front of it. This makes your shot harder to block and improves arc.",
                 emoji: "⬆️"),
        CoachTip(category: .release,
                 title: "Backspin",
                 body: "A proper wrist snap creates consistent backspin. Backspin softens the shot and increases the chance of a friendly bounce off the rim.",
                 emoji: "🌀"),
        CoachTip(category: .release,
                 title: "Finger Pads",
                 body: "Balance the ball on your finger pads, not your palm. Your guide hand stays on the side for balance but doesn't push the ball.",
                 emoji: "👆"),

        // Follow-Through
        CoachTip(category: .followThrough,
                 title: "Hold the Follow-Through",
                 body: "After releasing the ball, hold your wrist in the 'goose neck' position for at least half a second. This ensures consistent mechanics every time.",
                 emoji: "🦢"),
        CoachTip(category: .followThrough,
                 title: "Wrist Snap",
                 body: "The final wrist snap is what puts arc and spin on the ball. Think 'reaching into the cookie jar on the top shelf' — reach up and snap down.",
                 emoji: "🍪"),
        CoachTip(category: .followThrough,
                 title: "Eyes on the Rim",
                 body: "Keep your eyes focused on the back of the rim through your entire follow-through. Don't watch the ball mid-flight — trust your mechanics.",
                 emoji: "👀"),

        // General
        CoachTip(category: .general,
                 title: "BEEF Fundamentals",
                 body: "Remember BEEF: Balance → Eyes → Elbow → Follow-through. Run through this checklist before every practice session.",
                 emoji: "🐄"),
        CoachTip(category: .general,
                 title: "Consistent Routine",
                 body: "Develop a pre-shot routine: ball bounces, breath, bend, shoot. Consistency in routine builds muscle memory that holds under pressure.",
                 emoji: "🔄"),
        CoachTip(category: .general,
                 title: "Catch and Shoot",
                 body: "On catch-and-shoot opportunities, have your feet set and hands ready before the ball arrives. The shot starts before you receive the pass.",
                 emoji: "⚡"),

        // Workout
        CoachTip(category: .workout,
                 title: "Plyometric Training",
                 body: "Jumping jacks and jump squats build explosive leg power. Stronger legs = higher arc on your shot and better off-the-dribble ability.",
                 emoji: "🦵"),
        CoachTip(category: .workout,
                 title: "Core Strength",
                 body: "Push-ups strengthen your core and upper body. A stable core is the foundation of a repeatable, consistent shot.",
                 emoji: "🏋️"),
        CoachTip(category: .workout,
                 title: "Conditioning",
                 body: "Running in place builds game-condition stamina. Late-game shots require the same mechanics as fresh ones — train tired to shoot tired.",
                 emoji: "🏃"),
    ]

    // MARK: - Query Methods

    static func tips(for category: TipCategory) -> [CoachTip] {
        all.filter { $0.category == category }
    }

    static func randomTip() -> CoachTip {
        all.randomElement()!
    }

    static func postSessionTips(formScore: FormScore) -> [CoachTip] {
        var tips: [CoachTip] = []

        if formScore.elbowScore < 60 {
            tips.append(contentsOf: CoachTips.tips(for: .elbow).prefix(1))
        }
        if formScore.releaseHeightScore < 60 {
            tips.append(contentsOf: CoachTips.tips(for: .release).prefix(1))
        }
        if formScore.followThroughScore < 60 {
            tips.append(contentsOf: CoachTips.tips(for: .followThrough).prefix(1))
        }
        if tips.isEmpty {
            tips.append(CoachTips.randomTip())
        }
        return tips
    }
}
