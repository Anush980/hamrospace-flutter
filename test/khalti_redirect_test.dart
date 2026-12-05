import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/features/booking/domain/khalti_redirect.dart';

void main() {
  test('the initial Khalti checkout URL is not a return URL', () {
    expect(
      isKhaltiReturnUrl('https://test-pay.khalti.com/?pidx=abc123'),
      isFalse,
    );
  });

  test('the backend Khalti callback is a return URL', () {
    expect(
      isKhaltiReturnUrl(
        'http://localhost:8080/api/v1/payments/khalti/callback'
        '?pidx=abc123&status=Completed&transaction_id=txn-1',
      ),
      isTrue,
    );
  });

  test('the frontend payment result page is a return URL', () {
    expect(
      isKhaltiReturnUrl(
        'https://hamrospace.example/payments/result?pidx=abc123&status=Completed',
      ),
      isTrue,
    );
  });
}
