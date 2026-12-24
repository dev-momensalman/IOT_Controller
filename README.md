<div align="center">

# 🏎️ Arduino Bluetooth Car (RC) — IOT Controller

### Low-Latency Bluetooth Control Interface for Arduino, ESP32 & Robotics

[![Get it on Google Play](https://img.shields.io/badge/Google_Play-Download_App-3DDC84?style=for-the-badge&logo=googleplay&logoColor=white&labelColor=0A0A0A)](https://play.google.com/store/apps/details?id=com.rccontroller.rc_controller)
[![Privacy Policy](https://img.shields.io/badge/Privacy_Policy-View_Online-4FC3F7?style=for-the-badge&logo=githubpages&logoColor=white&labelColor=0A0A0A)](https://dev-momensalman.github.io/IOT_Controller/)

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-SDK_^3.9-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=flat-square&logo=android&logoColor=white)](https://developer.android.com)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)
[![Version](https://img.shields.io/badge/Version-1.0.3-blueviolet?style=flat-square)](https://play.google.com/store/apps/details?id=com.rccontroller.rc_controller)

</div>

---

## 🌟 Overview

**Arduino Bluetooth Car (RC)** (`com.rccontroller.rc_controller`) is a production Flutter application live on **Google Play** engineered to control Arduino RC cars, robotics, and DIY IoT projects via **Bluetooth Classic (SPP)**. Built with a focus on three core pillars:

| Pillar | Description |
| :--- | :--- |
| ⚡ **Ultra-Performance** | Zero-latency single-character ASCII command transmission |
| 🛡️ **Hardware Safety** | E-STOP emergency cutoff + Arduino C++ Watchdog auto-brake firmware |
| 🎨 **Premium Dark UX** | OLED-ready dark control interface with Android 15/16 Edge-to-Edge support |

---

## ✨ Key Features

- **🕹️ Responsive D-Pad** — Instantaneous directional control with auto-stop failsafe on touch release
- **🚨 Emergency Stop & Cruise Toggle** — One-tap E-STOP / continuous drive toggle directly in the center control
- **⚙️ 4-Speed PWM Gearbox** — Switchable gear levels calibrated for L298N / L293D motor drivers
- **🚀 Dynamic Speed Trim** — Fine-tune PWM throttle (`+` / `-`) to keep motors balanced
- **📡 Drive Modes** — Quick switching between Manual, Auto-Pilot, and Expert modes
- **💻 Live Serial Terminal** — Monitor real-time bidirectional serial traffic and send custom ASCII commands
- **📖 Built-in Wiring Guide & Arduino Code** — Complete HC-05 / L298N pinout, voltage divider notes, academic references, and one-tap copyable `receiver_sketch.ino` with Watchdog protection
- **🔒 Local-First Privacy** — 100% offline peer-to-peer Bluetooth connection with no login or personal data collection; in-app Privacy Policy link included
- **📊 Analytics & Crash Reporting** — Firebase Analytics & Crashlytics linked directly with Google AdMob for ARPU, retention, and stability tracking (zero D-Pad latency impact)

---

## 🏗️ Architecture

```text
lib/
├── constants/          # Bluetooth ASCII command protocol
├── providers/          # ControllerProvider state management
├── services/           # BluetoothService, AdService & AnalyticsService (Firebase)
├── screens/
│   ├── splash_screen.dart        # Branded launch screen
│   ├── controller_screen.dart    # Main real-time driving cockpit
│   ├── terminal_screen.dart      # Live Bluetooth serial monitor
│   └── instructions_screen.dart  # Wiring, protocol, Arduino sketch, refs & privacy
├── widgets/            # Connection header, D-Pad, speed trim, gear & mode selectors
├── theme/              # Dark OLED Material theme
└── main.dart           # App entry point, Edge-to-Edge & provider setup
```

---

## 📡 Communication Protocol

The app transmits **ASCII-encoded single characters** compatible with **HC-05, HC-06, ESP32, Arduino Uno/Nano/Mega, STM32, and Raspberry Pi Pico**:

| Command | Function | Command | Function |
| :---: | :--- | :---: | :--- |
| `F` | Move Forward | `1` | Gear 1 (PWM 70) |
| `B` | Move Backward | `2` | Gear 2 (PWM 130) |
| `L` | Turn Left | `3` | Gear 3 (PWM 190) |
| `R` | Turn Right | `4` | Gear 4 (PWM 255) |
| `S` | Full Stop (E-STOP) | `+` | Speed Trim Up (+15 PWM) |
| `M` | Manual Mode | `-` | Speed Trim Down (-15 PWM) |
| `A` | Auto-Pilot Mode | `X` | Expert Mode |

---

## 🛠️ Tech Stack

| Technology | Purpose |
| :--- | :--- |
| **Flutter 3.x / Dart `^3.9.2`** | Cross-platform UI & native Android integration |
| **Provider `^6.1.2`** | Reactive state management |
| **bluetooth_classic `^0.0.4`** | Bluetooth Classic SPP communication |
| **google_mobile_ads `^5.2.0`** | Google AdMob monetization (debug-safe / live release) |
| **firebase_core / analytics / crashlytics** | Google Analytics, ARPU attribution & crash diagnostics |
| **url_launcher `^6.3.1`** | In-app Privacy Policy & datasheet reference links |
| **R8 + ProGuard + Edge-to-Edge** | Shrunk release bundle, native debug symbols & Android 15/16 support |

---

## 🚀 Getting Started

```bash
# 1. Clone the repository
git clone https://github.com/dev-momensalman/IOT_Controller.git
cd IOT_Controller

# 2. Install dependencies
flutter pub get

# 3. Verify static analysis & tests
flutter analyze
flutter test

# 4. Run on connected Android device
flutter run
```

---

## 🔗 Links & Policies

- **Google Play Store:** [Arduino Bluetooth Car (RC)](https://play.google.com/store/apps/details?id=com.rccontroller.rc_controller)
- **Privacy Policy (EN / AR):** [dev-momensalman.github.io/IOT_Controller](https://dev-momensalman.github.io/IOT_Controller/)
- **Developer Portfolio:** [www.momen.info](https://www.momen.info/)

---

## 👨‍💻 Developer

<div align="center">

**Momen Salman** — *Flutter & Embedded Systems Developer*

Licensed under the [MIT License](LICENSE).

</div>
