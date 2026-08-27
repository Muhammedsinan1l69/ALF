import 'dart:io';

import 'package:af_cars/widgets/vehicle_photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 100, height: 100, child: child),
        ),
      );

  group('VehiclePhoto.resolveSource', () {
    test('uses the local file when it exists', () async {
      final dir = await Directory.systemTemp.createTemp('afcars_photo_test');
      addTearDown(() => dir.delete(recursive: true));
      final photo = File('${dir.path}/car.jpg');
      await photo.writeAsBytes(List<int>.filled(16, 7));

      final (source, value) =
          VehiclePhoto.resolveSource(path: photo.path, url: null);
      expect(source, VehiclePhotoSource.localFile);
      expect(value, photo.path);
    });

    test('prefers the cloud URL over the local file', () async {
      final dir = await Directory.systemTemp.createTemp('afcars_photo_test');
      addTearDown(() => dir.delete(recursive: true));
      final photo = File('${dir.path}/car.jpg');
      await photo.writeAsBytes(List<int>.filled(16, 7));

      final (source, value) = VehiclePhoto.resolveSource(
        path: photo.path,
        url: 'https://example.com/car.jpg',
      );
      expect(source, VehiclePhotoSource.network);
      expect(value, 'https://example.com/car.jpg');
    });

    test('falls back to the cloud URL when the local path is missing', () {
      final (source, value) = VehiclePhoto.resolveSource(
        path: '/missing/path/car.jpg',
        url: 'https://example.com/cloud-car.jpg',
      );
      expect(source, VehiclePhotoSource.network);
      expect(value, 'https://example.com/cloud-car.jpg');
    });

    test('treats an http path as a remote URL', () {
      final (source, value) = VehiclePhoto.resolveSource(
        path: 'https://example.com/car.jpg',
        url: null,
      );
      expect(source, VehiclePhotoSource.network);
      expect(value, 'https://example.com/car.jpg');
    });

    test('returns none when there is no photo', () {
      final (source, value) = VehiclePhoto.resolveSource(path: null, url: null);
      expect(source, VehiclePhotoSource.none);
      expect(value, isNull);
    });
  });

  testWidgets('shows the placeholder when no photo is available',
      (tester) async {
    await tester.pumpWidget(wrap(const VehiclePhoto()));

    expect(find.byIcon(Icons.directions_car), findsOneWidget);
  });
}
