import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/theme/app_colors.dart';

/// Reusable in-app WebView for all Cashfree payment checkouts (Wallet Top-up,
/// Bill Payment, Mobile/DTH Recharge). Launches UPI intent apps when tapped
/// inside Cashfree checkout and automatically returns `true` when Cashfree
/// redirects back to FlamePay's return URL.
class CashfreeCheckoutWebView extends StatefulWidget {
  final String checkoutUrl;
  final String orderId;
  final String paymentSessionId;
  final String environment;
  final double amount;
  final String title;

  const CashfreeCheckoutWebView({
    super.key,
    required this.checkoutUrl,
    required this.orderId,
    required this.paymentSessionId,
    this.environment = 'PROD',
    required this.amount,
    this.title = 'Cashfree Secure Payment',
  });

  @override
  State<CashfreeCheckoutWebView> createState() => _CashfreeCheckoutWebViewState();
}

class _CashfreeCheckoutWebViewState extends State<CashfreeCheckoutWebView> {
  late final WebViewController _webController;
  int _progress = 0;
  bool _hasCompleted = false;

  static const _upiSchemes = [
    'upi://',
    'tez://',
    'phonepe://',
    'paytmmp://',
    'bhim://',
    'credpay://',
    'intent://',
    'gpay://',
  ];

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onNavigationRequest: (NavigationRequest request) async {
            final url = request.url;
            final lower = url.toLowerCase();

            // Return URL hit -> close WebView so caller verifies payment with backend
            if (_isReturnUrl(lower)) {
              _finishAndVerify();
              return NavigationDecision.prevent;
            }

            // Allow UPI apps (GPay, PhonePe, Paytm, BHIM) to open from inside WebView
            if (_upiSchemes.any((s) => lower.startsWith(s))) {
              await _launchUpiIntent(url);
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
          onPageStarted: (String url) {
            if (_isReturnUrl(url.toLowerCase())) {
              _finishAndVerify();
            }
          },
          onPageFinished: (String url) {
            if (_isReturnUrl(url.toLowerCase())) {
              _finishAndVerify();
            }
          },
        ),
      );

    if (widget.checkoutUrl.trim().isNotEmpty) {
      _webController.loadRequest(Uri.parse(widget.checkoutUrl.trim()));
    } else {
      final mode = widget.environment.toUpperCase() == 'PROD' ? 'production' : 'sandbox';
      final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <script src="https://sdk.cashfree.com/js/v3/cashfree.js"></script>
</head>
<body style="font-family:sans-serif;text-align:center;padding:40px 16px;">
  <p>Opening Cashfree Secure Checkout...</p>
  <script>
    const cashfree = Cashfree({ mode: "$mode" });
    cashfree.checkout({
      paymentSessionId: "${widget.paymentSessionId}",
      redirectTarget: "_self"
    });
  </script>
</body>
</html>
''';
      _webController.loadHtmlString(html);
    }
  }

  bool _isReturnUrl(String lowerUrl) {
    return lowerUrl.startsWith('flamepay://payment') ||
        lowerUrl.contains('/cashfree/return') ||
        lowerUrl.contains('/api/v1/cashfree/return') ||
        (lowerUrl.contains('admin.flamepay.in') && lowerUrl.contains('order_id='));
  }

  Future<void> _launchUpiIntent(String rawUrl) async {
    try {
      String targetUrl = rawUrl;
      // Convert Android intent:// URLs to upi:// if needed
      if (rawUrl.toLowerCase().startsWith('intent://')) {
        final schemeMatch = RegExp(r'scheme=([^;]+)').firstMatch(rawUrl);
        final scheme = schemeMatch?.group(1) ?? 'upi';
        targetUrl = rawUrl
            .replaceFirst(RegExp(r'^intent://', caseSensitive: false), '$scheme://')
            .split('#Intent')[0];
      }
      final uri = Uri.parse(targetUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[Cashfree WebView UPI Intent Error]: $e');
    }
  }

  void _finishAndVerify() {
    if (_hasCompleted) return;
    _hasCompleted = true;
    if (mounted) {
      Get.back(result: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Get.back(result: false),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_rounded, size: 14, color: Colors.white70),
                  const SizedBox(width: 5),
                  Text(
                    widget.title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Text(
                '₹${widget.amount.toStringAsFixed(2)} • ${widget.orderId}',
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: _finishAndVerify,
              child: const Text(
                'Verify',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
          bottom: _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(
                    value: _progress / 100.0,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentOrange),
                    minHeight: 3,
                  ),
                )
              : null,
        ),
        body: WebViewWidget(controller: _webController),
      ),
    );
  }
}
