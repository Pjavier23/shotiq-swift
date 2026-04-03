import Foundation

enum SessionMode: String, Codable {
    case shooting
    case workout
}

struct ShotRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var timestamp: Date
    var formScore: Double      // 0-100
    var elbowAngle: Double     // degrees at release
    var releaseHeight: Double  // normalized 0-1
    var followThrough: Double  // duration in seconds
    var isMake: Bool?          // nil = unknown (auto), true/false = manual override
}

struct ExerciseRecord: Codable {
    var pushUps: Int = 0
    var jumpingJacks: Int = 0
    var runSteps: Int = 0
}

class SessionData: ObservableObject, Codable {
    var id: UUID = UUID()
    var startTime: Date = Date()
    var endTime: Date?
    var mode: SessionMode = .shooting

    @Published var shots: [ShotRecord] = []
    @Published var exercises: ExerciseRecord = ExerciseRecord()
    @Published var hotStreak: Int = 0
    @Published var maxHotStreak: Int = 0

    // Computed
    var totalShots: Int { shots.count }
    var makes: Int { shots.filter { $0.isMake == true }.count }
    var misses: Int { shots.filter { $0.isMake == false }.count }
    var shootingPercentage: Double {
        guard totalShots > 0 else { return 0 }
        return Double(makes) / Double(totalShots) * 100
    }
    var averageFormScore: Double {
        guard !shots.isEmpty else { return 0 }
        return shots.map { $0.formScore }.reduce(0, +) / Double(shots.count)
    }
    var duration: TimeInterval {
        let end = endTime ?? Date()
        return end.timeIntervalSince(startTime)
    }

    init() {}

    // MARK: Codable
    enum CodingKeys: String, CodingKey {
        case id, startTime, endTime, mode, shots, exercises, hotStreak, maxHotStreak
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        startTime = try container.decode(Date.self, forKey: .startTime)
        endTime = try container.decodeIfPresent(Date.self, forKey: .endTime)
        mode = try container.decodeIfPresent(SessionMode.self, forKey: .mode) ?? .shooting
        shots = try container.decode([ShotRecord].self, forKey: .shots)
        exercises = try container.decode(ExerciseRecord.self, forKey: .exercises)
        hotStreak = try container.decode(Int.self, forKey: .hotStreak)
        maxHotStreak = try container.decode(Int.self, forKey: .maxHotStreak)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(startTime, forKey: .startTime)
        try container.encodeIfPresent(endTime, forKey: .endTime)
        try container.encode(mode, forKey: .mode)
        try container.encode(shots, forKey: .shots)
        try container.encode(exercises, forKey: .exercises)
        try container.encode(hotStreak, forKey: .hotStreak)
        try container.encode(maxHotStreak, forKey: .maxHotStreak)
    }

    func addShot(_ shot: ShotRecord) {
        shots.append(shot)
        if shot.isMake == true {
            hotStreak += 1
            maxHotStreak = max(maxHotStreak, hotStreak)
        } else {
            hotStreak = 0
        }
    }

    // MARK: Persistence
    private static let historyKey = "shotiq_session_history"

    static func save(_ session: SessionData) {
        var history = loadHistory()
        history.append(session)
        // Keep last 50 sessions
        if history.count > 50 {
            history = Array(history.suffix(50))
        }
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }

    static func loadHistory() -> [SessionData] {
        guard let data = UserDefaults.standard.data(forKey: historyKey),
              let sessions = try? JSONDecoder().decode([SessionData].self, from: data) else {
            return []
        }
        return sessions
    }
}
