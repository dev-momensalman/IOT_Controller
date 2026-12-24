import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/bt_commands.dart';
import '../providers/controller_provider.dart';
import '../theme/app_theme.dart';

/// Premium cross-shaped D-Pad with haptic feedback and glow effects.
class DpadWidget extends StatelessWidget {
  const DpadWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ControllerProvider>(
      builder: (context, ctrl, _) {
        return SizedBox(
          width: 260,
          height: 260,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ── Ambient glow base ──
              Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentCyan.withOpacity(0.04),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                  ],
                ),
              ),
              // Forward
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: _DpadArrowButton(
                    direction: _Direction.up,
                    onTap: () => ctrl.send(BtCommands.forward),
                    onRelease: () => ctrl.send(BtCommands.stop),
                  ),
                ),
              ),
              // Backward
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: _DpadArrowButton(
                    direction: _Direction.down,
                    onTap: () => ctrl.send(BtCommands.backward),
                    onRelease: () => ctrl.send(BtCommands.stop),
                  ),
                ),
              ),
              // Left
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _DpadArrowButton(
                    direction: _Direction.left,
                    onTap: () => ctrl.send(BtCommands.left),
                    onRelease: () => ctrl.send(BtCommands.stop),
                  ),
                ),
              ),
              // Right
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _DpadArrowButton(
                    direction: _Direction.right,
                    onTap: () => ctrl.send(BtCommands.right),
                    onRelease: () => ctrl.send(BtCommands.stop),
                  ),
                ),
              ),
              // Center Toggle Button: First press -> F (Cruise/Forward), Second press -> S (Stop)
              _EStopButton(
                isActive: ctrl.isAutoForward,
                onTap: () => ctrl.toggleAutoForward(),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Direction Enum ──────────────────────────────────────────────────────────
enum _Direction { up, down, left, right }

// ─── D-Pad Arrow Button ─────────────────────────────────────────────────────
class _DpadArrowButton extends StatefulWidget {
  final _Direction direction;
  final VoidCallback onTap;
  final VoidCallback onRelease;

  const _DpadArrowButton({
    required this.direction,
    required this.onTap,
    required this.onRelease,
  });

  @override
  State<_DpadArrowButton> createState() => _DpadArrowButtonState();
}

class _DpadArrowButtonState extends State<_DpadArrowButton>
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
    _scale = Tween<double>(begin: 1.0, end: 0.90).animate(
      CurvedAnimation(parent: _ac, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  IconData get _icon {
    switch (widget.direction) {
      case _Direction.up:
        return Icons.expand_less_rounded;
      case _Direction.down:
        return Icons.expand_more_rounded;
      case _Direction.left:
        return Icons.chevron_left_rounded;
      case _Direction.right:
        return Icons.chevron_right_rounded;
    }
  }

  void _onDown() {
    setState(() => _pressed = true);
    _ac.forward();
    HapticFeedback.lightImpact();
    widget.onTap();
  }

  void _onUp() {
    setState(() => _pressed = false);
    _ac.reverse();
    HapticFeedback.selectionClick();
    widget.onRelease();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _onDown(),
      onTapUp: (_) => _onUp(),
      onTapCancel: _onUp,
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: _pressed
                ? AppColors.accentCyan.withOpacity(0.18)
                : AppColors.surfaceControl,
            borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
            border: Border.all(
              color: _pressed
                  ? AppColors.accentCyan.withOpacity(0.7)
                  : AppColors.borderSubtle,
              width: 1.5,
            ),
            boxShadow: _pressed
                ? [
                    BoxShadow(
                      color: AppColors.accentCyan.withOpacity(0.25),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Icon(
            _icon,
            color: _pressed ? AppColors.accentCyan : AppColors.textSecondary,
            size: 36,
          ),
        ),
      ),
    );
  }
}

// ─── E-STOP Center Button ──────────────────────────────────────────────────
class _EStopButton extends StatefulWidget {
  final bool isActive;
  final VoidCallback onTap;
  const _EStopButton({required this.isActive, required this.onTap});

  @override
  State<_EStopButton> createState() => _EStopButtonState();
}

class _EStopButtonState extends State<_EStopButton>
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
    // When active: car is moving forward (F) -> button shows STOP (ready to stop).
    // When inactive: car is stopped (S) -> button shows CRUISE/FWD (ready to move forward).
    final isMoving = widget.isActive;
    final primaryColor = isMoving ? AppColors.hazardRed : AppColors.accentCyan;

    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        _ac.forward();
        HapticFeedback.heavyImpact();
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
          duration: const Duration(milliseconds: 150),
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: _pressed
                ? primaryColor
                : primaryColor.withOpacity(isMoving ? 0.85 : 0.15),
            borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
            border: Border.all(
              color: primaryColor.withOpacity(0.8),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(_pressed ? 0.6 : (isMoving ? 0.4 : 0.15)),
                blurRadius: _pressed ? 20 : (isMoving ? 14 : 8),
                spreadRadius: _pressed ? 3 : (isMoving ? 2 : 0),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isMoving ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: isMoving ? Colors.white : AppColors.accentCyan,
                size: 28,
              ),
              Text(
                isMoving ? "STOP" : "CRUISE",
                style: AppTypography.label(
                  fontSize: 7,
                  color: isMoving
                      ? Colors.white.withOpacity(0.9)
                      : AppColors.accentCyan,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
