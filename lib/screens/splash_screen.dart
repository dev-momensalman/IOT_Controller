import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'onboarding_screen.dart';

/// Cyber-industrial splash screen with animated diagnostics sequence.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _diagController;
  late Animation<double> _logoFade;

  final List<String> _diagLines = [];
  final _allDiagLines = [
    '[ OK ] BLUETOOTH SUBSYSTEM',
    '[ OK ] CONTROLLER LOADED',
    '[ OK ] SYSTEM READY',
  ];

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _logoFade = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _diagController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _runSequence();
  }

  Future<void> _runSequence() async {
    // Phase 1: Logo fade in
    await Future.delayed(const Duration(milliseconds: 200));
    _fadeController.forward();

    // Phase 2: Diagnostic lines appear one by one
    await Future.delayed(const Duration(milliseconds: 600));
    for (final line in _allDiagLines) {
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      setState(() => _diagLines.add(line));
    }
    _diagController.forward();

    // Phase 3: Navigate to onboarding (first run) or main screen
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final done = await OnboardingScreen.isCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      done ? '/controller' : '/onboarding',
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _diagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceDeep,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 3),

            // ── Logo / Title ──
            FadeTransition(
              opacity: _logoFade,
              child: Column(
                children: [
                  // Icon with glow
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfacePanel,
                      border: Border.all(
                        color: AppColors.accentCyan.withOpacity(0.4),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentCyan.withOpacity(0.2),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.gamepad_rounded,
                      color: AppColors.accentCyan,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Title
                  Text(
                    "RC DRIVE",
                    style: AppTypography.heading(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "TELEMETRY CONTROL SYSTEM",
                    style: AppTypography.label(
                      fontSize: 10,
                      color: AppColors.accentCyan.withOpacity(0.7),
                      letterSpacing: 3,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(flex: 2),

            // ── Diagnostic Lines ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _diagLines.map((line) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      line,
                      style: AppTypography.mono(
                        fontSize: 9,
                        color: AppColors.successGreen.withOpacity(0.8),
                        letterSpacing: 0.5,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const Spacer(flex: 1),
          ],
        ),
      ),
    );
  }
}
