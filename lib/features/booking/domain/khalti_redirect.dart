/// Detects the URL Khalti redirects to after the guest finishes (or cancels)
/// the payment. The in-app checkout stops at this URL and asks the API to
/// verify the payment instead of loading the backend callback page.
bool isKhaltiReturnUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;

  final path = uri.path.toLowerCase();
  if (path.contains('/payments/khalti/callback') ||
      path.contains('/payments/result')) {
    return true;
  }

  final query = uri.queryParameters;
  final pidx = query['pidx'] ?? query['transaction_id'] ?? query['txnId'];
  final status = query['status'] ?? query['payment_status'];
  return pidx != null && pidx.isNotEmpty && status != null && status.isNotEmpty;
}
