import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/booking/domain/khalti_redirect.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// The Khalti checkout page, hosted inside the app instead of a browser.
///
/// Pops with `true` when Khalti redirects back to our result/callback URL so
/// the caller can verify the payment. Pops with `false` if the guest closes it.
class KhaltiCheckoutScreen extends StatefulWidget {
  const KhaltiCheckoutScreen({super.key, required this.paymentUrl});

  final String paymentUrl;

  static Future<bool?> open(BuildContext context, String paymentUrl) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => KhaltiCheckoutScreen(paymentUrl: paymentUrl),
      ),
    );
  }

  @override
  State<KhaltiCheckoutScreen> createState() => _KhaltiCheckoutScreenState();
}

class _KhaltiCheckoutScreenState extends State<KhaltiCheckoutScreen> {
  late final WebViewController _controller;
  Uri? _uri;
  bool _loading = true;
  bool _finished = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _loading = true;
              _error = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            // Sub-resource failures shouldn't replace a page that is still usable.
            if (!mounted || error.isForMainFrame != true) return;
            setState(() {
              _loading = false;
              _error = error.description.isNotEmpty
                  ? error.description
                  : 'Could not load the Khalti page.';
            });
          },
          onNavigationRequest: (request) {
            if (isKhaltiReturnUrl(request.url)) {
              _finish();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    final uri = Uri.tryParse(widget.paymentUrl);
    if (uri == null || !uri.hasScheme) {
      _loading = false;
      _error = 'The payment page address is invalid.';
    } else {
      _uri = uri;
      _controller.loadRequest(uri);
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  void _close() {
    if (_finished) return;
    _finished = true;
    Navigator.of(context).pop(false);
  }

  void _retry() {
    final uri = _uri;
    if (uri == null) return;
    setState(() {
      _error = null;
      _loading = true;
    });
    _controller.loadRequest(uri);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          onPressed: _close,
          icon: const Icon(Icons.close_rounded),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF5C2D91),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'K',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text('Khalti'),
          ],
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (_error != null)
            Positioned.fill(
              child: ColoredBox(
                color: p.canvas,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_rounded, size: 44, color: p.muted),
                        const SizedBox(height: 12),
                        Text('Could not open Khalti', style: t.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: t.bodySmall?.copyWith(color: p.muted),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
