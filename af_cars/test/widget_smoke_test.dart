import 'package:af_cars/core/theme/app_theme.dart';
import 'package:af_cars/data/models/vehicle.dart';
import 'package:af_cars/widgets/status_badge.dart';
import 'package:af_cars/widgets/vehicle_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('VehicleCard renders title and price', (tester) async {
    final vehicle = Vehicle(
      brand: 'Hyundai',
      model: 'Creta',
      year: 2021,
      price: 1250000,
      odometerKm: 32000,
      condition: 'Good',
      showroomLocation: 'Showroom',
      fuelType: FuelType.diesel,
      transmission: Transmission.automatic,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: VehicleCard(
                vehicle: vehicle,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('2021 Hyundai Creta'), findsOneWidget);
    expect(find.text('₹12,50,000'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
  });

  testWidgets('StatusBadge renders the right label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusBadge(status: VehicleStatus.onTestDrive),
        ),
      ),
    );
    expect(find.text('On Test Drive'), findsOneWidget);
  });

  testWidgets('StatusBadge renders Booked', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusBadge(status: VehicleStatus.booked),
        ),
      ),
    );
    expect(find.text('Booked'), findsOneWidget);
  });
}
