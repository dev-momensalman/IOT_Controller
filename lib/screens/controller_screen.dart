import 'package:flutter/material.dart';
import 'package:bluetooth_classic/models/device.dart';
import 'package:provider/provider.dart';
import '../providers/controller_provider.dart';
import '../services/ad_service.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/connection_header.dart';
import '../widgets/dpad_widget.dart';
import '../widgets/speed_trim_widget.dart';
import '../widgets/gear_selector.dart';
import '../widgets/mode_selector.dart';

class ControllerScreen extends StatefulWidget {
  const ControllerScreen({super.key});

  @override
  State<ControllerScreen> createState() => _ControllerScreenState();
}

class _ControllerScreenState extends State<ControllerScreen> {
  // ─── BT device picker sheet ──────────────────────────────────────────────────
  Future<void> _showDevicePicker() async {
    final bt = context.read<BluetoothService>();

    await bt.requestPermissions();

    List<Device> devices = await bt.getPairedDevices();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfacePanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sheet handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "PAIRED DEVICES",
              style: AppTypography.label(
                fontSize: 11,
                color: AppColors.textMuted,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            if (devices.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    "No paired Bluetooth devices found.\nPair your device in system settings first.",
                    textAlign: TextAlign.center,
                    style: AppTypography.body(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ...devices.map(
              (d) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.accentCyan.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(
                      AppDimens.radiusSmall,
                    ),
                  ),
                  child: const Icon(
                    Icons.bluetooth_rounded,
                    color: AppColors.accentCyan,
                    size: 20,
                  ),
                ),
                title: Text(
                  d.name ?? d.address,
                  style: AppTypography.heading(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  d.address,
                  style: AppTypography.mono(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await bt.connectToDevice(d);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ControllerProvider>(
      builder: (context, ctrl, _) {
        return Scaffold(
          backgroundColor: AppColors.surfaceDeep,
          body: SafeArea(
            child: Column(
              children: [
                // ── TOP: BT status header ──
                ConnectionHeader(
                  onActionPressed:
                      context.read<BluetoothService>().isConnected
                          ? () async {
                              await context.read<BluetoothService>().disconnect();
                              AdService.showInterstitialAd();
                            }
                          : _showDevicePicker,
                ),

                // ── Main responsive content ──
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),

                        // ── CENTER: D-Pad ──
                        Center(
                          child: AnimatedOpacity(
                            opacity: ctrl.mode == DriveMode.manual
                                ? 1.0
                                : 0.35,
                            duration: const Duration(milliseconds: 300),
                            child: const DpadWidget(),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── BOTTOM CONTROLS GROUP ──
                        Container(
                          padding: const EdgeInsets.all(
                            AppDimens.spacingLg,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceDeep,
                            borderRadius: BorderRadius.circular(
                              AppDimens.radiusLarge,
                            ),
                            border: Border.all(
                              color: AppColors.borderFaint,
                            ),
                          ),
                          child: Column(
                            children: [
                              // ── Speed Trim ──
                              AnimatedOpacity(
                                opacity: ctrl.mode == DriveMode.manual
                                    ? 1.0
                                    : 0.35,
                                duration: const Duration(
                                  milliseconds: 300,
                                ),
                                child: const SpeedTrimWidget(),
                              ),

                              const SizedBox(height: 12),

                              // ── Gear Select ──
                              AnimatedOpacity(
                                opacity: ctrl.mode == DriveMode.manual
                                    ? 1.0
                                    : 0.35,
                                duration: const Duration(
                                  milliseconds: 300,
                                ),
                                child: const GearSelector(),
                              ),

                              const SizedBox(height: 12),

                              // ── Mode Select ──
                              const ModeSelector(),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
