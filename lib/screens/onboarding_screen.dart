import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';

/// Animated 4-step Onboarding flow for RC Drive (Arduino Bluetooth Car).
/// Matches the cyber-industrial dark telemetry cockpit aesthetic.
class OnboardingScreen extends StatefulWidget {
  /// When true, completing or skipping pops back instead of replacing to `/controller`.
  final bool isReplay;

  const OnboardingScreen({super.key, this.isReplay = false});

  static const String _prefKey = 'onboarding_completed_v1';

  static Future<bool> isCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_prefKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, true);
    } catch (_) {}
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  static const int _totalPages = 4;

  final PageController _pageController = PageController();
  late final AnimationController _ambientController;
  late final AnimationController _floatController;
  late final AnimationController _pulseController;

  Timer? _demoTimer;
  int _currentPage = 0;
  int _demoGear = 1; // cycles 1..4 on slide 2
  int _demoMode = 0; // cycles 0..2 on slide 2

  bool _isArabic = false;
  bool _localeInitialized = false;

  bool _btBusy = false;
  bool _btGranted = false;
  bool _btDenied = false;

  @override
  void initState() {
    super.initState();

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _demoTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!mounted) return;
      setState(() {
        _demoGear = (_demoGear % 4) + 1;
        if (_demoGear == 1) {
          _demoMode = (_demoMode + 1) % 3;
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_localeInitialized) {
      _localeInitialized = true;
      final lang = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      _isArabic = lang.toLowerCase().startsWith('ar');
    }
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _pageController.dispose();
    _ambientController.dispose();
    _floatController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    if (widget.isReplay) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await OnboardingScreen.markCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/controller');
  }

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  void _prevPage() {
    HapticFeedback.lightImpact();
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _requestBluetooth() async {
    if (_btBusy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _btBusy = true;
      _btDenied = false;
    });
    bool granted = false;
    try {
      final bt = context.read<BluetoothService>();
      granted = await bt.requestPermissions();
    } catch (_) {
      granted = false;
    }
    if (!mounted) return;
    setState(() {
      _btBusy = false;
      _btGranted = granted;
      _btDenied = !granted;
    });
  }

  // ─── Typography helpers (clean Arabic Cairo + Space Grotesk EN) ────────────
  TextStyle _titleStyle({
    double size = 25,
    Color color = AppColors.textPrimary,
  }) {
    if (_isArabic) {
      return GoogleFonts.cairo(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.25,
      );
    }
    return AppTypography.heading(
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: color,
      letterSpacing: -0.3,
    ).copyWith(height: 1.18);
  }

  TextStyle _bodyStyle({
    double size = 14,
    Color color = AppColors.textSecondary,
    FontWeight weight = FontWeight.w400,
  }) {
    if (_isArabic) {
      return GoogleFonts.cairo(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.6,
      );
    }
    return AppTypography.body(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.55,
    );
  }

  TextStyle _uiStyle({
    double size = 13,
    Color color = AppColors.textPrimary,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 0.4,
  }) {
    if (_isArabic) {
      return GoogleFonts.cairo(
        fontSize: size,
        fontWeight: weight,
        color: color,
      );
    }
    return AppTypography.heading(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  String _t(String en, String ar) => _isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.surfaceDeep,
        body: Stack(
          children: [
            // ── Animated PCB / Telemetry Grid Background ──
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (_, __) => CustomPaint(
                  painter: _TelemetryGridPainter(
                    phase: _ambientController.value,
                  ),
                ),
              ),
            ),

            // ── Soft Cyan & Amber Ambient Glows ──
            Positioned(
              top: -110,
              left: _isArabic ? null : -90,
              right: _isArabic ? -90 : null,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accentCyan.withOpacity(0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -120,
              right: _isArabic ? null : -80,
              left: _isArabic ? -80 : null,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.gearAmber.withOpacity(0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // ── Foreground Content ──
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      children: [
                        _buildHeroSlide(),
                        _buildCockpitSlide(),
                        _buildPermissionSlide(),
                        _buildQuickLaunchSlide(),
                      ],
                    ),
                  ),
                  _buildBottomBar(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Top Bar: Language Toggle + Skip ───────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          // EN | عربي pill toggle
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.surfacePanel.withOpacity(0.9),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _langChip('EN', active: !_isArabic, onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isArabic = false);
                }),
                _langChip('عربي', active: _isArabic, onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isArabic = true);
                }),
              ],
            ),
          ),
          const Spacer(),
          if (_currentPage < _totalPages - 1)
            TextButton(
              onPressed: _finish,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textMuted,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              child: Text(
                _t('Skip', 'تخطي'),
                style: _uiStyle(
                  size: 13,
                  weight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            const SizedBox(height: 36),
        ],
      ),
    );
  }

  Widget _langChip(String label, {required bool active, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.accentCyan.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: active ? AppColors.accentCyan.withOpacity(0.55) : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: label == 'عربي'
              ? GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.accentCyan : AppColors.textMuted,
                )
              : AppTypography.mono(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.accentCyan : AppColors.textMuted,
                ),
        ),
      ),
    );
  }

  // ─── Slide 1: Embedded RC Car Hero ─────────────────────────────────────────
  Widget _buildHeroSlide() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ringSize = (constraints.maxWidth * 0.78).clamp(220.0, 310.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // System tag
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.accentCyan.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.accentCyan.withOpacity(0.28)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accentCyan,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _t('EMBEDDED RC CONTROLLER', 'متحكّم سيارات أردوينو الذكي'),
                        style: _uiStyle(
                          size: 10.5,
                          color: AppColors.accentCyan,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Rotating Radar Ring + Floating 3D Embedded Car
                SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft radial halo behind car
                      Container(
                        width: ringSize * 0.86,
                        height: ringSize * 0.86,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.accentCyan.withOpacity(0.20),
                              AppColors.accentCyan.withOpacity(0.04),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.55, 1.0],
                          ),
                        ),
                      ),

                      // Rotating dashed telemetry ring
                      AnimatedBuilder(
                        animation: _ambientController,
                        builder: (_, __) => CustomPaint(
                          size: Size(ringSize, ringSize),
                          painter: _RadarRingPainter(
                            rotation: _ambientController.value * 2 * math.pi,
                          ),
                        ),
                      ),

                      // Floating embedded RC car illustration
                      AnimatedBuilder(
                        animation: _floatController,
                        builder: (_, child) {
                          final dy = math.sin(_floatController.value * math.pi) * -7.0;
                          return Transform.translate(
                            offset: Offset(0, dy),
                            child: child,
                          );
                        },
                        child: SizedBox(
                          width: ringSize * 0.84,
                          height: ringSize * 0.84,
                          child: ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (rect) => const RadialGradient(
                              colors: [
                                Colors.white,
                                Colors.white,
                                Colors.transparent,
                              ],
                              stops: [0.0, 0.78, 1.0],
                            ).createShader(rect),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/onboarding/rc_car_embedded.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.directions_car_filled_rounded,
                                  size: 96,
                                  color: AppColors.accentCyan,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Hardware Telemetry Badges
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _hardwareBadge('Arduino', Icons.memory_rounded, AppColors.accentCyan),
                      _hardwareBadge('HC-05', Icons.bluetooth_rounded, const Color(0xFF4FC3F7)),
                      _hardwareBadge('L298N', Icons.developer_board_rounded, AppColors.gearAmber),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  _t('Control Your Arduino RC Car', 'تحكّم بسيارتك الذكية بسهولة'),
                  textAlign: TextAlign.center,
                  style: _titleStyle(size: 26),
                ),
                const SizedBox(height: 12),
                Text(
                  _t(
                    'Turn your phone into a sleek wireless cockpit for your DIY Bluetooth car — fast response, clean wiring guide, and ready Arduino code included.',
                    'حوّل هاتفك إلى لوحة قيادة لاسلكية متكاملة لسيارتك المصنوعة بالأردوينو — استجابة فورية مع مخطط التوصيل والكود الجاهز.',
                  ),
                  textAlign: TextAlign.center,
                  style: _bodyStyle(size: 14),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _hardwareBadge(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfacePanel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.mono(
              fontSize: 10.5,
              color: AppColors.textPrimary,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Slide 2: Animated Cockpit & 4 Gears ───────────────────────────────────
  Widget _buildCockpitSlide() {
    const modeLabels = ['MANUAL', 'AUTO', 'EXPERT'];
    const speeds = [45, 65, 85, 100];
    final speedPercent = speeds[_demoGear - 1];

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Interactive Cockpit Telemetry Preview Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfacePanel,
                  borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                  border: Border.all(color: AppColors.accentCyan.withOpacity(0.26)),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentCyan.withOpacity(0.08),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header readout
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.successGreen,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'LIVE TELEMETRY PREVIEW',
                            style: AppTypography.mono(
                              fontSize: 10,
                              color: AppColors.textMuted,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const Spacer(),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: Text(
                              '$speedPercent%',
                              key: ValueKey(speedPercent),
                              style: AppTypography.mono(
                                fontSize: 18,
                                color: AppColors.accentCyan,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Speed Trim Bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          height: 10,
                          color: AppColors.surfaceControl,
                          alignment: Alignment.centerLeft,
                          child: AnimatedFractionallySizedBox(
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutCubic,
                            widthFactor: speedPercent / 100.0,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.accentCyanDim,
                                    AppColors.accentCyan,
                                    AppColors.gearAmber,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 4-Gear Selector
                      Text(
                        'GEAR SELECTOR',
                        style: AppTypography.label(fontSize: 9.5, letterSpacing: 1.4),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: List.generate(4, (i) {
                          final gear = i + 1;
                          final active = gear == _demoGear;
                          return Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              margin: EdgeInsets.only(right: i < 3 ? 8 : 0),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.gearAmber.withOpacity(0.18)
                                    : AppColors.surfaceControl,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: active
                                      ? AppColors.gearAmber
                                      : AppColors.borderSubtle,
                                  width: active ? 1.5 : 1,
                                ),
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color: AppColors.gearAmber.withOpacity(0.25),
                                          blurRadius: 12,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'G$gear',
                                  style: AppTypography.mono(
                                    fontSize: 14,
                                    color: active
                                        ? AppColors.gearAmber
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 18),

                      // 3 Driving Modes
                      Text(
                        'DRIVE MODE',
                        style: AppTypography.label(fontSize: 9.5, letterSpacing: 1.4),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: List.generate(3, (i) {
                          final active = i == _demoMode;
                          return Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.accentCyan.withOpacity(0.16)
                                    : AppColors.surfaceControl,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: active
                                      ? AppColors.accentCyan
                                      : AppColors.borderSubtle,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  modeLabels[i],
                                  style: AppTypography.mono(
                                    fontSize: 10.5,
                                    color: active
                                        ? AppColors.accentCyan
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 28),

              Text(
                _t('4 Gears & Smart Driving Modes', '4 سرعات وأوضاع قيادة ذكية'),
                textAlign: TextAlign.center,
                style: _titleStyle(size: 25),
              ),
              const SizedBox(height: 12),
              Text(
                _t(
                  'Shift smoothly between G1–G4, fine-tune motor speed, switch modes (Manual, Auto, Expert), or send custom commands from the built-in Terminal.',
                  'تنقّل بسلاسة بين 4 تروس للسرعة، اضبط القوة بدقة، وبدّل بين أوضاع القيادة أو أرسل أوامر مخصصة من شاشة الـ Terminal.',
                ),
                textAlign: TextAlign.center,
                style: _bodyStyle(size: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Slide 3: Plain-Language Bluetooth Permission ──────────────────────────
  Widget _buildPermissionSlide() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Pulsing Bluetooth Radar Icon
              SizedBox(
                width: 176,
                height: 176,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (_, child) {
                    final v = _pulseController.value;
                    final color = _btGranted
                        ? AppColors.successGreen
                        : AppColors.accentCyan;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        _radarPulseCircle(176 * (0.55 + v * 0.45), (1 - v) * 0.4, color),
                        _radarPulseCircle(
                          132 * (0.65 + ((v + 0.5) % 1.0) * 0.35),
                          (1 - ((v + 0.5) % 1.0)) * 0.35,
                          color,
                        ),
                        child!,
                      ],
                    );
                  },
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfacePanel,
                      border: Border.all(
                        color: (_btGranted
                                ? AppColors.successGreen
                                : AppColors.accentCyan)
                            .withOpacity(0.75),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (_btGranted
                                  ? AppColors.successGreen
                                  : AppColors.accentCyan)
                              .withOpacity(0.28),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: Icon(
                      _btGranted
                          ? Icons.bluetooth_connected_rounded
                          : Icons.bluetooth_rounded,
                      color: _btGranted
                          ? AppColors.successGreen
                          : AppColors.accentCyan,
                      size: 40,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              Text(
                _t('Simple Bluetooth Access', 'صلاحية البلوتوث فقط'),
                textAlign: TextAlign.center,
                style: _titleStyle(size: 25),
              ),
              const SizedBox(height: 12),
              Text(
                _t(
                  "Needed only to connect directly to your car's HC-05 / HC-06 Bluetooth module. No data leaves your phone.",
                  'نحتاجها فقط للاتصال المباشر بوحدة البلوتوث HC-05 أو HC-06 في سيارتك. لا يتم إرسال أو مشاركة أي بيانات من هاتفك.',
                ),
                textAlign: TextAlign.center,
                style: _bodyStyle(size: 14),
              ),

              const SizedBox(height: 24),

              // Permission Card + CTA
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfacePanel,
                  borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                  border: Border.all(
                    color: _btGranted
                        ? AppColors.successGreen.withOpacity(0.55)
                        : AppColors.borderSubtle,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: (_btGranted
                                    ? AppColors.successGreen
                                    : AppColors.accentCyan)
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _btGranted
                                ? Icons.verified_user_rounded
                                : Icons.lock_outline_rounded,
                            color: _btGranted
                                ? AppColors.successGreen
                                : AppColors.accentCyan,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _t('Nearby Devices (Bluetooth)', 'الأجهزة القريبة (بلوتوث)'),
                                style: _uiStyle(size: 13.5),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _btGranted
                                    ? _t('Bluetooth Ready ✓', 'البلوتوث جاهز ✓')
                                    : _btDenied
                                        ? _t(
                                            'You can enable it anytime later.',
                                            'يمكنك تفعيلها لاحقًا من الإعدادات.',
                                          )
                                        : _t(
                                            'Private, local wireless link only',
                                            'اتصال لاسلكي محلي وآمن فقط',
                                          ),
                                style: _bodyStyle(
                                  size: 12,
                                  color: _btGranted
                                      ? AppColors.successGreen
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: _btGranted ? null : _requestBluetooth,
                        icon: _btBusy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.surfaceDeep,
                                ),
                              )
                            : Icon(
                                _btGranted
                                    ? Icons.check_circle_rounded
                                    : Icons.bluetooth_searching_rounded,
                                size: 19,
                              ),
                        label: Text(
                          _btGranted
                              ? _t('Bluetooth Ready ✓', 'البلوتوث جاهز ✓')
                              : _t('Allow Bluetooth', 'السماح بالبلوتوث'),
                          style: _uiStyle(
                            size: 13.5,
                            color: _btGranted
                                ? AppColors.successGreen
                                : AppColors.surfaceDeep,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _btGranted
                              ? AppColors.successGreen.withOpacity(0.14)
                              : AppColors.accentCyan,
                          disabledBackgroundColor:
                              AppColors.successGreen.withOpacity(0.14),
                          foregroundColor: AppColors.surfaceDeep,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: _btGranted
                                ? BorderSide(
                                    color: AppColors.successGreen.withOpacity(0.5),
                                  )
                                : BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              Text(
                _t(
                  'You can continue now and allow it when you connect.',
                  'يمكنك المتابعة الآن وتفعيل الصلاحية عند أول اتصال بالسيارة.',
                ),
                textAlign: TextAlign.center,
                style: _bodyStyle(size: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _radarPulseCircle(double size, double opacity, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withOpacity(opacity.clamp(0.0, 1.0)),
          width: 1.4,
        ),
      ),
    );
  }

  // ─── Slide 4: 3-Step Quick Launch ──────────────────────────────────────────
  Widget _buildQuickLaunchSlide() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gearAmber.withOpacity(0.12),
                  border: Border.all(
                    color: AppColors.gearAmber.withOpacity(0.55),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.rocket_launch_rounded,
                  color: AppColors.gearAmber,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _t('Ready to Drive in 3 Steps', 'جاهز للانطلاق في 3 خطوات'),
                textAlign: TextAlign.center,
                style: _titleStyle(size: 25),
              ),
              const SizedBox(height: 8),
              Text(
                _t(
                  'Quick checklist before your first wireless test run:',
                  'خطوات سريعة قبل أول تجربة قيادة لاسلكية:',
                ),
                textAlign: TextAlign.center,
                style: _bodyStyle(size: 13.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 24),

              _stepCard(
                number: '01',
                accent: AppColors.accentCyan,
                icon: Icons.power_settings_new_rounded,
                title: _t('Power & Pair HC-05', 'شغّل السيارة واقترن بـ HC-05'),
                subtitle: _t(
                  'Turn on your car, open phone Bluetooth settings, and pair HC-05 using PIN 1234 or 0000.',
                  'شغّل السيارة، افتح إعدادات البلوتوث بالهاتف واقترن بوحدة HC-05 برمز 1234 أو 0000.',
                ),
              ),
              const SizedBox(height: 12),
              _stepCard(
                number: '02',
                accent: const Color(0xFF4FC3F7),
                icon: Icons.link_rounded,
                title: _t('Tap CONNECT in Cockpit', 'اضغط اتصال داخل التطبيق'),
                subtitle: _t(
                  'Press the Bluetooth button in the top header and pick your paired car module.',
                  'اضغط زر البلوتوث في أعلى الشاشة واختر وحدة السيارة المقترنة.',
                ),
              ),
              const SizedBox(height: 12),
              _stepCard(
                number: '03',
                accent: AppColors.gearAmber,
                icon: Icons.sports_esports_rounded,
                title: _t('Drive or Open the Guide', 'قُد السيارة أو افتح الدليل'),
                subtitle: _t(
                  'Use the D-Pad to drive, or open the Guide anytime for L298N wiring and ready Arduino C++ code.',
                  'استخدم أزرار الاتجاهات للقيادة، أو افتح الدليل في أي وقت لمخطط التوصيل وكود Arduino C++\u200E الجاهز.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepCard({
    required String number,
    required Color accent,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfacePanel,
        borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
        border: Border.all(color: accent.withOpacity(0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withOpacity(0.35)),
            ),
            child: Center(
              child: Text(
                number,
                style: AppTypography.mono(fontSize: 13, color: accent),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 15, color: accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: _uiStyle(size: 14, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: _bodyStyle(size: 12.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Bottom Navigation Bar (Indicators + Back + Glowing CTA) ───────────────
  Widget _buildBottomBar() {
    final isLast = _currentPage == _totalPages - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated Pill Page Indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_totalPages, (i) {
              final active = i == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 26 : 8,
                height: 7,
                decoration: BoxDecoration(
                  color: active ? AppColors.accentCyan : AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: AppColors.accentCyan.withOpacity(0.45),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          // Back + Primary CTA
          Row(
            children: [
              if (_currentPage > 0) ...[
                SizedBox(
                  height: 52,
                  width: 52,
                  child: OutlinedButton(
                    onPressed: _prevPage,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: const BorderSide(color: AppColors.borderSubtle),
                      backgroundColor: AppColors.surfacePanel,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentCyan.withOpacity(0.32),
                        blurRadius: 18,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentCyan,
                      foregroundColor: AppColors.surfaceDeep,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isLast
                              ? _t('Launch Cockpit', 'ابدأ القيادة')
                              : _t('Next', 'التالي'),
                          style: _uiStyle(
                            size: 15,
                            weight: FontWeight.w800,
                            color: AppColors.surfaceDeep,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isLast
                              ? Icons.rocket_launch_rounded
                              : Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppColors.surfaceDeep,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Subtle Animated PCB / Telemetry Grid Background Painter ─────────────────
class _TelemetryGridPainter extends CustomPainter {
  final double phase;
  _TelemetryGridPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    const step = 42.0;
    final linePaint = Paint()
      ..color = AppColors.accentCyan.withOpacity(0.035)
      ..strokeWidth = 1.0;

    final offset = phase * step;
    for (double x = (offset % step) - step; x < size.width + step; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = (offset % step) - step; y < size.height + step; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Subtle PCB crosshairs at intersections
    final dotPaint = Paint()
      ..color = AppColors.accentCyan.withOpacity(0.08);
    for (double x = (offset % step) - step; x < size.width + step; x += step * 2) {
      for (double y = (offset % step) - step; y < size.height + step; y += step * 2) {
        canvas.drawCircle(Offset(x, y), 1.4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TelemetryGridPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

// ─── Rotating Dashed Cyan Radar Ring Painter ─────────────────────────────────
class _RadarRingPainter extends CustomPainter {
  final double rotation;
  _RadarRingPainter({required this.rotation});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 4;
    final innerRadius = outerRadius - 14;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // Outer dashed arc ring
    final dashPaint = Paint()
      ..color = AppColors.accentCyan.withOpacity(0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const dashes = 28;
    const sweep = (2 * math.pi) / dashes;
    for (int i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: outerRadius),
        i * sweep,
        sweep * 0.48,
        false,
        dashPaint,
      );
    }

    // Two opposing glowing telemetry arcs (counter-rotated feeling via angle offset)
    final arcPaint = Paint()
      ..color = AppColors.accentCyan.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: innerRadius),
      -math.pi / 4,
      math.pi * 0.45,
      false,
      arcPaint,
    );

    final amberArcPaint = Paint()
      ..color = AppColors.gearAmber.withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: innerRadius),
      math.pi * 0.78,
      math.pi * 0.32,
      false,
      amberArcPaint,
    );

    // Tiny orbital dot
    final dotOffset = Offset(outerRadius * math.cos(0), outerRadius * math.sin(0));
    canvas.drawCircle(
      dotOffset,
      3.5,
      Paint()..color = AppColors.accentCyan,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RadarRingPainter oldDelegate) =>
      oldDelegate.rotation != rotation;
}
