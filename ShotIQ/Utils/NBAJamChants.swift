import AVFoundation
import Foundation

class NBAJamChants: NSObject, AVSpeechSynthesizerDelegate {

    static let shared = NBAJamChants()

    private let synthesizer = AVSpeechSynthesizer()
    private var isSpeaking = false

    // MARK: - Chant Libraries

    private let hotStreakChants = [
        "He's on fire!",
        "Boom Shakalaka!",
        "Is it the shoes?",
        "He's heating up!",
        "Nobody can stop him!",
        "From downtown!",
        "He's unstoppable!",
        "Jam of the century!",
        "That's what I'm talking about!",
        "Raining threes!",
    ]

    private let goodFormChants = [
        "Textbook release!",
        "Silky smooth!",
        "Pure mechanics!",
        "That's NBA form right there!",
        "Beautiful shot!",
        "Money!",
        "Butter!",
    ]

    private let missChants = [
        "Rejected!",
        "No good!",
        "Brick city!",
        "Oh no he didn't!",
        "Throw it in the ocean!",
        "Airball! Airball!",
    ]

    private let workoutChants = [
        "Push it!",
        "Feel the burn!",
        "Beast mode activated!",
        "Let's go!",
        "You're a machine!",
        "No days off!",
    ]

    private let countdownChants = [
        "One more!",
        "Keep going!",
        "You've got this!",
        "Dominate!",
    ]

    // MARK: - Public Methods

    func boomShakalaka() {
        speak("Boom Shakalaka!", rate: 0.45, pitch: 1.3)
    }

    func onFire() {
        speak("He's on fire!", rate: 0.5, pitch: 1.2)
    }

    func hotStreak(count: Int) {
        let chant: String
        switch count {
        case 2:
            chant = "He's heating up!"
        case 3:
            chant = "He's on fire! Boom Shakalaka!"
        case 4:
            chant = "Is it the shoes? Nobody can stop him!"
        case 5...:
            chant = hotStreakChants.randomElement()!
        default:
            return
        }
        speak(chant, rate: 0.5, pitch: 1.2)
    }

    func goodShot(formScore: Double) {
        if formScore >= 85 {
            speak(goodFormChants.randomElement()!, rate: 0.5, pitch: 1.15)
        } else if formScore >= 70 {
            speak("Good shot!", rate: 0.5, pitch: 1.1)
        }
    }

    func missedShot() {
        speak(missChants.randomElement()!, rate: 0.48, pitch: 0.9)
    }

    func workoutMilestone(exercise: String, count: Int) {
        if count % 10 == 0 {
            speak("\(count) \(exercise)! \(workoutChants.randomElement()!)", rate: 0.5, pitch: 1.1)
        } else if count % 5 == 0 {
            speak(countdownChants.randomElement()!, rate: 0.5, pitch: 1.0)
        }
    }

    func sessionEnd(shots: Int, makes: Int) {
        let pct = shots > 0 ? Int(Double(makes) / Double(shots) * 100) : 0
        let message: String
        switch pct {
        case 80...100:
            message = "Amazing session! \(pct) percent shooting! You're the G.O.A.T.!"
        case 60..<80:
            message = "Great session! \(pct) percent! Steph Curry is watching!"
        case 40..<60:
            message = "Solid work! \(pct) percent shooting! Keep grinding!"
        default:
            message = "Session complete! \(shots) shots taken! Practice makes perfect!"
        }
        speak(message, rate: 0.5, pitch: 1.1)
    }

    // MARK: - Private

    private func speak(_ text: String, rate: Float = 0.5, pitch: Float = 1.0) {
        // Cancel current speech if not critical
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = rate
        utterance.pitchMultiplier = pitch
        utterance.volume = 0.9
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")

        // Activate audio session
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default,
                                                          options: [.mixWithOthers, .duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        synthesizer.speak(utterance)
    }

    func stopAll() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
