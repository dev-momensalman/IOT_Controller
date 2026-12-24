import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/bt_commands.dart';
import '../providers/controller_provider.dart';
import '../theme/app_theme.dart';

/// 10-segment LED speed gauge with digital percentage readout.
class SpeedTrimWidget extends StatelessWidget {
  const SpeedTrimWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ControllerProvider>(
      builder: (context, ctrl, _) {
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimens.spacingLg,
            vertical: AppDimens.spacingMd,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfacePanel,
            borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
            border: Border.all(color: AppColors.borderFaint),
          ),
          child: Row(
            children: [
              // ── Minus button ──
              _SpeedBtn(
                icon: Icons.remove_rounded,
                onTap: () => ctrl.send(BtCommands.speedDown),
              ),

              // ── LED Gauge + Readout ──
              Expanded(
                child: Column(
                  children: [
                    // Label
                    Text(
                      "SPEED LEVEL",
                      style: AppTypography.label(
                        fontSize: 9,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 10-Segment LED Bar
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(10, (i) {
                            final isActive = i < ctrl.speedTrim;
                            // Color gradient: cyan → amber → red
                            Color segColor;
                            if (i < 6) {
                              segColor = AppColors.accentCyan;
                            } else if (i < 8) {
                              segColor = AppColors.gearAmber;
                            } else {
                              segColor = AppColors.hazardRed;
                            }
                            final segWidth =
                                (constraints.maxWidth - 60) / 10 - 3;

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                width: segWidth.clamp(8.0, 20.0),
                                height: 14,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? segColor
                                      : AppColors.surfaceControl,
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(
                                    color: isActive
                                        ? segColor.withOpacity(0.6)
                                        : AppColors.borderFaint,
                                    width: 0.5,
                                  ),
                                  boxShadow: isActive
                                      ? [
                                          BoxShadow(
                                            color: segColor.withOpacity(0.4),
                                            blurRadius: 6,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),

                    const SizedBox(height: 8),

                    // Digital readout
                    Text(
                      "LVL ${ctrl.speedTrim.toString().padLeft(2, '0')} / ${ctrl.speedTrim * 10}%",
                      style: AppTypography.mono(
                        fontSize: 11,
                        color: ctrl.speedTrim > 7
                            ? AppColors.hazardRed
                            : AppColors.accentCyan,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Plus button ──
              _SpeedBtn(
                icon: Icons.add_rounded,
                onTap: () => ctrl.send(BtCommands.speedUp),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Speed +/- Button ───────────────────────────────────────────────────────
class _SpeedBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _SpeedBtn({required this.icon, required this.onTap});

  @override
  State<_SpeedBtn> createState() => _SpeedBtnState();
}

class _SpeedBtnState extends State<_SpeedBtn>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late AnimationController _ac;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _ac, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        _ac.forward();
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        _ac.reverse();
      },
      onTapCancel: () {
        setState(() => _pressed = false);
        _ac.reverse();
      },
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: AppDimens.buttonHeightCompact,
          height: AppDimens.buttonHeightCompact,
          decoration: BoxDecoration(
            color: _pressed
                ? AppColors.accentCyan.withOpacity(0.15)
                : AppColors.surfaceControl,
            borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
            border: Border.all(
              color: _pressed
                  ? AppColors.accentCyan.withOpacity(0.5)
                  : AppColors.borderSubtle,
            ),
          ),
          child: Icon(
            widget.icon,
            color: _pressed ? AppColors.accentCyan : AppColors.textSecondary,
            size: 22,
          ),
        ),
      ),
    );
  }
}
