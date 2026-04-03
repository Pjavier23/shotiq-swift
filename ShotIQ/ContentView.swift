import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()

    var body: some View {
        Group {
            switch appState.currentScreen {
            case .home:
                HomeView()
                    .environmentObject(appState)
            case .session:
                SessionView()
                    .environmentObject(appState)
            case .workout:
                WorkoutView()
                    .environmentObject(appState)
            case .summary:
                SummaryView()
                    .environmentObject(appState)
            }
        }
        .preferredColorScheme(.dark)
    }
}

enum AppScreen {
    case home
    case session
    case workout
    case summary
}

class AppState: ObservableObject {
    @Published var currentScreen: AppScreen = .home
    @Published var currentSession: SessionData?
    @Published var playerProfile: PlayerProfile

    init() {
        self.playerProfile = PlayerProfile.load()
    }

    func startSession() {
        currentSession = SessionData()
        currentScreen = .session
    }

    func startWorkout() {
        currentSession = SessionData()
        currentSession?.mode = .workout
        currentScreen = .workout
    }

    func endSession() {
        if let session = currentSession {
            session.endTime = Date()
            SessionData.save(session)
            playerProfile.addSession(session)
            PlayerProfile.save(playerProfile)
        }
        currentScreen = .summary
    }

    func returnHome() {
        currentScreen = .home
    }
}

#Preview {
    ContentView()
}
