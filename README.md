# FOCUS

An iOS Pomodoro timer app built with SwiftUI.

## Features

- **Focus & Break Timer** — Configurable focus, break, and long break durations
- **Sensor Mode** — Automatically starts the timer when you place your phone face down
- **Alarm** — Choose from 21 system sounds with a preview button
- **Vibration** — Four intensity levels: Off / Light / Strong / Max
- **Session Tracking** — Tracks completed sets and sensor-paused time per day
- **Landscape Support** — Adapts layout for both portrait and landscape orientations
- **Persistent Settings** — All preferences are saved across app launches

## Settings

| Setting | Default | Range |
|---|---|---|
| Focus | 25 min | 1–60 min |
| Break | 5 min | 1–30 min |
| Long Break | 20 min | 10–30 min |
| Long Break Every | 4 sets | 2–8 sets |
| Target Sets | 4 sets | 1–10 sets |

## Requirements

- iOS 17+
- Xcode 15+

## Project Structure

```
PomodoroTimer/
├── ContentView.swift         # Main UI + Settings sheet
├── FocusTimerViewModel.swift # Timer logic & state
├── MotionManager.swift       # Face-down detection via CoreMotion
├── SoundManager.swift        # Haptics, alarm sounds, vibration levels
├── SessionHistoryStore.swift # Daily set completion persistence
└── TimerFormatting.swift     # Time formatting helpers
```
