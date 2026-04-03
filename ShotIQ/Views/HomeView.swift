import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var showSettings = false
    @State private var animateLogo = false

    var body: some View {
        ZStack {
            // Background
            Color(hex: "#0a0a0a")
                .ignoresSafeArea()

            // Background glow
            RadialGradient(
                colors: [Color(hex: "#f97316").opacity(0.15), .clear],
                center: .top,
                startRadius: 50,
                endRadius: 400
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Spacer()
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .padding(.trailing, 24)
                    .padding(.top, 16)
                }

                Spacer()

                // Logo + Title
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: "#f97316").opacity(0.2))
                            .frame(width: 120, height: 120)
                            .scaleEffect(animateLogo ? 1.1 : 1.0)
                            .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: animateLogo)

                        Text("🏀")
                            .font(.system(size: 64))
                            .scaleEffect(animateLogo ? 1.05 : 1.0)
                            .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: animateLogo)
                    }

                    VStack(spacing: 4) {
                        Text("ShotIQ")
                            .font(.system(size: 48, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color(hex: "#f97316"), Color(hex: "#fb923c")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )

                        Text("AI Basketball Form Analyzer")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                            .tracking(1)
                    }
                }

                Spacer()

                // Career Stats
                CareerStatsCard(profile: appState.playerProfile)
                    .padding(.horizontal, 24)

                Spacer()

                // Action Buttons
                VStack(spacing: 16) {
                    Button(action: { appState.startSession() }) {
                        HStack(spacing: 12) {
                            Image(systemName: "figure.basketball")
                                .font(.title2)
                            Text("Start Shooting Session")
                                .font(.system(size: 18, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color(hex: "#f97316"))
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: Color(hex: "#f97316").opacity(0.4), radius: 12, y: 4)
                    }

                    Button(action: { appState.startWorkout() }) {
                        HStack(spacing: 12) {
                            Image(systemName: "figure.strengthtraining.traditional")
                                .font(.title2)
                            Text("Workout Mode")
                                .font(.system(size: 18, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color.white.opacity(0.08))
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.15), lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 24)

                Spacer().frame(height: 48)
            }
        }
        .onAppear { animateLogo = true }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(appState)
        }
    }
}

struct CareerStatsCard: View {
    let profile: PlayerProfile

    var body: some View {
        VStack(spacing: 16) {
            Text("Career Stats")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.5))
                .tracking(1.5)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 0) {
                StatItem(value: "\(profile.totalSessions)", label: "Sessions")
                Divider().background(Color.white.opacity(0.1)).frame(height: 40)
                StatItem(value: "\(profile.totalShots)", label: "Shots")
                Divider().background(Color.white.opacity(0.1)).frame(height: 40)
                StatItem(value: String(format: "%.0f%%", profile.careerShootingPercentage), label: "FG%")
                Divider().background(Color.white.opacity(0.1)).frame(height: 40)
                StatItem(value: String(format: "%.0f", profile.bestFormScore), label: "Best Form")
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

struct StatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
    }
}

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var name: String = ""
    @State private var hand: ShootingHand = .right

    var body: some View {
        NavigationView {
            ZStack {
                Color(hex: "#0a0a0a").ignoresSafeArea()
                Form {
                    Section("Player") {
                        HStack {
                            Text("Name")
                            Spacer()
                            TextField("Player", text: $name)
                                .multilineTextAlignment(.trailing)
                                .foregroundColor(.white.opacity(0.6))
                        }
                        Picker("Shooting Hand", selection: $hand) {
                            ForEach(ShootingHand.allCases, id: \.self) { h in
                                Text(h.rawValue).tag(h)
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        var p = appState.playerProfile
                        if !name.isEmpty { p.name = name }
                        p.shootingHand = hand
                        appState.playerProfile = p
                        PlayerProfile.save(p)
                        dismiss()
                    }
                    .foregroundColor(Color(hex: "#f97316"))
                }
            }
        }
        .onAppear {
            name = appState.playerProfile.name
            hand = appState.playerProfile.shootingHand
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    HomeView()
        .environmentObject(AppState())
}
