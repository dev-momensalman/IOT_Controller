import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rc_controller/providers/controller_provider.dart';
import 'package:rc_controller/screens/controller_screen.dart';
import 'package:rc_controller/screens/instructions_screen.dart';
import 'package:rc_controller/screens/terminal_screen.dart';
import 'package:rc_controller/services/bluetooth_service.dart';
import 'package:rc_controller/theme/app_theme.dart';
import 'package:rc_controller/widgets/gear_selector.dart';

Widget _buildTestApp() {
  final btService = BluetoothService();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<BluetoothService>.value(value: btService),
      ChangeNotifierProvider<ControllerProvider>(
        create: (_) => ControllerProvider(btService: btService),
      ),
    ],
    child: MaterialApp(
      theme: buildAppTheme(),
      home: const ControllerScreen(),
    ),
  );
}

void main() {
  testWidgets('RC Controller app smoke test — key widgets are rendered',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp());
    await tester.pump(const Duration(milliseconds: 100));

    // Verify connection header
    expect(find.text('DISCONNECTED'), findsOneWidget);
    expect(find.text('TAP TO CONNECT'), findsOneWidget);

    // Verify drive mode controls
    expect(find.text('DRIVE MODE'), findsOneWidget);
    expect(find.text('MANUAL'), findsWidgets);
    expect(find.text('AUTO'), findsOneWidget);
    expect(find.text('EXPERT'), findsOneWidget);

    // Verify gear selector
    expect(find.text('GEAR SELECT'), findsOneWidget);
    for (final g in ['1', '2', '3', '4']) {
      expect(find.text(g), findsOneWidget);
    }

    // Verify speed gauge
    expect(find.text('SPEED LEVEL'), findsOneWidget);

    // Verify action buttons
    expect(find.text('TERM'), findsOneWidget);
    expect(find.text('HELP'), findsOneWidget);
  });

  testWidgets('Gear selector switches gear state cleanly',
      (WidgetTester tester) async {
    final btService = BluetoothService();
    final ctrl = ControllerProvider(btService: btService);

    await tester.pumpWidget(
      ChangeNotifierProvider<ControllerProvider>.value(
        value: ctrl,
        child: const MaterialApp(
          home: Scaffold(
            body: GearSelector(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(ctrl.gear, 1);

    // Tap Gear 3
    await tester.tap(find.text('3'));
    await tester.pump();

    expect(ctrl.gear, 3);
  });

  testWidgets('Instructions screen renders Privacy & Legal section',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const InstructionsScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('5. PRIVACY & LEGAL'), findsOneWidget);
    expect(find.text('OPEN PRIVACY POLICY'), findsOneWidget);
    expect(find.text('Version: v1.0.4'), findsOneWidget);
  });

  testWidgets('Terminal screen renders cleanly without overflow or ad errors',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final btService = BluetoothService();
    await tester.pumpWidget(
      ChangeNotifierProvider<BluetoothService>.value(
        value: btService,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const TerminalScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('CUSTOM TERMINAL'), findsOneWidget);
    expect(find.text('Enter custom command or string...'), findsOneWidget);
  });
}
