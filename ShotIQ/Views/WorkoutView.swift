import SwiftUI
import ARKit

struct WorkoutView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var tracker = ARBodyTracker()
    @StateObject private var exerciseDetector = ExerciseDetector()
    @StateObject private var session = SessionData()

    private let chants = NBAJamChants.shared
    private let isARSupported = ARBodyTrackingConfiguration.isSupported

    @State private var activeExercise: WorkoutExercise = .pushUps
    @State private var showCelebration = false
    @State private var celebrationText = ""
    @State private var elapsedTime: TimeInterval = 0
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            // AR Background
            if isARSupported {
                ARBodyTrackingView(tracker: tracker)
                    .ignoresSafeArea()
            } else {
                Color.black.ignoresSafeArea()
                VStack {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.system(size: 80))
                        .foregroundColor(.white.opacity(0.2))
                    Text("ARKit required for body tracking")
                        .foregroundColor(.white.opacity(0.4))
                }
            }

            // Dark overlay for readability
            LinearGradient(
                colors: [.black.opacity(0.5), .clear, .black.opacity(0.7)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar
                HStack {
                    Button(action: { appState.endSession() }) {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                            Text("Done")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                    }
                    Spacer()
                    Text(timeString(elapsedTime))
                        .font(.system(size: 16, weight: .mono))
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.horizontal, 24)
                .padding(.top, 60)

                // Exercise selector
                ExerciseSelector(selected: $activeExercise)
                    .padding(.horizontal, 24)
                    .padding(.top, 20)

                Spacer()

                // Main counter
                VStack(spacing: 8) {
                    Text(activeExerciseCount)
                        .font(.system(size: 96, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(hex: "#f97316"), Color(hex: "#fb923c")],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .contentTransition(.numericText())
                        .animation(.spring(), value: activeExerciseCount)

                    Text(activeExerciseLabel)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }

                Spacer()

                // All exercise counters
                HStack(spacing: 0) {
                    ExerciseCounter(
                        icon: "figure.strengthtraining.traditional",
                        count: exerciseDetector.pushUpCount,
                        label: "Push-Ups"
                    )
                    Divider().background(Color.white.opacity(0.1)).frame(height: 50)
                    ExerciseCounter(
                        icon: "figure.jumprope",
                        count: exerciseDetector.jumpingJackCount,
                        label: "Jacks"
                    )
                    Divider().background(Color.white.opacity(0.1)).frame(height: 50)
                    ExerciseCounter(
                        icon: "figure.run",
                        count: exerciseDetector.runStepCount,
                        label: "Steps"
                    )
                }
                .padding(16)
                .background(.ultraThinMaterial.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 24)

                // AR status
                HStack(spacing: 6) {
                    Circle()
                        .fill(tracker.isTracking ? Color.green : Color.red)
                        .frame(width: 6, height: 6)
                    Text(tracker.isTracking ? "Body detected" : "Step into frame")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.top, 12)
                .padding(.bottom, 48)
            }

            // Celebration overlay
            if showCelebration {
                Text(celebrationText)
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "#f97316"), .yellow],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: .orange.opacity(0.6), radius: 10)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .onAppear {
            setupDetectors()
            if isARSupported { tracker.start() }
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                elapsedTime += 1
            }
        }
        .onDisappear {
            tracker.stop()
            timer?.invalidate()
            chants.stopAll()
            // Sync to session
            session.exercises = ExerciseRecord(
                pushUps: exerciseDetector.pushUpCount,
                jumpingJacks: exerciseDetector.jumpingJackCount,
                runSteps: exerciseDetector.runStepCount
            )
            appState.currentSession = session
        }
    }

    // MARK: - Computed

    var activeExerciseCount: String {
        switch activeExercise {
        case .pushUps:      return "\(exerciseDetector.pushUpCount)"
        case .jumpingJacks: return "\(exerciseDetector.jumpingJackCount)"
        case .running:      return "\(exerciseDetector.runStepCount)"
        }
    }

    var activeExerciseLabel: String {
        switch activeExercise {
        case .pushUps:      return "Push-Ups"
        case .jumpingJacks: return "Jumping Jacks"
        case .running:      return "Run Steps"
        }
    }

    // MARK: - Setup

    private func setupDetectors() {
        exerciseDetector.onPushUp = { count in
            if count % 5 == 0 {
                celebrateWith("💪 \(count) Push-Ups!")
            }
            chants.workoutMilestone(exercise: "push-ups", count: count)
        }

        exerciseDetector.onJumpingJack = { count in
            if count % 10 == 0 {
                celebrateWith("⭐ \(count) Jumping Jacks!")
            }
            chants.workoutMilestone(exercise: "jumping jacks", count: count)
        }

        exerciseDetector.onRunStep = { count in
            if count % 20 == 0 {
                celebrateWith("🏃 \(count) Steps!")
            }
        }

        tracker.onJointsUpdated = { joints in
            self.exerciseDetector.update(joints: joints)
        }
    }

    private func celebrateWith(_ text: String) {
        withAnimation(.spring()) {
            celebrationText = text
            showCelebration = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeOut) {
                showCelebration = false
            }
        }
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Supporting Views

enum WorkoutExercise: String, CaseIterable {
    case pushUps       = "Push-Ups"
    case jumpingJacks  = "Jacks"
    case running       = "Run"

    var icon: String {
        switch self {
        case .pushUps:      return "figure.strengthtraining.traditional"
        case .jumpingJacks: return "figure.jumprope"
        case .running:      return "figure.run"
        }
    }
}

struct ExerciseSelector: View {
    @Binding var selected: WorkoutExercise

    var body: some View {
        HStack(spacing: 8) {
            ForEach(WorkoutExercise.allCases, id: \.self) { exercise in
                Button(action: { withAnimation { selected = exercise } }) {
                    HStack(spacing: 6) {
                        Image(systemName: exercise.icon)
                            .font(.system(size: 13))
                        Text(exercise.rawValue)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(selected == exercise ? Color(hex: "#f97316") : Color.white.opacity(0.1))
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                }
            }
        }
    }
}

struct ExerciseCounter: View {
    let icon: String
    let count: Int
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(Color(hex: "#f97316"))
            Text("\(count)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .contentTransition(.numericText())
                .animation(.spring(), value: count)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    WorkoutView()
        .environmentObject(AppState())
}
