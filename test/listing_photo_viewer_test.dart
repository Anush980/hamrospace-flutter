import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_photo_viewer_screen.dart';

void main() {
  testWidgets(
      'photo viewer starts on the tapped photo and thumbnails switch it',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ListingPhotoViewerScreen(
          imageUrls: [
            'https://example.com/photo-1.jpg',
            'https://example.com/photo-2.jpg',
            'https://example.com/photo-3.jpg',
          ],
          initialIndex: 1,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('photo-thumb-2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('3 / 3'), findsOneWidget);
  });
}
