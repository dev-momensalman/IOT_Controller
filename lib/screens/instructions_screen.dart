import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/bt_commands.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';

const String _privacyPolicyUrl = 'https://dev-momensalman.github.io/IOT_Controller/';
const String _developerEmail = 'momensalman.dev@gmail.com';

Future<void> _openExternalUrl(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open link: $url',
            style: GoogleFonts.robotoMono(color: Colors.white, fontSize: 11),
          ),
          backgroundColor: const Color(0xFF141414),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open link: $url',
            style: GoogleFonts.robotoMono(color: Colors.white, fontSize: 11),
          ),
          backgroundColor: const Color(0xFF141414),
        ),
      );
    }
  }
}

class InstructionsScreen extends StatefulWidget {
  const InstructionsScreen({super.key});

  @override
  State<InstructionsScreen> createState() => _InstructionsScreenState();

  static const String arduinoCode = r'''/*
  Embedded System 2026 — RC Controller Receiver Code
  Hardware: Arduino Uno/Nano, HC-05 Bluetooth Module, L298N Motor Driver
  
  Connections:
  - HC-05 Bluetooth Module:
    TX -> Arduino RX (Pin 2 via SoftwareSerial)
    RX -> Arduino TX (Pin 3 via SoftwareSerial)
//   WARNING: Use a 1kΩ/2kΩ voltage divider on Arduino TX -> HC-05 RX
//            (HC-05 is 3.3V logic, Arduino outputs 5V)
  - L298N Motor Driver:
    ENA (PWM) -> Pin 5  (Left Motors Speed)
//   NOTE: Remove the ENA and ENB jumper caps on the L298N board
//         before connecting PWM pins
    IN1       -> Pin 7  (Left Motors Forward)
    IN2       -> Pin 8  (Left Motors Backward)
    IN3       -> Pin 9  (Right Motors Forward)
    IN4       -> Pin 10 (Right Motors Backward)
    ENB (PWM) -> Pin 6  (Right Motors Speed)
*/

#include <SoftwareSerial.h>

// Bluetooth Module Pins (Rx, Tx)
SoftwareSerial btSerial(2, 3); 

// Motor A (Left side) Pins
const int pinENA = 5;
const int pinIN1 = 7;
const int pinIN2 = 8;

// Motor B (Right side) Pins
const int pinENB = 6;
const int pinIN3 = 9;
const int pinIN4 = 10;

// Speed Control Variables
int currentSpeed = 70;  // Initial speed (0-255)
const int speedStep = 15; // Speed tuning step (+ / -)
const int minSpeed = 50;  // Minimum functional speed
const int maxSpeed = 255; // Maximum speed

unsigned long lastCmdTime = 0;
const unsigned long WATCHDOG_TIMEOUT = 1000;

void setup() {
  Serial.begin(9600);
  btSerial.begin(9600);

  // Configure Motor Control Pins
  pinMode(pinENA, OUTPUT);
  pinMode(pinENB, OUTPUT);
  pinMode(pinIN1, OUTPUT);
  pinMode(pinIN2, OUTPUT);
  pinMode(pinIN3, OUTPUT);
  pinMode(pinIN4, OUTPUT);

  // Start with motors stopped
  stopCar();
}

void loop() {
  if (btSerial.available() > 0) {
    char cmd = btSerial.read();
    lastCmdTime = millis();
    handleCommand(cmd);
  }
  // Safety watchdog: stop if no command received for 1 second
  if (millis() - lastCmdTime > WATCHDOG_TIMEOUT) {
    stopCar();
  }
}

void handleCommand(char cmd) {
  switch (cmd) {
    case 'F': moveForward(); break;
    case 'B': moveBackward(); break;
    case 'L': turnLeft(); break;
    case 'R': turnRight(); break;
    case 'S': stopCar(); break;
    case '1': currentSpeed = 70; updateSpeed(); break;
    case '2': currentSpeed = 130; updateSpeed(); break;
    case '3': currentSpeed = 190; updateSpeed(); break;
    case '4': currentSpeed = 255; updateSpeed(); break;
    case '+': currentSpeed = constrain(currentSpeed + speedStep, minSpeed, maxSpeed); updateSpeed(); break;
    case '-': currentSpeed = constrain(currentSpeed - speedStep, minSpeed, maxSpeed); updateSpeed(); break;
    case 'M': Serial.println("Mode: MANUAL"); break;
    case 'A': Serial.println("Mode: AUTO-PILOT"); break;
    case 'X': Serial.println("Mode: EXPERT"); break;
    default: break;
  }
}

void updateSpeed() {
  analogWrite(pinENA, currentSpeed);
  analogWrite(pinENB, currentSpeed);
}

void moveForward() {
  updateSpeed();
  digitalWrite(pinIN1, HIGH);
  digitalWrite(pinIN2, LOW);
  digitalWrite(pinIN3, HIGH);
  digitalWrite(pinIN4, LOW);
}

void moveBackward() {
  updateSpeed();
  digitalWrite(pinIN1, LOW);
  digitalWrite(pinIN2, HIGH);
  digitalWrite(pinIN3, LOW);
  digitalWrite(pinIN4, HIGH);
}

void turnLeft() {
  updateSpeed();
  digitalWrite(pinIN1, LOW);
  digitalWrite(pinIN2, HIGH);
  digitalWrite(pinIN3, HIGH);
  digitalWrite(pinIN4, LOW);
}

void turnRight() {
  updateSpeed();
  digitalWrite(pinIN1, HIGH);
  digitalWrite(pinIN2, LOW);
  digitalWrite(pinIN3, LOW);
  digitalWrite(pinIN4, HIGH);
}

void stopCar() {
  digitalWrite(pinIN1, LOW);
  digitalWrite(pinIN2, LOW);
  digitalWrite(pinIN3, LOW);
  digitalWrite(pinIN4, LOW);
}''';
}

class _InstructionsScreenState extends State<InstructionsScreen> {
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  void _loadBanner() {
    _bannerAd = AdService.createBannerAd(
      onAdLoaded: () {
        if (mounted) {
          setState(() => _isBannerLoaded = true);
        }
      },
      onAdFailed: (error) {
        if (mounted) {
          setState(() => _isBannerLoaded = false);
        }
      },
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  void _copyToClipboard(BuildContext context) {
    AnalyticsService.logArduinoCodeCopied();
    Clipboard.setData(const ClipboardData(text: InstructionsScreen.arduinoCode)).then((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFF4FC3F7),
              ),
              const SizedBox(width: 12),
              Text(
                "Arduino code copied to clipboard!",
                style: GoogleFonts.robotoMono(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF141414),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: const Color(0xFF4FC3F7).withOpacity(0.2)),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141414),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white70,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "INSTRUCTIONS & PROTOCOL",
          style: GoogleFonts.robotoMono(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF4FC3F7),
            letterSpacing: 2.0,
          ),
        ),
        shape: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
      ),
      bottomNavigationBar: _isBannerLoaded && _bannerAd != null
          ? Container(
              color: const Color(0xFF08090C),
              height: _bannerAd!.size.height.toDouble(),
              width: _bannerAd!.size.width.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Setup Guides Section ──
              _buildSectionHeader("1. HARDWARE & BLUETOOTH SETUP"),
              const SizedBox(height: 12),
              const _SetupGuideCard(),
              const SizedBox(height: 28),

              // ── Command Protocol Section ──
              _buildSectionHeader("2. DATA TRANSMISSION PROTOCOL"),
              const SizedBox(height: 12),
              const _ProtocolTable(),
              const SizedBox(height: 28),

              // ── Arduino Source Code Section ──
              _buildSectionHeader("3. RECEIVER ARDUINO SKETCH"),
              const SizedBox(height: 12),
              _ArduinoCodeBlock(onCopyPressed: () => _copyToClipboard(context)),
              const SizedBox(height: 28),

              // ── Academic & Datasheet References Section ──
              _buildSectionHeader("4. ACADEMIC & TECHNICAL REFERENCES"),
              const SizedBox(height: 12),
              const _AcademicReferencesCard(),
              const SizedBox(height: 28),

              // ── Privacy & Legal Section ──
              _buildSectionHeader("5. PRIVACY & LEGAL"),
              const SizedBox(height: 12),
              const _PrivacyLegalCard(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.robotoMono(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.white54,
        letterSpacing: 1.5,
      ),
    );
  }
}

// ─── Setup Guide Card ────────────────────────────────────────────────────────
class _SetupGuideCard extends StatelessWidget {
  const _SetupGuideCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            Icons.bluetooth_rounded,
            "Bluetooth Pairing (HC-05)",
          ),
          const SizedBox(height: 8),
          _buildStepBody(
            "1. Open your phone's system Bluetooth settings.\n"
            "2. Search for the module (usually named 'HC-05' or 'HC-06').\n"
            "3. Pair using the PIN '1234' or '0000'.\n"
            "4. Return to this app, tap 'TAP TO CONNECT' at the top bar, and select the device.",
          ),
          const SizedBox(height: 20),
          _buildStepHeader(
            Icons.settings_input_component_rounded,
            "L298N & HC-05 Wiring Matrix",
          ),
          const SizedBox(height: 8),
          _buildStepBody(
            "• HC-05 TX  ->  Arduino RX (Digital Pin 2)\n"
            "• HC-05 RX  ->  Arduino TX (Digital Pin 3)\n"
            "  ⚡ IMPORTANT: Use a 1kΩ/2kΩ voltage divider on Arduino TX (Pin 3) → HC-05 RX (3.3V logic)\n"
            "• L298N ENA (PWM) ->  Pin 5 (Left Speed)\n"
            "• L298N ENB (PWM) ->  Pin 6 (Right Speed)\n"
            "  ⚡ IMPORTANT: Remove the ENA and ENB jumper caps on L298N board before connecting PWM pins\n"
            "• L298N IN1, IN2   ->  Pins 7, 8 (Left Direction)\n"
            "• L298N IN3, IN4   ->  Pins 9, 10 (Right Direction)\n"
            "• Power & Grounding:\n"
            "  ⚡ Connect separate battery pack (7.4V–12V) to L298N 12V terminal (do NOT power motors from Arduino 5V pin).\n"
            "  ⚡ Common Ground: Connect Arduino GND, L298N GND, and battery GND together.",
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF4FC3F7), size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.robotoMono(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepBody(String body) {
    return Padding(
      padding: const EdgeInsets.only(left: 28),
      child: Text(
        body,
        style: GoogleFonts.robotoMono(
          color: Colors.white60,
          fontSize: 11,
          height: 1.6,
        ),
      ),
    );
  }
}

// ─── Protocol Table / List ───────────────────────────────────────────────────
class _ProtocolTable extends StatelessWidget {
  const _ProtocolTable();

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> protocolItems = [
      {"cmd": BtCommands.forward, "action": "Move Forward"},
      {"cmd": BtCommands.backward, "action": "Move Backward"},
      {"cmd": BtCommands.left, "action": "Turn Left"},
      {"cmd": BtCommands.right, "action": "Turn Right"},
      {"cmd": BtCommands.stop, "action": "Full Stop"},
      {"cmd": BtCommands.gear1, "action": "Low Speed (Gear 1)"},
      {"cmd": BtCommands.gear2, "action": "Medium-Low Speed (Gear 2)"},
      {"cmd": BtCommands.gear3, "action": "Medium-High Speed (Gear 3)"},
      {"cmd": BtCommands.gear4, "action": "Maximum Speed (Gear 4)"},
      {"cmd": BtCommands.speedUp, "action": "Tune Speed Up (+15 PWM)"},
      {"cmd": BtCommands.speedDown, "action": "Tune Speed Down (-15 PWM)"},
      {"cmd": BtCommands.mode1Manual, "action": "Switch to Manual Control"},
      {"cmd": BtCommands.mode2, "action": "Switch to Auto-Pilot Mode"},
      {"cmd": BtCommands.mode3, "action": "Switch to Expert Mode"},
    ];

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Header Row
            Container(
              color: Colors.white.withOpacity(0.03),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      "CHAR",
                      style: GoogleFonts.robotoMono(
                        color: const Color(0xFF4FC3F7),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: Text(
                      "MAPPED ACTION",
                      style: GoogleFonts.robotoMono(
                        color: const Color(0xFF4FC3F7),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Data Rows
            ...List.generate(protocolItems.length, (index) {
              final item = protocolItems[index];
              final isLast = index == protocolItems.length - 1;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  border: isLast
                      ? null
                      : Border(
                          bottom: BorderSide(
                            color: Colors.white.withOpacity(0.03),
                          ),
                        ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4FC3F7).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: const Color(0xFF4FC3F7).withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            "'${item["cmd"]}'",
                            style: GoogleFonts.robotoMono(
                              color: const Color(0xFF4FC3F7),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Text(
                        item["action"]!,
                        style: GoogleFonts.robotoMono(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ─── Arduino Code Block Widget ──────────────────────────────────────────────
class _ArduinoCodeBlock extends StatelessWidget {
  final VoidCallback onCopyPressed;
  const _ArduinoCodeBlock({required this.onCopyPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Code block top toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.white.withOpacity(0.04)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.amberAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.greenAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          "receiver_sketch.ino",
                          style: GoogleFonts.robotoMono(
                            color: Colors.white38,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onCopyPressed,
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: Color(0xFF4FC3F7),
                  ),
                  label: Text(
                    "COPY CODE",
                    style: GoogleFonts.robotoMono(
                      color: const Color(0xFF4FC3F7),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    backgroundColor: const Color(0xFF4FC3F7).withOpacity(0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: BorderSide(
                        color: const Color(0xFF4FC3F7).withOpacity(0.2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Scrollable code content
          Container(
            height: 360,
            padding: const EdgeInsets.all(16),
            child: Scrollbar(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SelectionArea(
                    child: Text(
                      InstructionsScreen.arduinoCode,
                      style: GoogleFonts.robotoMono(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Academic & Technical References Widget ────────────────────────────────
class _AcademicReferencesCard extends StatelessWidget {
  const _AcademicReferencesCard();

  static const List<Map<String, String>> _references = [
    {
      "title": "STMicroelectronics L298 Dual Full-Bridge Driver Datasheet",
      "author": "STMicroelectronics (DocID DS0218 Rev 5)",
      "desc": "Official hardware specifications for H-Bridge electrical parameters, thermal considerations, and input logic thresholds.",
      "url": "https://www.st.com/en/motor-drivers/l298.html",
      "tag": "Official Datasheet",
    },
    {
      "title": "HC-05 Bluetooth Serial Port Protocol (SPP) Technical Specification",
      "author": "Itead Studio / Cambridge Silicon Radio (BC417)",
      "desc": "Reference manual for AT command sets, 3.3V UART electrical levels, RFCOMM channel mapping, and 9600-38400 baud rates.",
      "url": "https://components101.com/wireless/hc-05-bluetooth-module",
      "tag": "Technical Specification",
    },
    {
      "title": "Arduino-Based Bluetooth Controlled Vehicle Architecture",
      "author": "ResearchGate Applied Engineering Robotics (2020-2024)",
      "desc": "Academic paper documenting microcontroller wireless integration, L298N PWM switching frequency, and safety watchdog implementations.",
      "url": "https://www.researchgate.net/publication/342115682_Arduino_Based_Bluetooth_Controlled_Car",
      "tag": "Academic Paper",
    },
    {
      "title": "Bluetooth SIG Serial Port Profile (SPP) v1.2 Standard",
      "author": "Bluetooth Special Interest Group (SIG)",
      "desc": "Defines the 0x1101 SPP UUID specification for RS-232 serial cable emulation over RFCOMM transport layers.",
      "url": "https://www.bluetooth.com/specifications/specs/",
      "tag": "Standard Specification",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: List.generate(_references.length, (index) {
          final item = _references[index];
          final isLast = index == _references.length - 1;

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : Border(
                      bottom: BorderSide(
                        color: Colors.white.withOpacity(0.04),
                      ),
                    ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E5FF).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: const Color(0xFF00E5FF).withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        item["tag"]!,
                        style: GoogleFonts.robotoMono(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF00E5FF),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item["title"]!,
                        style: GoogleFonts.robotoMono(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  "Source: ${item["author"]}",
                  style: GoogleFonts.robotoMono(
                    fontSize: 10,
                    color: const Color(0xFFFFB300),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item["desc"]!,
                  style: GoogleFonts.robotoMono(
                    fontSize: 11,
                    color: Colors.white60,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => _openExternalUrl(context, item["url"]!),
                  borderRadius: BorderRadius.circular(4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 12,
                        color: Color(0xFF00E5FF),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          item["url"]!,
                          style: GoogleFonts.robotoMono(
                            fontSize: 10,
                            color: const Color(0xFF00E5FF),
                            decoration: TextDecoration.underline,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// ─── Privacy & Legal Card ────────────────────────────────────────────────────
class _PrivacyLegalCard extends StatelessWidget {
  const _PrivacyLegalCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.privacy_tip_outlined,
                color: Color(0xFF4FC3F7),
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Privacy Policy / سياسة الخصوصية",
                  style: GoogleFonts.robotoMono(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Arduino Bluetooth Car (RC) runs Bluetooth communication locally between your phone and hardware. Review our full bilingual Privacy Policy and permissions disclosure online.",
            style: GoogleFonts.robotoMono(
              color: Colors.white60,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                AnalyticsService.logPrivacyPolicyOpened();
                _openExternalUrl(context, _privacyPolicyUrl);
              },
              icon: const Icon(
                Icons.open_in_new_rounded,
                size: 16,
                color: Color(0xFF4FC3F7),
              ),
              label: Text(
                "OPEN PRIVACY POLICY",
                style: GoogleFonts.robotoMono(
                  color: const Color(0xFF4FC3F7),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                backgroundColor: const Color(0xFF4FC3F7).withOpacity(0.08),
                side: BorderSide(
                  color: const Color(0xFF4FC3F7).withOpacity(0.35),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Divider(color: Colors.white.withOpacity(0.06), height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Version: v1.0.3",
                style: GoogleFonts.robotoMono(
                  color: Colors.white38,
                  fontSize: 10,
                ),
              ),
              Flexible(
                child: Text(
                  _developerEmail,
                  style: GoogleFonts.robotoMono(
                    color: Colors.white54,
                    fontSize: 10,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

