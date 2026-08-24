import 'dart:io';
import 'dart:typed_data';

import 'package:af_cars/core/theme/app_theme.dart';
import 'package:af_cars/data/db/app_database.dart';
import 'package:af_cars/data/models/lead.dart';
import 'package:af_cars/data/models/vehicle.dart';
import 'package:af_cars/screens/home_shell.dart';
import 'package:af_cars/services/sync_service.dart';
import 'package:af_cars/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

void main() {
  late AppDatabase db;
  late AppState state;

  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('afcars_responsive');
    Hive.init(tempDir.path);
    db = AppDatabase();
    await db.init(
      encryptionKey: Uint8List.fromList(List.generate(32, (i) => i)),
      initFlutter: false,
    );
    state = AppState(db: db, syncService: const LocalSyncService());
    state.load();

    // Seed enough data so dashboard/inventory/leads render real content.
    for (final (i, status) in [
      VehicleStatus.available,
      VehicleStatus.available,
      VehicleStatus.onTestDrive,
      VehicleStatus.booked,
      VehicleStatus.sold,
    ].indexed) {
      state.addVehicle(
        Vehicle(
          brand: 'Hyundai',
          model: 'Creta $i',
          year: 2021 + i,
          price: 1200000 + i * 100000,
          odometerKm: 12000 + i * 5000,
          condition: 'Excellent condition',
          showroomLocation: 'ALF Cars Kakkanad',
          registration: 'KL 07 CD ${1000 + i}',
          fuelType: FuelType.diesel,
          transmission: Transmission.automatic,
          status: status,
        ),
      );
    }
    state.addLead(
      Lead(
        customerName: 'Rahul',
        phone: '9876543210',
        location: 'Kakkanad',
        vehicleOfInterest: 'Hyundai Creta Diesel',
        referralSource: ReferralSource.walkIn,
        notes: 'Wants automatic.',
      ),
    );
  });

  tearDownAll(() async {
    await db.close();
  });

  Future<void> pumpShell(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: buildAppTheme(),
          darkTheme: buildDarkTheme(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('phone shell renders without overflow and exposes Settings', (
    tester,
  ) async {
    await pumpShell(tester, const Size(360, 800));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Settings etc. live behind the More menu on phones.
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Inventory: the aligned status/filter row and the scrollable grid must
    // render without overflow on a phone.
    await tester.tap(find.text('Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Available'), findsWidgets);
    // Cards show brand and model separately.
    expect(find.text('Hyundai'), findsWidgets);
    expect(find.text('Creta 1'), findsWidgets);
    expect(tester.takeException(), isNull);

    // The status chips and filters share one horizontal row; scrolling it
    // reveals the Brand/Model dropdowns.
    await tester.drag(find.byType(ListView).first, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Brand'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet portrait shell renders without overflow', (tester) async {
    await pumpShell(tester, const Size(834, 1112));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide shell uses the sidebar layout', (tester) async {
    await pumpShell(tester, const Size(1280, 800));

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Alerts'), findsWidgets);
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
