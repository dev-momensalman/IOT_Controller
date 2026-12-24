import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/controller_provider.dart';
import '../services/bluetooth_service.dart';
import '../screens/instructions_screen.dart';
import '../screens/terminal_screen.dart';
import '../theme/app_theme.dart';

/// Redesigned telemetry-style header with connection status,
/// device name, descriptive last command, and action buttons.
class ConnectionHeader extends StatefulWidget {
  final VoidCallback onActionPressed;
  const ConnectionHeader({super.key, required this.onActionPressed});

  @override
  State<ConnectionHeader> createState() => _ConnectionHeaderState();
}

class _ConnectionHeaderState extends State<ConnectionHeader> {
  final GlobalKey _buttonKey = GlobalKey();
  OverlayEntry? _calloutEntry;
  Timer? _calloutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calloutTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) _showCallout();
      });
    });
  }

  /// Maps raw BT command characters to readable labels.
  String _commandLabel(String cmd) {
    const labels = {
      'F': 'FORWARD',
      'B': 'REVERSE',
      'L': 'LEFT',
      'R': 'RIGHT',
      'S': 'STOP',
      '1': 'GEAR 1',
      '2': 'GEAR 2',
      '3': 'GEAR 3',
      '4': 'GEAR 4',
      '+': 'SPD +',
      '-': 'SPD -',
      'M': 'MANUAL',
      'A': 'AUTO',
      'X': 'EXPERT',
    };
    return labels[cmd] ?? cmd;
  }

  void _showCallout() {
    if (_calloutEntry != null) return;
    final renderBox =
        _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final size = renderBox.size;
    final position = renderBox.localToGlobal(Offset.zero);

    _calloutEntry = OverlayEntry(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final buttonCenterDx = position.dx + size.width / 2;
        final distFromRightToCenter = screenWidth - buttonCenterDx;
        const bubbleMarginRight = 16.0;
        final arrowPaddingRight =
            distFromRightToCenter - bubbleMarginRight - 6.0;

        return Positioned(
          right: bubbleMarginRight,
          top: position.dy + size.height + 6,
          child: Material(
            color: Colors.transparent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Triangle arrow
                Padding(
                  padding: EdgeInsets.only(right: arrowPaddingRight),
                  child: ClipPath(
                    clipper: _TriangleClipper(),
                    child: Container(
                      width: 12,
                      height: 6,
                      color: AppColors.surfacePanel,
                    ),
                  ),
                ),
                // Callout card
                Container(
                  width: 240,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfacePanel,
                    borderRadius: BorderRadius.circular(
                      AppDimens.radiusMedium,
                    ),
                    border: Border.all(
                      color: AppColors.accentCyan.withOpacity(0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 12,
                        spreadRadius: 4,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lightbulb_outline_rounded,
                            color: AppColors.accentCyan,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "SYSTEM SETUP",
                            style: AppTypography.heading(
                              fontSize: 12,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Wiring diagrams, Bluetooth steps, and receiver Arduino code are available here.",
                        style: AppTypography.body(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            backgroundColor:
                                AppColors.accentCyan.withOpacity(0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                              side: BorderSide(
                                color: AppColors.accentCyan.withOpacity(0.3),
                              ),
                            ),
                          ),
                          onPressed: _dismissCallout,
                          child: Text(
                            "GOT IT",
                            style: AppTypography.label(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accentCyan,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    Overlay.of(context).insert(_calloutEntry!);
  }

  void _dismissCallout() {
    if (_calloutEntry != null) {
      _calloutEntry!.remove();
      _calloutEntry = null;
    }
  }

  @override
  void dispose() {
    _calloutTimer?.cancel();
    _dismissCallout();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<BluetoothService, ControllerProvider>(
      builder: (context, bt, ctrl, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfacePanel,
            border: Border(
              bottom: BorderSide(color: AppColors.borderFaint),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── ROW 1: Connection Info ──
              Row(
                children: [
                  // BT state dot
                  GestureDetector(
                    onTap: widget.onActionPressed,
                    child: _StatusDot(connected: bt.isConnected),
                  ),
                  const SizedBox(width: 12),

                  // Connection status text
                  Expanded(
                    child: GestureDetector(
                      onTap: widget.onActionPressed,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  bt.isConnected
                                      ? "CONNECTED"
                                      : "DISCONNECTED",
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.label(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: bt.isConnected
                                        ? AppColors.accentCyan
                                        : AppColors.textMuted,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              if (!bt.isConnected) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.bluetooth_searching_rounded,
                                  size: 12,
                                  color: AppColors.accentCyan,
                                ),
                              ],
                            ],
                          ),
                          Text(
                            bt.isConnected
                                ? bt.deviceName
                                : "TAP TO CONNECT",
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.heading(
                              fontSize: 12,
                              fontWeight: bt.isConnected
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                              color: bt.isConnected
                                  ? AppColors.textSecondary
                                  : AppColors.accentCyan,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Last Command (descriptive) ──
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceControl,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.borderFaint),
                    ),
                    child: Text(
                      bt.lastSentCommand.isEmpty
                          ? "—"
                          : _commandLabel(bt.lastSentCommand),
                      style: AppTypography.mono(
                        fontSize: 10,
                        color: bt.lastSentCommand.isEmpty
                            ? AppColors.textMuted
                            : AppColors.accentCyan,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // ── ROW 2: Action Buttons ──
              Row(
                children: [
                  const Spacer(),

                  // Terminal Button
                  _HeaderActionButton(
                    icon: Icons.terminal_rounded,
                    label: "TERM",
                    onPressed: () {
                      _dismissCallout();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TerminalScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(width: 8),

                  // Help/Info Button
                  Container(
                    key: _buttonKey,
                    child: _HeaderActionButton(
                      icon: Icons.help_outline_rounded,
                      label: "HELP",
                      onPressed: () {
                        _dismissCallout();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const InstructionsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusDot extends StatelessWidget {
  final bool connected;
  const _StatusDot({required this.connected});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: connected ? AppColors.accentCyan : AppColors.textMuted,
        boxShadow: connected
            ? [
                BoxShadow(
                  color: AppColors.accentCyan.withOpacity(0.6),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _HeaderActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.accentCyan.withOpacity(0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.accentCyan.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.accentCyan),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.label(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: AppColors.accentCyan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
