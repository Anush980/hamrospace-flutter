import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:latlong2/latlong.dart';

void main() {
  testWidgets('map attribution fits inside a very small preview',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 58,
              height: 58,
              child: AppMap(
                center: LatLng(27.7172, 85.3240),
                interactive: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
  });
}
