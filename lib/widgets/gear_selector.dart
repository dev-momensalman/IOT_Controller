import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/controller_provider.dart';
import '../theme/app_theme.dart';

/// Automotive-style gear selector with ultra-responsive, non-blocking touch target.
class GearSelector extends StatelessWidget {
  const GearSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ControllerProvider>(
      builder: (context, ctrl, _) {
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimens.spacingSm,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfacePanel,
            borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
            border: Border.all(color: AppColors.borderFaint),
          ),
          child: Column(
            children: [
              Text(
                "GEAR SELECT",
                style: AppTypography.label(
                  fontSize: 9,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final totalWidth = constraints.maxWidth;
                  final gearWidth = totalWidth / 4;
                  const buttonHeight = 48.0;

                  return SizedBox(
                    height: buttonHeight,
                    child: Stack(
                      children: [
                        // ── Sliding amber capsule (Ignored for touches so it never blocks gestures) ──
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 100),
                          curve: Curves.easeOutQuad,
                          left: (ctrl.gear - 1) * gearWidth + 3,
                          top: 0,
                          bottom: 0,
                          width: gearWidth - 6,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.gearAmber.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(
                                  AppDimens.radiusSmall,
                                ),
                                border: Border.all(
                                  color: AppColors.gearAmber.withOpacity(0.85),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.gearAmber.withOpacity(0.35),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // ── Interactive Gear Buttons with full hit-test area ──
                        Row(
                          children: List.generate(4, (i) {
                            final gearNum = i + 1;
                            final isActive = ctrl.gear == gearNum;

                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: (_) {
                                  if (ctrl.gear != gearNum) {
                                    HapticFeedback.mediumImpact();
                                    ctrl.setGear(gearNum);
                                  }
                                },
                                onTap: () {
                                  if (ctrl.gear != gearNum) {
                                    HapticFeedback.mediumImpact();
                                    ctrl.setGear(gearNum);
                                  }
                                },
                                child: Container(
                                  height: buttonHeight,
                                  color: Colors.transparent,
                                  alignment: Alignment.center,
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 100),
                                    style: AppTypography.mono(
                                      fontSize: isActive ? 20 : 17,
                                      fontWeight: isActive
                                          ? FontWeight.w900
                                          : FontWeight.w600,
                                      color: isActive
                                          ? AppColors.gearAmber
                                          : AppColors.textMuted,
                                    ),
                                    child: Text("$gearNum"),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
