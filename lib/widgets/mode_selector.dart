import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/controller_provider.dart';
import '../theme/app_theme.dart';

/// Segmented pill drive mode selector with ultra-responsive, non-blocking touch target.
class ModeSelector extends StatelessWidget {
  const ModeSelector({super.key});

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
                "DRIVE MODE",
                style: AppTypography.label(
                  fontSize: 9,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final totalWidth = constraints.maxWidth;
                  final modeWidth = totalWidth / 3;
                  const buttonHeight = 48.0;

                  return SizedBox(
                    height: buttonHeight,
                    child: Stack(
                      children: [
                        // ── Sliding cyan capsule (Ignored for touches so it never blocks gestures) ──
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 120),
                          curve: Curves.easeOutQuad,
                          left: ctrl.mode.index * modeWidth + 3,
                          top: 0,
                          bottom: 0,
                          width: modeWidth - 6,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.accentCyan.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(
                                  AppDimens.radiusSmall,
                                ),
                                border: Border.all(
                                  color: AppColors.accentCyan.withOpacity(0.8),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.accentCyan.withOpacity(0.25),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // ── Interactive Mode Buttons with full hit-test area ──
                        Row(
                          children: DriveMode.values.map((mode) {
                            final isActive = ctrl.mode == mode;
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: (_) {
                                  if (ctrl.mode != mode) {
                                    HapticFeedback.selectionClick();
                                    ctrl.setMode(mode);
                                  }
                                },
                                onTap: () {
                                  if (ctrl.mode != mode) {
                                    HapticFeedback.selectionClick();
                                    ctrl.setMode(mode);
                                  }
                                },
                                child: Container(
                                  height: buttonHeight,
                                  color: Colors.transparent,
                                  alignment: Alignment.center,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        mode.icon,
                                        size: 16,
                                        color: isActive
                                            ? AppColors.accentCyan
                                            : AppColors.textMuted,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        mode.label,
                                        style: AppTypography.label(
                                          fontSize: 9,
                                          fontWeight: isActive
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color: isActive
                                              ? AppColors.accentCyan
                                              : AppColors.textMuted,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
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
