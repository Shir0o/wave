# Wave - Hydration Tracker

**Wave** is an immersive water tracking application built with Flutter. It utilizes a custom offline natural-language parser to easily log drinks by description (e.g. *"two glasses of water and a cold brew"*), supports dual-layer custom fluid wave animations, and includes a Health Connect connection panel.

Developed for **iOS** and **Android**.

## ✨ Features

- 🎯 **Milestone Logging**: Split your daily goal into 2–4 equal checkpoints (e.g. 4 × 32 oz) and tap once per checkpoint instead of logging every sip. Targets spread between your wake and sleep times; undo the last tap; an every-drink mode is still available. See [docs/DESIGN.md](docs/DESIGN.md).
- 🌊 **Immersive Wave Animation**: Dynamic dual-wave rendering reflecting your current progress, with custom rising and fading bubble animations.
- 🤖 **Log an Exact Amount**: An offline regex-based natural language drink parser for off-plan drinks (ml, l, oz, cups) with custom hydration coefficients; exact logs count toward your next checkpoint.
- 🔔 **Checkpoint Targets**: Wake/sleep times and a "spread across my day" option set when each checkpoint is due, shown on Today (system notifications are not sent in this version).
- 📊 **Trends Dashboard**: Streak, weekly checkpoints hit, daily average, best day, your usual time for each checkpoint, and a hydration insight.
- ❤️ **Health Connect Panel**: Opt-in sync (each milestone saves as one water entry), permission controls, and data export/delete.

---

## 🛠️ Technology Stack

- **Framework**: Flutter (iOS & Android)
- **Language**: Dart
- **Design System**: Material 3 styled with custom Fredoka rounded typography
- **State Management**: `Provider` (lightweight ChangeNotifier model)
- **Local Persistence**: `shared_preferences`

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (stable channel)
- Dart SDK
- Xcode (for iOS development)
- Android Studio & SDK (for Android development)

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/Shir0o/wave.git
   cd wave
   ```

2. Retrieve dependencies:
   ```bash
   flutter pub get
   ```

3. Run the test suite:
   ```bash
   flutter test
   ```

4. Build and run on a emulator/device:
   ```bash
   # Run on default connected device
   flutter run
   ```

---

## 📂 Codebase Structure

```
lib/
├── main.dart                 # App wrapper, theme bindings, navigation shell
├── models/
│   └── drink_entry.dart      # Hydration log data model (with JSON serialization)
├── screens/
│   ├── home_screen.dart      # Main hub with wave container and today's log list
│   ├── onboarding_screen.dart# Initial goal adjustments and sync settings
│   ├── reminders_screen.dart # Active hours and saved reminder schedule
│   ├── smart_log_screen.dart # Natural language log input and parser results
│   ├── sync_screen.dart      # Health Connect and fit sync configurations
│   └── trends_screen.dart    # Weekly bar chart and streak milestones
├── state/
│   └── app_state.dart        # Global ChangeNotifier handling state logic & storage
├── theme/
│   └── app_theme.dart        # Custom color tokens for dark/light modes
├── utils/
│   ├── hydration_parser.dart # Natural-language parser port
│   └── icon_helper.dart      # String-to-IconData mappings
└── widgets/
    └── wave_painter.dart     # Sine-wave custom painter and bubble animation
```

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
