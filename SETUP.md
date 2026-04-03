# ShotIQ — Setup Guide for Pedro 🏀🔥

## What Is This?
ShotIQ is a native Swift iOS app that uses **ARKit Body Tracking** to analyze your basketball shooting form in real time. It tracks your skeleton at 60fps and scores your elbow alignment, release height, and follow-through.

## Requirements
- **Mac with Xcode 15+**
- **iPhone with A12 chip or newer** (iPhone XS/XR or later)
- **iOS 16.0+** on your iPhone
- **Apple Developer account** (free is fine for personal use)

---

## Setup Steps

### 1. Get the Code
Open Terminal on your Mac and run:
```bash
git clone https://github.com/Pjavier23/shotiq-swift.git
```

### 2. Open in Xcode
```
1. Open Xcode
2. File → Open
3. Navigate to shotiq-swift/
4. Select ShotIQ.xcodeproj
5. Click Open
```

### 3. Sign In to Apple Account
```
1. Xcode → Settings (⌘,)
2. Click "Accounts" tab
3. Click "+" button
4. Select "Apple ID"
5. Sign in with your Apple ID
```

### 4. Set Signing Team
```
1. In the left sidebar, click "ShotIQ" (the blue project icon)
2. Click the "ShotIQ" target (under TARGETS)
3. Click "Signing & Capabilities" tab
4. Under "Team" → select your Apple ID
5. Bundle Identifier should show: com.pjavier.shotiq
   (Change it to something unique if you get a conflict, e.g. com.pedro.shotiq)
```

### 5. Connect Your iPhone
```
1. Plug your iPhone into your Mac via USB
2. On iPhone: tap "Trust This Computer" → enter your passcode
3. In Xcode top bar: click the device dropdown (where it says "Any iOS Device")
4. Select your iPhone from the list
```

### 6. Build & Run
```
Press the ▶️ Play button (or ⌘R)
Xcode will compile and install the app on your iPhone.
```

### 7. Trust the App (First Time Only)
```
If you see "Untrusted Developer" on your iPhone:
1. Settings → General → VPN & Device Management
2. Find your Apple ID under "Developer App"
3. Tap it → Tap "Trust [your email]"
4. Launch ShotIQ again
```

---

## How to Use ShotIQ

### Shooting Mode
1. Tap **"Start Shooting Session"** on the home screen
2. Point the camera at yourself — step back so your full body is visible
3. When you see the orange skeleton overlay, you're tracked!
4. **Shoot the ball** — ShotIQ auto-detects your shooting motion
5. A form score popup appears after each shot (grade A+ to F)
6. Tap **Make** or **Miss** to record the result manually
7. Hit the stop button when done — summary screen shows your stats

### Workout Mode
1. Tap **"Workout Mode"** on the home screen
2. Select which exercise to focus on (Push-Ups, Jacks, Run)
3. The camera tracks your movements and auto-counts reps
4. **Push-Ups**: Get into push-up position facing the camera
5. **Jumping Jacks**: Stand facing camera, do jumping jacks
6. **Run in Place**: Raise your knees high while running in place

### Tips
- 📏 Stand **6-10 feet** from the camera for best full-body tracking
- 💡 Good lighting helps ARKit track you better
- 🔵 Watch the phase indicator (Idle → Gathering → Rising → Release → Follow-Through)
- 🔥 Get 3 makes in a row for BOOM SHAKALAKA!

---

## Features
- ✅ Real-time 91-joint skeleton overlay (orange bones)
- ✅ Auto shot detection (5-phase state machine)
- ✅ Form scoring: Elbow angle, release height, follow-through
- ✅ NBA Jam voice chants (He's on fire! Boom Shakalaka!)
- ✅ Exercise counters: push-ups, jumping jacks, run in place
- ✅ Make/Miss popup with grade card after every shot
- ✅ Hot streak detection with BOOM SHAKALAKA animation
- ✅ Session stats saved to device (UserDefaults)
- ✅ Career stats on home screen

---

## Troubleshooting

**"ARBodyTrackingConfiguration not supported"**
→ You need iPhone XS/XR (2018) or newer with iOS 16+

**Skeleton not appearing**
→ Make sure your full body is visible. Step back 6-10 feet from the camera.

**App crashes on launch**
→ Make sure you set the Team in Signing & Capabilities before building.

**"Untrusted Developer" error**
→ Follow Step 7 above to trust the app on your device.

---

## Architecture Notes (for Pedro)

```
ShotIQ/
├── ARKit/
│   ├── ARBodyTracker.swift      ← ARSession, joint extraction
│   ├── SkeletonRenderer.swift   ← SceneKit 3D skeleton drawing
│   ├── ShotDetector.swift       ← 5-phase shooting state machine
│   ├── FormScorer.swift         ← Elbow/height/follow-through scoring
│   └── ExerciseDetector.swift   ← Push-up/jack/run detection
├── Views/
│   ├── HomeView.swift           ← Career stats, mode selection
│   ├── SessionView.swift        ← Live AR + HUD + shot detection
│   ├── WorkoutView.swift        ← Exercise tracking view
│   └── SummaryView.swift        ← Post-session breakdown + coach tips
├── Models/
│   ├── SessionData.swift        ← Shot records, UserDefaults persistence
│   └── PlayerProfile.swift     ← Career stats, shooting hand preference
└── Utils/
    ├── NBAJamChants.swift       ← AVSpeechSynthesizer voice chants
    └── CoachTips.swift          ← Post-session coaching advice
```

Built with love for Pedro 🏀 — BOOM SHAKALAKA!
