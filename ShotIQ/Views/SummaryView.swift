import SwiftUI

struct SummaryView: View {
    @EnvironmentObject var appState: AppState
    @State private var showTips = false
    @State private var animateIn = false

    private var session: SessionData? { appState.currentSession }

    var body: some View {
        ZStack {
            Color(hex: "#0a0a0a").ignoresSafeArea()

            RadialGradient(
                colors: [Color(hex: "#f97316").opacity(0.12), .clear],
                center: .top,
                startRadius: 0,
                endRadius: 500
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Text(headerEmoji)
                            .font(.system(size: 60))
                            .scaleEffect(animateIn ? 1 : 0.1)
                            .animation(.spring(response: 0.5, dampingFraction: 0.5).delay(0.1), value: animateIn)

                        Text("Session Complete!")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundColor(.white)

                        Text(headerSubtitle)
                            .font(.system(size: 15))
                            .foregroundColor(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 60)

                    // Main stats grid
                    if let s = session, s.mode == .shooting {
                        ShootingStatsCard(session: s)
                            .opacity(animateIn ? 1 : 0)
                            .offset(y: animateIn ? 0 : 20)
                            .animation(.spring().delay(0.2), value: animateIn)

                        FormBreakdownCard(session: s)
                            .opacity(animateIn ? 1 : 0)
                            .offset(y: animateIn ? 0 : 20)
                            .animation(.spring().delay(0.3), value: animateIn)
                    } else if let s = session, s.mode == .workout {
                        WorkoutStatsCard(session: s)
                            .opacity(animateIn ? 1 : 0)
                            .offset(y: animateIn ? 0 : 20)
                            .animation(.spring().delay(0.2), value: animateIn)
                    }

                    // Coach Tips
                    CoachTipsCard(session: session)
                        .opacity(animateIn ? 1 : 0)
                        .offset(y: animateIn ? 0 : 20)
                        .animation(.spring().delay(0.4), value: animateIn)

                    // Hot streak badge
                    if let s = session, s.maxHotStreak >= 3 {
                        HotStreakBadge(streak: s.maxHotStreak)
                            .opacity(animateIn ? 1 : 0)
                            .animation(.spring().delay(0.5), value: animateIn)
                    }

                    // Actions
                    VStack(spacing: 12) {
                        Button(action: {
                            if session?.mode == .workout {
                                appState.startWorkout()
                            } else {
                                appState.startSession()
                            }
                        }) {
                            Label("Play Again", systemImage: "arrow.clockwise")
                                .font(.system(size: 17, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(hex: "#f97316"))
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        Button(action: { appState.returnHome() }) {
                            Label("Home", systemImage: "house.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.white.opacity(0.08))
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                )
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 48)
                }
            }
        }
        .onAppear {
            withAnimation { animateIn = true }
            if let s = session {
                NBAJamChants.shared.sessionEnd(shots: s.totalShots, makes: s.makes)
            }
        }
    }

    var headerEmoji: String {
        guard let s = session else { return "🏀" }
        if s.mode == .workout { return "💪" }
        let pct = s.shootingPercentage
        switch pct {
        case 80...: return "🔥"
        case 60..<80: return "⭐"
        case 40..<60: return "👍"
        default: return "🏀"
        }
    }

    var headerSubtitle: String {
        guard let s = session else { return "Great work!" }
        if s.mode == .workout {
            return "Workout complete — you crushed it!"
        }
        let duration = Int(s.duration / 60)
        return "\(s.totalShots) shots in \(duration) minute\(duration == 1 ? "" : "s")"
    }
}

// MARK: - Cards

struct ShootingStatsCard: View {
    let session: SessionData

    var body: some View {
        VStack(spacing: 20) {
            SectionHeader(title: "Shooting Stats", icon: "sportscourt.fill")

            HStack(spacing: 0) {
                BigStat(
                    value: "\(session.makes)/\(session.totalShots)",
                    label: "Makes/Shots"
                )
                BigStat(
                    value: String(format: "%.0f%%", session.shootingPercentage),
                    label: "FG%",
                    accent: true
                )
                BigStat(
                    value: String(format: "%.0f", session.averageFormScore),
                    label: "Avg Form"
                )
            }

            if session.maxHotStreak > 0 {
                HStack {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.orange)
                    Text("Best streak: \(session.maxHotStreak) in a row")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                    Spacer()
                }
            }
        }
        .padding(20)
        .cardBackground()
        .padding(.horizontal, 24)
    }
}

struct FormBreakdownCard: View {
    let session: SessionData

    var averageElbow: Double {
        guard !session.shots.isEmpty else { return 0 }
        return session.shots.map { $0.elbowAngle }.reduce(0, +) / Double(session.shots.count)
    }

    var averageReleaseHeight: Double {
        guard !session.shots.isEmpty else { return 0 }
        return session.shots.map { $0.releaseHeight }.reduce(0, +) / Double(session.shots.count)
    }

    var averageFollowThrough: Double {
        guard !session.shots.isEmpty else { return 0 }
        return session.shots.map { $0.followThrough }.reduce(0, +) / Double(session.shots.count)
    }

    var body: some View {
        VStack(spacing: 16) {
            SectionHeader(title: "Form Breakdown", icon: "chart.bar.fill")

            VStack(spacing: 12) {
                FormDetailRow(
                    label: "Elbow Angle",
                    value: String(format: "%.0f°", averageElbow),
                    ideal: "~90°",
                    score: elbowScore(averageElbow)
                )
                FormDetailRow(
                    label: "Follow-Through",
                    value: String(format: "%.2fs", averageFollowThrough),
                    ideal: ">0.5s",
                    score: followThroughScore(averageFollowThrough)
                )
            }

            // Form score history mini chart
            if session.shots.count > 1 {
                FormMiniChart(scores: session.shots.map { $0.formScore })
            }
        }
        .padding(20)
        .cardBackground()
        .padding(.horizontal, 24)
    }

    func elbowScore(_ angle: Double) -> Double {
        max(0, 100 - abs(angle - 90) * 2)
    }

    func followThroughScore(_ duration: Double) -> Double {
        min(100, duration / 0.5 * 100)
    }
}

struct WorkoutStatsCard: View {
    let session: SessionData

    var body: some View {
        VStack(spacing: 16) {
            SectionHeader(title: "Workout Stats", icon: "figure.strengthtraining.traditional")

            HStack(spacing: 0) {
                BigStat(value: "\(session.exercises.pushUps)",      label: "Push-Ups")
                BigStat(value: "\(session.exercises.jumpingJacks)", label: "Jacks", accent: true)
                BigStat(value: "\(session.exercises.runSteps)",     label: "Steps")
            }

            let totalCalsBurned = Int(
                Double(session.exercises.pushUps) * 0.32 +
                Double(session.exercises.jumpingJacks) * 0.2 +
                Double(session.exercises.runSteps) * 0.05
            )
            HStack {
                Image(systemName: "flame.fill")
                    .foregroundColor(Color(hex: "#f97316"))
                Text("~\(totalCalsBurned) calories burned (estimate)")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
            }
        }
        .padding(20)
        .cardBackground()
        .padding(.horizontal, 24)
    }
}

struct CoachTipsCard: View {
    let session: SessionData?

    var tips: [CoachTip] {
        guard let s = session, !s.shots.isEmpty else {
            return [CoachTips.randomTip()]
        }
        // Build a dummy form score from session averages
        let avgForm = s.averageFormScore
        let avgElbow = s.shots.map { $0.elbowAngle }.reduce(0, +) / Double(s.shots.count)
        let avgFT = s.shots.map { $0.followThrough }.reduce(0, +) / Double(s.shots.count)
        let fakeFormScore = FormScore(
            total: avgForm,
            elbowScore: max(0, 100 - abs(avgElbow - 90) * 2),
            releaseHeightScore: 70,
            followThroughScore: min(100, avgFT / 0.5 * 100),
            grade: "B",
            tips: []
        )
        return CoachTips.postSessionTips(formScore: fakeFormScore)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Coach Says", icon: "person.bust.fill")

            ForEach(tips) { tip in
                HStack(alignment: .top, spacing: 12) {
                    Text(tip.emoji)
                        .font(.title2)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tip.title)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                        Text(tip.body)
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.65))
                            .lineLimit(4)
                    }
                }
                .padding(14)
                .background(Color.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(20)
        .cardBackground()
        .padding(.horizontal, 24)
    }
}

struct HotStreakBadge: View {
    let streak: Int

    var body: some View {
        HStack(spacing: 12) {
            Text("🔥")
                .font(.title)
            VStack(alignment: .leading, spacing: 2) {
                Text("BOOM SHAKALAKA!")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: "#f97316"))
                Text("\(streak) shots in a row — you were ON FIRE!")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.7))
            }
            Spacer()
        }
        .padding(16)
        .background(Color(hex: "#f97316").opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(hex: "#f97316").opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal, 24)
    }
}

// MARK: - Small reusables

struct SectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(Color(hex: "#f97316"))
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)
            Spacer()
        }
    }
}

struct BigStat: View {
    let value: String
    let label: String
    var accent: Bool = false

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundColor(accent ? Color(hex: "#f97316") : .white)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
    }
}

struct FormDetailRow: View {
    let label: String
    let value: String
    let ideal: String
    let score: Double

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                Text("Ideal: \(ideal)")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.5))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(value)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                Text(String(format: "%.0f pts", score))
                    .font(.system(size: 11))
                    .foregroundColor(score >= 70 ? .green : Color(hex: "#f97316"))
            }
        }
    }
}

struct FormMiniChart: View {
    let scores: [Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Form over time")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.4))

            GeometryReader { geo in
                HStack(alignment: .bottom, spacing: 2) {
                    ForEach(Array(scores.enumerated()), id: \.offset) { _, score in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(barColor(score))
                            .frame(
                                width: max(4, (geo.size.width - CGFloat(scores.count) * 2) / CGFloat(scores.count)),
                                height: max(4, geo.size.height * CGFloat(score / 100))
                            )
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 40)
        }
    }

    func barColor(_ score: Double) -> Color {
        switch score {
        case 75...:  return .green
        case 50..<75: return Color(hex: "#f97316")
        default: return .red
        }
    }
}

// MARK: - ViewModifier

extension View {
    func cardBackground() -> some View {
        self
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

#Preview {
    SummaryView()
        .environmentObject(AppState())
}
