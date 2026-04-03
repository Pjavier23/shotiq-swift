# ShotIQ 🏀🔥

**Native Swift iOS app using ARKit Body Tracking for basketball shot analysis**

![ShotIQ Banner](https://img.shields.io/badge/Platform-iOS%2016%2B-orange) ![Swift](https://img.shields.io/badge/Swift-5.9-orange) ![ARKit](https://img.shields.io/badge/ARKit-Body%20Tracking-blue) ![License](https://img.shields.io/badge/License-MIT-green)

## Features

| Feature | Description |
|---------|-------------|
| 🦴 Full Body Tracking | ARKit Body Tracking — 91 joints at 60fps |
| 🎯 Shot Detection | Auto-detects shooting motion via 5-phase state machine |
| 📊 Form Scoring | Grades elbow angle, release height, follow-through (A+ to F) |
| 🎤 NBA Jam Chants | AVSpeechSynthesizer voices — "He's on fire! Boom Shakalaka!" |
| 💪 Exercise Counters | Push-ups, jumping jacks, run in place via body tracking |
| 🔥 Hot Streak Detector | BOOM SHAKALAKA animation on 3+ consecutive makes |
| 📱 Session Stats | Saved to UserDefaults — career stats on home screen |

## Requirements
- iPhone XS/XR (2018) or later (A12 chip required for body tracking)
- iOS 16.0+
- Xcode 15+

## Quick Start

```bash
git clone https://github.com/Pjavier23/shotiq-swift.git
open shotiq-swift/ShotIQ.xcodeproj
```

→ See [SETUP.md](SETUP.md) for full step-by-step instructions

## Architecture

```
ShotIQ/
├── ARKit/
│   ├── ARBodyTracker.swift      ← ARSession + joint extraction
│   ├── SkeletonRenderer.swift   ← SceneKit real-time skeleton overlay
│   ├── ShotDetector.swift       ← 5-phase shooting motion detection
│   ├── FormScorer.swift         ← Weighted form scoring algorithm
│   └── ExerciseDetector.swift   ← Rep counting for 3 exercises
├── Views/
│   ├── HomeView.swift
│   ├── SessionView.swift        ← Live AR session with HUD
│   ├── WorkoutView.swift
│   └── SummaryView.swift
├── Models/
│   ├── SessionData.swift
│   └── PlayerProfile.swift
└── Utils/
    ├── NBAJamChants.swift
    └── CoachTips.swift
```

## How Shot Detection Works

```
idle → gathering (wrist below hip)
     → rising (wrist above shoulder)
     → release (wrist at peak, elbow >120°)
     → followThrough (wrist drops from peak)
     → shot recorded ✓
```

## Form Scoring

| Component | Weight | Ideal |
|-----------|--------|-------|
| Elbow angle at release | 40% | ~90° |
| Release height | 30% | Above shoulder |
| Follow-through duration | 30% | >0.5 seconds |

---

Built by Pedro Javier · Powered by ARKit + SwiftUI
