import SwiftUI
import ARKit

struct SessionView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var tracker = ARBodyTracker()
    @StateObject private var shotDetector = ShotDetector()
    @StateObject private var session = SessionData()

    private let formScorer = FormScorer()
    private let chants = NBAJamChants.shared

    @State private var showMakeMissPopup = false
    @State private var lastShotResult: ShotResult?
    @State private var showBoomShakalaka = false
    @State private var boomScale: CGFloat = 0.5
    @State private var shoulderHeight: Float = 1.5
    @State private var isARSupported = ARBodyTrackingConfiguration.isSupported

    var body: some View {
        ZStack {
            // AR View (or fallback)
            if isARSupported {
                ARBodyTrackingView(tracker: tracker)
                    .ignoresSafeArea()
            } else {
                // Simulator / unsupported device fallback
                Color.black.ignoresSafeArea()
                VStack(spacing: 16) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.white.opacity(0.3))
                    Text("ARKit Body Tracking")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                    Text("Requires iPhone with A12+ chip\nrunning iOS 16+")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.white.opacity(0.5))
                    Text("(Demo mode on simulator)")
                        .font(.caption)
                        .foregroundColor(Color(hex: "#f97316"))
                }
            }

            // HUD Overlay
            VStack(spacing: 0) {
                // Top HUD
                HStack(alignment: .top) {
                    // Left: Shot stats
                    VStack(alignment: .leading, spacing: 8) {
                        HUDStat(
                            icon: "sportscourt.fill",
                            value: "\(session.makes)/\(session.totalShots)",
                            label: "Shots"
                        )
                        HUDStat(
                            icon: "percent",
                            value: session.totalShots > 0
                                ? String(format: "%.0f%%", session.shootingPercentage)
                                : "—",
                            label: "FG%"
                        )
                    }
                    .padding(16)
                    .background(.ultraThinMaterial.opacity(0.8))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Spacer()

                    // Right: Form score + tracking indicator
                    VStack(alignment: .trailing, spacing: 8) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(tracker.isTracking ? Color.green : Color.red)
                                .frame(width: 8, height: 8)
                            Text(tracker.isTracking ? "Tracking" : "No Body")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.8))
                        }

                        if !session.shots.isEmpty {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(String(format: "%.0f", session.averageFormScore))
                                    .font(.system(size: 28, weight: .black, design: .rounded))
                                    .foregroundColor(formScoreColor(session.averageFormScore))
                                Text("Form Score")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        }
                    }
                    .padding(16)
                    .background(.ultraThinMaterial.opacity(0.8))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)

                Spacer()

                // Phase indicator
                if tracker.isTracking {
                    PhaseIndicator(phase: shotDetector.currentPhase)
                        .padding(.bottom, 16)
                }

                // Bottom HUD
                VStack(spacing: 12) {
                    // Hot streak badge
                    if session.hotStreak >= 2 {
                        HStack(spacing: 6) {
                            Image(systemName: "flame.fill")
                                .foregroundColor(.orange)
                            Text("\(session.hotStreak) in a row!")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.2))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.orange.opacity(0.5), lineWidth: 1))
                    }

                    // Manual make/miss buttons (for real games where detection is ambiguous)
                    HStack(spacing: 16) {
                        Button(action: { recordManualResult(.miss) }) {
                            Label("Miss", systemImage: "xmark.circle.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.red.opacity(0.3))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.red.opacity(0.5), lineWidth: 1)
                                )
                        }

                        Button(action: { recordManualResult(.make) }) {
                            Label("Make", systemImage: "checkmark.circle.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.green.opacity(0.3))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.green.opacity(0.5), lineWidth: 1)
                                )
                        }

                        Button(action: { appState.endSession() }) {
                            Image(systemName: "stop.circle.fill")
                                .font(.title)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 48)
            }

            // BOOM SHAKALAKA overlay
            if showBoomShakalaka {
                Text("BOOM\nSHAKALAKA! 🔥")
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "#f97316"), Color(hex: "#fbbf24")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: .orange.opacity(0.6), radius: 20)
                    .scaleEffect(boomScale)
                    .onAppear {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                            boomScale = 1.0
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation(.easeOut(duration: 0.3)) {
                                boomScale = 0.01
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                showBoomShakalaka = false
                                boomScale = 0.5
                            }
                        }
                    }
            }

            // Make/Miss popup
            if showMakeMissPopup, let result = lastShotResult {
                MakeMissPopup(result: result)
                    .transition(.scale.combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            withAnimation { showMakeMissPopup = false }
                        }
                    }
            }
        }
        .onAppear {
            setupDetection()
            if isARSupported { tracker.start() }
        }
        .onDisappear {
            tracker.stop()
            chants.stopAll()
        }
    }

    // MARK: - Setup

    private func setupDetection() {
        shotDetector.shootingHand = appState.playerProfile.shootingHand

        shotDetector.onShotDetected = { [weak shotDetector] detectedShot in
            guard let shotDetector = shotDetector else { return }

            // Score form
            let formScore = formScorer.score(shot: detectedShot, shoulderHeight: shoulderHeight)

            let record = ShotRecord(
                timestamp: detectedShot.timestamp,
                formScore: formScore.total,
                elbowAngle: Double(detectedShot.elbowAngleAtRelease),
                releaseHeight: Double(detectedShot.releaseHeight),
                followThrough: Double(detectedShot.followThroughDuration),
                isMake: nil
            )

            session.addShot(record)
            appState.currentSession = session

            // Show popup
            withAnimation(.spring()) {
                lastShotResult = ShotResult(
                    formScore: formScore,
                    shotNumber: session.totalShots
                )
                showMakeMissPopup = true
            }

            // Chants
            if session.hotStreak >= 3 {
                showBoomShakalaka = true
                chants.hotStreak(count: session.hotStreak)
            } else {
                chants.goodShot(formScore: formScore.total)
            }
        }

        tracker.onJointsUpdated = { joints in
            shotDetector.update(joints: joints)

            // Update shoulder height for form scoring
            if let shoulderTransform = joints[ARSkeleton.JointName(rawValue: JointNames.rightUpperArm)!] {
                shoulderHeight = shoulderTransform.columns.3.y
            }
        }
    }

    private func recordManualResult(_ result: ShotResultType) {
        guard !session.shots.isEmpty else { return }
        var lastShot = session.shots[session.shots.count - 1]
        lastShot.isMake = result == .make
        session.shots[session.shots.count - 1] = lastShot

        if result == .miss {
            chants.missedShot()
        }
    }

    private func formScoreColor(_ score: Double) -> Color {
        switch score {
        case 80...:  return .green
        case 60..<80: return Color(hex: "#f97316")
        default: return .red
        }
    }
}

enum ShotResultType { case make, miss }

struct ShotResult {
    let formScore: FormScore
    let shotNumber: Int
}

// MARK: - Supporting Views

struct HUDStat: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "#f97316"))
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
    }
}

struct PhaseIndicator: View {
    let phase: ShotPhase

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(phaseColor)
                .frame(width: 8, height: 8)
            Text(phase.rawValue.capitalized)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.ultraThinMaterial.opacity(0.7))
        .clipShape(Capsule())
    }

    var phaseColor: Color {
        switch phase {
        case .idle:         return .gray
        case .gathering:    return .blue
        case .rising:       return .yellow
        case .release:      return Color(hex: "#f97316")
        case .followThrough: return .green
        }
    }
}

struct MakeMissPopup: View {
    let result: ShotResult

    var body: some View {
        VStack(spacing: 12) {
            Text("Shot \(result.shotNumber)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.6))

            Text(result.formScore.grade)
                .font(.system(size: 56, weight: .black, design: .rounded))
                .foregroundColor(gradeColor(result.formScore.grade))

            VStack(spacing: 4) {
                FormBar(label: "Elbow",    value: result.formScore.elbowScore)
                FormBar(label: "Height",   value: result.formScore.releaseHeightScore)
                FormBar(label: "Follow ✋", value: result.formScore.followThroughScore)
            }

            if let tip = result.formScore.tips.first {
                Text(tip)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
        }
        .padding(24)
        .frame(width: 260)
        .background(Color(hex: "#1a1a1a").opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.5), radius: 20)
    }

    func gradeColor(_ grade: String) -> Color {
        switch grade {
        case "A+", "A": return .green
        case "B":       return Color(hex: "#f97316")
        case "C":       return .yellow
        default:        return .red
        }
    }
}

struct FormBar: View {
    let label: String
    let value: Double

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
                .frame(width: 70, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.1))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(barColor(value))
                        .frame(width: geo.size.width * CGFloat(value / 100))
                }
            }
            .frame(height: 6)
            Text(String(format: "%.0f", value))
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
                .frame(width: 28, alignment: .trailing)
        }
    }

    func barColor(_ value: Double) -> Color {
        switch value {
        case 75...:  return .green
        case 50..<75: return Color(hex: "#f97316")
        default: return .red
        }
    }
}

#Preview {
    SessionView()
        .environmentObject(AppState())
}
