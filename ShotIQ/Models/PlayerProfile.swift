import Foundation

enum ShootingHand: String, Codable, CaseIterable {
    case right = "Right"
    case left = "Left"
}

struct PlayerProfile: Codable {
    var name: String
    var shootingHand: ShootingHand
    var totalShots: Int
    var totalMakes: Int
    var totalSessions: Int
    var bestFormScore: Double
    var bestHotStreak: Int
    var totalPushUps: Int
    var totalJumpingJacks: Int
    var totalRunSteps: Int
    var createdAt: Date

    init() {
        name = "Player"
        shootingHand = .right
        totalShots = 0
        totalMakes = 0
        totalSessions = 0
        bestFormScore = 0
        bestHotStreak = 0
        totalPushUps = 0
        totalJumpingJacks = 0
        totalRunSteps = 0
        createdAt = Date()
    }

    var careerShootingPercentage: Double {
        guard totalShots > 0 else { return 0 }
        return Double(totalMakes) / Double(totalShots) * 100
    }

    mutating func addSession(_ session: SessionData) {
        totalShots += session.totalShots
        totalMakes += session.makes
        totalSessions += 1
        bestFormScore = max(bestFormScore, session.averageFormScore)
        bestHotStreak = max(bestHotStreak, session.maxHotStreak)
        totalPushUps += session.exercises.pushUps
        totalJumpingJacks += session.exercises.jumpingJacks
        totalRunSteps += session.exercises.runSteps
    }

    // MARK: Persistence
    private static let profileKey = "shotiq_player_profile"

    static func load() -> PlayerProfile {
        guard let data = UserDefaults.standard.data(forKey: profileKey),
              let profile = try? JSONDecoder().decode(PlayerProfile.self, from: data) else {
            return PlayerProfile()
        }
        return profile
    }

    static func save(_ profile: PlayerProfile) {
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: profileKey)
        }
    }
}
